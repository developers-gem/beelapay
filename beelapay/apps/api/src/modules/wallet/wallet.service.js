import {
  postJournal,
  getWalletBalances as ledgerGetWalletBalances,
  ensureWalletBalanceRow,
  listAccountHistory,
  getOrCreateAccount,
  getAccountByCode,
} from '@beelapay/financial-core';
import { walletAccountCode } from '@beelapay/financial-core/src/chartOfAccounts.js';
import { toMinorUnits, fromMinorUnits } from '@beelapay/financial-core/src/money.js';
import { Wallet } from '../../models/wallet.model.js';
import { ApiError } from '../../utils/ApiError.js';
import { recordAudit } from '../../utils/audit.js';
import { assertCurrencyActive, isWalletOperationActive } from '../../config/countryConfig.js';
import { WALLET_STATUS, WALLET_TRANSITIONS, WALLET_VISIBILITY, WALLET_OWNER_TYPE } from '../../constants/finance.js';
import * as walletLimits from './walletLimits.js';
import * as familyAuthz from '../family/familyAuthorization.js';

function assertWalletOperationActive(op) {
  if (!isWalletOperationActive(op)) {
    throw ApiError.badRequest(`Wallet operation "${op}" is not authorised for this market configuration`);
  }
}

function assertTransition(wallet, toStatus) {
  const allowed = WALLET_TRANSITIONS[wallet.status] || [];
  if (!allowed.includes(toStatus)) {
    throw ApiError.conflict(`Cannot move wallet from "${wallet.status}" to "${toStatus}"`);
  }
}

export function serializeWallet(wallet) {
  return {
    id: wallet.id,
    ownerType: wallet.ownerType,
    ownerUserId: wallet.ownerUserId ? String(wallet.ownerUserId) : null,
    familyId: wallet.familyId ? String(wallet.familyId) : null,
    visibility: wallet.visibility,
    currency: wallet.currency,
    status: wallet.status,
    label: wallet.label,
    dailyLimitMinor: wallet.dailyLimitMinor,
    monthlyLimitMinor: wallet.monthlyLimitMinor,
    createdAt: wallet.createdAt,
    activatedAt: wallet.activatedAt,
    frozenAt: wallet.frozenAt,
    frozenReason: wallet.frozenReason,
    closedAt: wallet.closedAt,
  };
}

export async function createPersonalWallet({ userId, currency, label }, ctx) {
  assertCurrencyActive(currency);
  assertWalletOperationActive('create');

  const existing = await Wallet.findOne({ ownerUserId: userId, currency, ownerType: WALLET_OWNER_TYPE.USER });
  if (existing) {
    throw ApiError.conflict(`You already have a ${currency} wallet`, { walletId: existing.id });
  }

  const wallet = await Wallet.create({
    ownerType: WALLET_OWNER_TYPE.USER,
    ownerUserId: userId,
    visibility: WALLET_VISIBILITY.PRIVATE,
    currency,
    status: WALLET_STATUS.PENDING,
    label: label || null,
  });

  await ensureWalletBalanceRow(wallet.id, currency);
  await getOrCreateAccount({
    code: walletAccountCode(wallet.id, currency),
    type: 'liability',
    currency,
    ownerType: 'customer',
    ownerId: wallet.id,
  });

  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.created',
    entityType: 'Wallet',
    entityId: wallet.id,
    correlationId: ctx.correlationId,
    after: serializeWallet(wallet),
  });

  return serializeWallet(wallet);
}

/** Creates the family's shared wallet — called once by family.service.js when a family is created or a shared wallet is first requested. */
export async function createSharedWallet({ familyId, currency }, ctx) {
  assertCurrencyActive(currency);
  const wallet = await Wallet.create({
    ownerType: WALLET_OWNER_TYPE.FAMILY,
    familyId,
    visibility: WALLET_VISIBILITY.SHARED,
    currency,
    status: WALLET_STATUS.PENDING,
    label: 'Family shared wallet',
  });
  await ensureWalletBalanceRow(wallet.id, currency);
  await getOrCreateAccount({
    code: walletAccountCode(wallet.id, currency),
    type: 'liability',
    currency,
    ownerType: 'customer',
    ownerId: wallet.id,
  });
  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.shared_created',
    entityType: 'Wallet',
    entityId: wallet.id,
    correlationId: ctx.correlationId,
    after: serializeWallet(wallet),
  });
  return wallet;
}

async function loadWalletOr404(walletId) {
  const wallet = await Wallet.findById(walletId);
  if (!wallet) throw ApiError.notFound('Wallet not found');
  return wallet;
}

/** Authorization: does this actor have ANY access to this wallet at all (view-level)? Never grants a master access to an attached member's private wallet. */
export async function assertCanViewWallet(wallet, actor) {
  if (wallet.ownerType === WALLET_OWNER_TYPE.USER) {
    if (String(wallet.ownerUserId) === String(actor.sub)) return;
    throw ApiError.forbidden('You do not have access to this wallet');
  }
  // Shared wallet: any active family member with at least 'view' may see it.
  await familyAuthz.assertFamilyMembership(wallet.familyId, actor.sub, { requirePermission: 'view' });
}

