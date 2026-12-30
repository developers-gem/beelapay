import { User } from '../../models/user.model.js';
import { Wallet } from '../../models/wallet.model.js';
import { Payment } from '../../models/payment.model.js';
import { Merchant } from '../../models/merchant.model.js';
import { AuditEvent } from '../../models/auditEvent.model.js';
import { ApiError } from '../../utils/ApiError.js';
import { maskForRole } from '../../utils/mask.js';
import { publicProfile } from '../auth/auth.service.js';
import { listDocuments } from '../kyc/kyc.service.js';
import { KYC_STATUS, ACCOUNT_STATUS } from '../../constants/status.js';
import { WALLET_STATUS } from '../../constants/finance.js';
import { PAYMENT_STATUS } from '../../constants/payments.js';
import { MERCHANT_STATUS } from '../../constants/merchants.js';

/**
 * Admin Operations Platform backend (Module M10): the Dashboard, Customer
 * Management and the customer-facing half of Financial Operations. Every
 * read here is computed in application code over the in-memory Mongoose
 * fakes the test suite uses (no `aggregate()` support), matching the same
 * convention merchant.service.js's own daily/monthly reporting already
 * established.
 */

// ---------------------------------------------------------------------------
// Dashboard (brief: 12 named metrics)
// ---------------------------------------------------------------------------

/**
 * A payment is flagged as a "risk alert" candidate the same way payment
 * orchestration (M07) already flags one for human compliance review —
 * reusing that existing signal rather than inventing a second, parallel
 * risk-scoring concept. A merchant stuck "under_review"/"additional_info_required"
 * past a week, and a wallet frozen for longer than a week without a
 * resolution, are the other two sources: all three are operationally the
 * same thing — "something a human should look at soon."
 */
const RISK_STALE_DAYS = 7;

export async function getDashboardMetrics() {
  const [allUsers, allWallets, allPayments, allMerchants] = await Promise.all([
    User.find({}),
    Wallet.find({}),
    Payment.find({}),
    Merchant.find({}),
  ]);

  const totalCustomers = allUsers.length;
  const activeCustomers = allUsers.filter((u) => u.status === ACCOUNT_STATUS.ACTIVE).length;
  const activeWallets = allWallets.filter((w) => w.status === WALLET_STATUS.ACTIVE).length;
  const kycPending = allUsers.filter((u) =>
    [KYC_STATUS.SUBMITTED, KYC_STATUS.UNDER_REVIEW, KYC_STATUS.ADDITIONAL_INFO_REQUIRED].includes(u.kycStatus),
  ).length;
  const kycApproved = allUsers.filter((u) => u.kycStatus === KYC_STATUS.APPROVED).length;

  const settledPayments = allPayments.filter((p) => p.status === PAYMENT_STATUS.SETTLED);
  const failedPayments = allPayments.filter((p) => [PAYMENT_STATUS.FAILED, PAYMENT_STATUS.REJECTED].includes(p.status));
  const totalTransactionVolumeByCurrency = new Map();
  for (const p of settledPayments) {
    const prior = totalTransactionVolumeByCurrency.get(p.currency) || 0n;
    totalTransactionVolumeByCurrency.set(p.currency, prior + BigInt(p.amountMinor));
  }

  const merchantCount = allMerchants.length;
  const activeMerchantCount = allMerchants.filter((m) => m.status === MERCHANT_STATUS.ACTIVE).length;

  const walletCurrencyDistribution = new Map();
  for (const w of allWallets) {
    walletCurrencyDistribution.set(w.currency, (walletCurrencyDistribution.get(w.currency) || 0) + 1);
  }

  // Transaction trends: settled-payment count + volume per UTC day, last 14 days.
  const trendDays = 14;
  const now = Date.now();
  const dayBuckets = new Map();
  for (let i = trendDays - 1; i >= 0; i -= 1) {
    const key = new Date(now - i * 86400000).toISOString().slice(0, 10);
    dayBuckets.set(key, { date: key, count: 0, volumeMinorByCurrency: {} });
  }
  for (const p of settledPayments) {
    const key = new Date(p.updatedAt).toISOString().slice(0, 10);
    const bucket = dayBuckets.get(key);
    if (!bucket) continue; // outside the trend window
    bucket.count += 1;
    bucket.volumeMinorByCurrency[p.currency] = (BigInt(bucket.volumeMinorByCurrency[p.currency] || '0') + BigInt(p.amountMinor)).toString();
  }

  const staleCutoff = now - RISK_STALE_DAYS * 86400000;
  const riskAlerts = [
    ...allPayments
      .filter((p) => p.status === PAYMENT_STATUS.UNDER_REVIEW)
      .map((p) => ({ type: 'payment_under_review', entityType: 'Payment', entityId: p.id, since: p.updatedAt })),
    ...allMerchants
      .filter(
        (m) =>
          [MERCHANT_STATUS.PENDING_APPROVAL].includes(m.status) &&
          ['submitted', 'under_review', 'additional_info_required'].includes(m.kybStatus) &&
          new Date(m.updatedAt).getTime() < staleCutoff,
      )
      .map((m) => ({ type: 'merchant_kyb_stale', entityType: 'Merchant', entityId: m.id, since: m.updatedAt })),
    ...allWallets
      .filter((w) => w.status === WALLET_STATUS.FROZEN && w.frozenAt && new Date(w.frozenAt).getTime() < staleCutoff)
      .map((w) => ({ type: 'wallet_frozen_stale', entityType: 'Wallet', entityId: w.id, since: w.frozenAt })),
  ];

  return {
    customers: { total: totalCustomers, active: activeCustomers },
    wallets: { active: activeWallets, currencyDistribution: Object.fromEntries(walletCurrencyDistribution) },
    kyc: { pending: kycPending, approved: kycApproved },
    transactions: {
      totalVolumeMinorByCurrency: Object.fromEntries([...totalTransactionVolumeByCurrency].map(([k, v]) => [k, v.toString()])),
      successful: settledPayments.length,
      failed: failedPayments.length,
      trend: [...dayBuckets.values()],
    },
    merchants: { total: merchantCount, active: activeMerchantCount },
    riskAlerts,
  };
}

