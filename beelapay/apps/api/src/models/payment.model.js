import mongoose from 'mongoose';
import { PAYMENT_TYPE, PAYMENT_RAIL, PAYMENT_STATUS } from '../constants/payments.js';

const historyEntrySchema = new mongoose.Schema(
  {
    status: { type: String, enum: Object.values(PAYMENT_STATUS), required: true },
    changedAt: { type: Date, default: Date.now },
    changedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null }, // null = system/provider-driven
    note: { type: String, default: null },
  },
  { _id: false },
);

const providerAttemptSchema = new mongoose.Schema(
  {
    attemptNumber: { type: Number, required: true },
    requestedAt: { type: Date, default: Date.now },
    outcome: { type: String, enum: ['accepted', 'rejected', 'outage', 'error'], required: true },
    providerRef: { type: String, default: null },
    errorCode: { type: String, default: null },
    errorMessage: { type: String, default: null },
  },
  { _id: false },
);

/**
 * The customer-facing envelope around one money movement (Module M07).
 * Mirrors the KycCase/FxQuote pattern: a Mongo document carrying
 * lifecycle/audit state, which only ever moves money by calling into
 * `@beelapay/financial-core`'s `postJournal`/`placeHold`/`captureHold`/
 * `releaseHold` — never by writing a balance anywhere itself. See
 * payment.service.js's `assertTransition`, which is the only place
 * `status` is ever set.
 */
const paymentSchema = new mongoose.Schema(
  {
    initiatedByUserId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    type: { type: String, enum: Object.values(PAYMENT_TYPE), required: true },
    rail: { type: String, enum: Object.values(PAYMENT_RAIL), required: true },

    sourceWalletId: { type: mongoose.Schema.Types.ObjectId, ref: 'Wallet', required: true, index: true },
    // Set for internal rails (wallet_transfer / p2p to a resolved internal wallet).
    destinationWalletId: { type: mongoose.Schema.Types.ObjectId, ref: 'Wallet', default: null },
    // Set for p2p/external payments made to a saved beneficiary.
    beneficiaryId: { type: mongoose.Schema.Types.ObjectId, ref: 'Beneficiary', default: null },
    // Set for M08 merchant_payment: the paid merchant and the QR/payment
    // request it was paid against (never both null for that type).
    merchantId: { type: mongoose.Schema.Types.ObjectId, ref: 'Merchant', default: null, index: true },
    merchantPaymentRequestId: { type: mongoose.Schema.Types.ObjectId, ref: 'MerchantPaymentRequest', default: null },

    currency: { type: String, uppercase: true, minlength: 3, maxlength: 3, required: true },
    amountMinor: { type: String, required: true }, // amount the customer's wallet is debited, decimal-minor-units string
    feeMinor: { type: String, default: '0' },
    memo: { type: String, trim: true, default: null },

    status: { type: String, enum: Object.values(PAYMENT_STATUS), default: PAYMENT_STATUS.INITIATED },
    history: { type: [historyEntrySchema], default: [] },

    idempotencyKey: { type: String, required: true, unique: true },
    correlationId: { type: String, required: true },
    receiptNumber: { type: String, default: null, unique: true, sparse: true },

    pinVerifiedAt: { type: Date, default: null },

    complianceStatus: { type: String, default: null },
    complianceReason: { type: String, default: null },
    complianceDecidedAt: { type: Date, default: null },
    complianceDecidedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },

    // External-rail execution bookkeeping.
    holdId: { type: String, default: null }, // the financial-core hold placed while awaiting the provider
    providerRef: { type: String, default: null },
    providerAttempts: { type: [providerAttemptSchema], default: [] },

    ledgerTransactionId: { type: String, default: null }, // the PostgreSQL transaction id once posted
    failureReason: { type: String, default: null },

    reversalOfPaymentId: { type: mongoose.Schema.Types.ObjectId, ref: 'Payment', default: null },
    reversedByPaymentId: { type: mongoose.Schema.Types.ObjectId, ref: 'Payment', default: null },
  },
  { timestamps: true },
);

paymentSchema.index({ initiatedByUserId: 1, createdAt: -1 });
paymentSchema.index({ status: 1, updatedAt: 1 });
paymentSchema.index({ providerRef: 1 });

export const Payment = mongoose.models.Payment || mongoose.model('Payment', paymentSchema);
export default Payment;