export async function activateWallet(walletId, ctx) {
  assertWalletOperationActive('activate');
  const wallet = await loadWalletOr404(walletId);
  await assertCanViewWallet(wallet, ctx.actor);
  assertTransition(wallet, WALLET_STATUS.ACTIVE);
  const before = serializeWallet(wallet);
  wallet.status = WALLET_STATUS.ACTIVE;
  wallet.activatedAt = new Date();
  await wallet.save();
  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.activated',
    entityType: 'Wallet',
    entityId: wallet.id,
    correlationId: ctx.correlationId,
    before,
    after: serializeWallet(wallet),
  });
  return serializeWallet(wallet);
}

export async function freezeWallet(walletId, { reason }, ctx, { skipOwnershipCheck = false } = {}) {
  assertWalletOperationActive('freeze');
  const wallet = await loadWalletOr404(walletId);
  // SECURITY FIX (QA/security audit): this check was missing, unlike the
  // identical check already present in activateWallet() above — meaning any
  // authenticated customer who learned or guessed another customer's wallet
  // id could freeze (denial-of-service) or unfreeze that wallet with no
  // ownership/family-membership check at all. Mirrors activateWallet's
  // existing authorization pattern. `skipOwnershipCheck` is set only by
  // ledgerAdmin.service.js's adminFreezeWallet(), whose caller is already
  // RBAC-gated to FINANCE_OPERATOR_ROLES at the route layer and further
  // gated by the maker-checker approval-decision check before this ever
  // runs — an admin actor is never the wallet's owner or family member, so
  // the ownership check does not apply to that already-authorized path.
  if (!skipOwnershipCheck) {
    await assertCanViewWallet(wallet, ctx.actor);
  }
  assertTransition(wallet, WALLET_STATUS.FROZEN);
  const before = serializeWallet(wallet);
  wallet.status = WALLET_STATUS.FROZEN;
  wallet.frozenAt = new Date();
  wallet.frozenReason = reason;
  await wallet.save();
  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.frozen',
    entityType: 'Wallet',
    entityId: wallet.id,
    correlationId: ctx.correlationId,
    before,
    after: serializeWallet(wallet),
  });
  return serializeWallet(wallet);
}

export async function unfreezeWallet(walletId, ctx, { skipOwnershipCheck = false } = {}) {
  assertWalletOperationActive('unfreeze');
  const wallet = await loadWalletOr404(walletId);
  // SECURITY FIX (QA/security audit) — see the matching comment in
  // freezeWallet() above: this ownership/family-membership check was
  // missing here too, with the same admin-caller exception.
  if (!skipOwnershipCheck) {
    await assertCanViewWallet(wallet, ctx.actor);
  }
  assertTransition(wallet, WALLET_STATUS.ACTIVE);
  const before = serializeWallet(wallet);
  wallet.status = WALLET_STATUS.ACTIVE;
  wallet.frozenAt = null;
  wallet.frozenReason = null;
  await wallet.save();
  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.unfrozen',
    entityType: 'Wallet',
    entityId: wallet.id,
    correlationId: ctx.correlationId,
    before,
    after: serializeWallet(wallet),
  });
  return serializeWallet(wallet);
}

export async function listWalletsForUser(userId) {
  const personal = await Wallet.find({ ownerUserId: userId, ownerType: WALLET_OWNER_TYPE.USER });
  const sharedWalletIds = await familyAuthz.listAccessibleSharedWalletIds(userId);
  const shared = sharedWalletIds.length ? await Wallet.find({ _id: { $in: sharedWalletIds } }) : [];
  return [...personal, ...shared].map(serializeWallet);
}

export async function getWallet(walletId, actor) {
  const wallet = await loadWalletOr404(walletId);
  await assertCanViewWallet(wallet, actor);
  return serializeWallet(wallet);
}

export async function getBalances(walletId, actor) {
  const wallet = await loadWalletOr404(walletId);
  await assertCanViewWallet(wallet, actor);
  const balances = await ledgerGetWalletBalances(walletId);
  if (!balances) {
    return {
      walletId,
      currency: wallet.currency,
      ledgerMinor: '0',
      availableMinor: '0',
      heldMinor: '0',
      pendingMinor: '0',
    };
  }
  return {
    walletId,
    currency: balances.currency,
    ledgerMinor: balances.ledgerMinorUnits.toString(),
    availableMinor: balances.availableMinorUnits.toString(),
    heldMinor: balances.heldMinorUnits.toString(),
    pendingMinor: balances.pendingMinorUnits.toString(),
  };
}