// ---------------------------------------------------------------------------
// Customer management (brief: search / profile / KYC status / audit history)
// ---------------------------------------------------------------------------

export async function searchCustomers({ q, status, kycStatus, limit = 50 } = {}) {
  const all = await User.find({}).select('+pinHash');
  let results = all;
  if (q) {
    const needle = String(q).trim().toLowerCase();
    results = results.filter(
      (u) =>
        String(u.phone || '').toLowerCase().includes(needle) ||
        String(u.email || '').toLowerCase().includes(needle) ||
        String(u.legalName || '').toLowerCase().includes(needle) ||
        String(u.id) === needle,
    );
  }
  if (status) results = results.filter((u) => u.status === status);
  if (kycStatus) results = results.filter((u) => u.kycStatus === kycStatus);

  return results
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, limit)
    .map((u) => publicProfile(u));
}

export async function getCustomerProfile(userId, actorRoles = []) {
  const user = await User.findById(userId).select('+pinHash');
  if (!user) throw ApiError.notFound('Customer not found');
  const wallets = await Wallet.find({ ownerUserId: userId });
  const profile = publicProfile(user);
  return {
    ...maskForRole(profile, actorRoles),
    wallets: wallets.map((w) => ({ id: w.id, currency: w.currency, status: w.status, visibility: w.visibility })),
  };
}

/** Restricted: reuses the exact same reviewer check kyc.service.js's own createDocumentAccessToken already enforces — see admin.routes.js's KYC_REVIEWER_ROLES gate on this route. */
export async function listCustomerDocuments(userId) {
  const user = await User.findById(userId);
  if (!user) throw ApiError.notFound('Customer not found');
  return listDocuments(userId);
}

/**
 * A customer's own audit history: every audit event where this user was
 * either the actor (things they did) or the affected entity (things done
 * to or about them — a KYC decision, an account-status change, a wallet
 * freeze). Brief: "View customer audit history."
 */
export async function getCustomerAuditHistory(userId, { limit = 100 } = {}) {
  const user = await User.findById(userId);
  if (!user) throw ApiError.notFound('Customer not found');

  const events = await AuditEvent.find({});
  const relevant = events.filter((e) => String(e.actorId) === String(userId) || (e.entityType === 'User' && String(e.entityId) === String(userId)));

  return relevant
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, limit)
    .map((e) => ({
      id: e.id,
      actorId: e.actorId ? String(e.actorId) : null,
      actorRoles: e.actorRoles,
      action: e.action,
      entityType: e.entityType,
      entityId: e.entityId,
      ipAddress: e.ipAddress,
      createdAt: e.createdAt,
    }));
}

/**
 * System-wide audit log (Module M10 brief: "Audit logs" as its own admin
 * screen, distinct from a single customer's audit history above). Optional
 * filters narrow the view; results are always newest-first and capped by
 * `limit`. Reads the same append-only AuditEvent collection — no separate
 * audit-log store, no second logging path.
 */
export async function listAuditEvents({ actorId, entityType, entityId, action, limit = 100 } = {}) {
  const events = await AuditEvent.find({});
  let results = events;
  if (actorId) results = results.filter((e) => String(e.actorId) === String(actorId));
  if (entityType) results = results.filter((e) => e.entityType === entityType);
  if (entityId) results = results.filter((e) => String(e.entityId) === String(entityId));
  if (action) results = results.filter((e) => e.action.includes(action));

  return results
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, limit)
    .map((e) => ({
      id: e.id,
      actorId: e.actorId ? String(e.actorId) : null,
      actorRoles: e.actorRoles,
      action: e.action,
      entityType: e.entityType,
      entityId: e.entityId,
      ipAddress: e.ipAddress,
      approval: e.approval || null,
      createdAt: e.createdAt,
    }));
}

export default {
  getDashboardMetrics,
  searchCustomers,
  getCustomerProfile,
  listCustomerDocuments,
  getCustomerAuditHistory,
  listAuditEvents,
};