export async function getHistory(walletId, actor, { limit, before }) {
  const wallet = await loadWalletOr404(walletId);
  await assertCanViewWallet(wallet, actor);
  const account = await getAccountByCode(walletAccountCode(walletId, wallet.currency));
  if (!account) return { entries: [] };
  const rows = await listAccountHistory(account.id, { limit, before });
  return {
    entries: rows.map((row) => ({
      id: row.id,
      transactionId: row.transaction_id,
      direction: row.direction,
      amountMinor: row.amount_minor_units,
      amount: fromMinorUnits(row.amount_minor_units, row.currency),
      currency: row.currency,
      transactionType: row.transaction_type,
      transactionState: row.transaction_state,
      correlationId: row.correlation_id,
      externalReference: row.external_reference,
      createdAt: row.created_at,
    })),
  };
}

/**
 * The one path by which money actually moves between two wallets in this
 * MVP (same-currency; cross-currency goes through the FX module, which
 * calls postJournal itself with its own 4-leg pattern). Every check here —
 * ownership/permission, wallet status, funds, limits — happens before the
 * atomic ledger posting, and the posting itself is still the final,
 * non-bypassable gate (insufficient funds is re-checked there under a row
 * lock, so this pre-check is a fast-fail, not the sole guard).
 */
export async function transferBetweenWallets(
  { sourceWalletId, destinationWalletId, amountMinor, memo, idempotencyKey },
  ctx,
) {
  assertWalletOperationActive('transfer_internal');
  if (!idempotencyKey) throw ApiError.badRequest('An Idempotency-Key header is required for money-moving requests');
  if (sourceWalletId === destinationWalletId) throw ApiError.badRequest('Source and destination wallets must differ');

  const [source, destination] = await Promise.all([
    loadWalletOr404(sourceWalletId),
    loadWalletOr404(destinationWalletId),
  ]);

  if (source.currency !== destination.currency) {
    throw ApiError.badRequest('Cross-currency transfers must go through the FX conversion endpoint');
  }
  if (source.status !== WALLET_STATUS.ACTIVE) throw ApiError.conflict(`Source wallet is ${source.status}, not active`);
  if (destination.status !== WALLET_STATUS.ACTIVE) {
    throw ApiError.conflict(`Destination wallet is ${destination.status}, not active`);
  }

  const amountMinorUnits = BigInt(amountMinor);
  let effectiveDailyLimit = source.dailyLimitMinor;
  let effectiveMonthlyLimit = source.monthlyLimitMinor;

  if (source.ownerType === WALLET_OWNER_TYPE.FAMILY) {
    const member = await familyAuthz.assertFamilyMembership(source.familyId, ctx.actor.sub, {
      requirePermission: 'initiate_transaction',
    });
    const memberLimit = (member.limits || []).find((l) => l.currency === source.currency);
    if (memberLimit) {
      effectiveDailyLimit = memberLimit.dailyLimitMinor;
      effectiveMonthlyLimit = memberLimit.monthlyLimitMinor;
    }
  } else if (String(source.ownerUserId) !== String(ctx.actor.sub)) {
    throw ApiError.forbidden('You do not have access to this wallet');
  }

  await walletLimits.assertWithinLimits({
    walletId: source.id,
    currency: source.currency,
    dailyLimitMinor: effectiveDailyLimit,
    monthlyLimitMinor: effectiveMonthlyLimit,
    amountMinorUnits,
  });

  const result = await postJournal({
    type: 'transfer',
    idempotencyKey,
    correlationId: ctx.correlationId,
    initiatedBy: String(ctx.actor.sub),
    metadata: memo ? { memo } : null,
    legs: [
      {
        accountCode: walletAccountCode(source.id, source.currency),
        currency: source.currency,
        ownerType: 'customer',
        ownerId: source.id,
        direction: 'debit',
        amountMinorUnits,
        walletId: source.id,
        requireSufficientFunds: true,
      },
      {
        accountCode: walletAccountCode(destination.id, destination.currency),
        currency: destination.currency,
        ownerType: 'customer',
        ownerId: destination.id,
        direction: 'credit',
        amountMinorUnits,
        walletId: destination.id,
      },
    ],
  });

  await recordAudit({
    actor: ctx.actor,
    action: 'wallet.transfer',
    entityType: 'Transaction',
    entityId: result.transaction.id,
    correlationId: ctx.correlationId,
    after: { sourceWalletId, destinationWalletId, amountMinor, currency: source.currency },
  });

  return {
    transactionId: result.transaction.id,
    state: result.transaction.state,
    amount: fromMinorUnits(amountMinorUnits, source.currency),
    currency: source.currency,
  };
}

export { toMinorUnits, loadWalletOr404 };

export default {
  createPersonalWallet,
  createSharedWallet,
  assertCanViewWallet,
  activateWallet,
  freezeWallet,
  unfreezeWallet,
  listWalletsForUser,
  getWallet,
  getBalances,
  getHistory,
  transferBetweenWallets,
};
