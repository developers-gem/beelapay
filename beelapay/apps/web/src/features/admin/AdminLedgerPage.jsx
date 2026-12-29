import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { AppShell } from '../../components/AppShell.jsx';
import { Button } from '../../components/Button.jsx';
import { StatCard } from '../../components/StatCard.jsx';
import { useAuth } from '../auth/AuthContext.jsx';
import { inspectWallet, reconcileWallet, reverseTransaction, adminFreezeWallet } from './adminLedger.api.js';

const FINANCE_ROLES = ['finance_operator', 'admin', 'super_admin'];
const VIEWER_ROLES = ['finance_operator', 'finance_approver', 'compliance', 'admin', 'super_admin'];

export function AdminLedgerPage() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [walletId, setWalletId] = useState('');
  const [lookupId, setLookupId] = useState(null);
  const [transactionId, setTransactionId] = useState('');
  const [reverseReason, setReverseReason] = useState('');
  const [freezeReason, setFreezeReason] = useState('');

  const canView = (user?.roles || []).some((r) => VIEWER_ROLES.includes(r));
  const canOperate = (user?.roles || []).some((r) => FINANCE_ROLES.includes(r));

  const { data: inspection, refetch } = useQuery({
    queryKey: ['admin-wallet-inspect', lookupId],
    queryFn: () => inspectWallet(lookupId),
    enabled: Boolean(lookupId) && canView,
  });

  const reconcile = useMutation({ mutationFn: () => reconcileWallet(lookupId) });
  const reverse = useMutation({
    mutationFn: () => reverseTransaction(transactionId, reverseReason),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['admin-wallet-inspect', lookupId] }),
  });
  const adminFreeze = useMutation({
    mutationFn: () => adminFreezeWallet(lookupId, freezeReason),
    onSuccess: () => refetch(),
  });

  if (!canView) {
    return (
      <AppShell>
        <h1 className="text-2xl font-semibold text-navy-900">Ledger inspection</h1>
        <p className="mt-2 text-sm text-danger">
          Your role does not have access to financial account/ledger inspection.
        </p>
      </AppShell>
    );
  }

  return (
    <AppShell>
      <h1 className="text-2xl font-semibold text-navy-900">Financial account &amp; ledger inspection</h1>
      <p className="mt-1 text-sm text-ink-500">
        Read-only for compliance/finance_operator/finance_approver roles. Controlled operations (reversal, freeze)
        only file a pending approval (Module M10 maker-checker) — a different finance_approver must decide it in the
        Approvals queue before anything actually changes.
      </p>

      <form
        className="card mt-6 flex gap-3"
        onSubmit={(e) => {
          e.preventDefault();
          setLookupId(walletId);
        }}
      >
        <input
          className="input-field"
          placeholder="Wallet ID"
          value={walletId}
          onChange={(e) => setWalletId(e.target.value)}
          required
        />
        <Button type="submit">Inspect wallet</Button>
      </form>

      {inspection && (
        <div className="card mt-6">
          <h2 className="text-lg font-semibold text-navy-900">
            Wallet {inspection.wallet.id} ({inspection.wallet.currency}, {inspection.wallet.status})
          </h2>
          {inspection.balances && (
            <div className="mt-4 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
              <StatCard label="Ledger" value={inspection.balances.ledgerMinor} currency="minor units" />
              <StatCard label="Available" value={inspection.balances.availableMinor} currency="minor units" />
              <StatCard label="Held" value={inspection.balances.heldMinor} currency="minor units" />
              <StatCard label="Pending" value={inspection.balances.pendingMinor} currency="minor units" />
            </div>
          )}

          <div className="mt-6 flex flex-wrap gap-4">
            <Button variant="secondary" onClick={() => reconcile.mutate()} loading={reconcile.isPending}>
              Reconcile against journal history
            </Button>
            {reconcile.data && (
              <span className={`text-sm font-medium ${reconcile.data.matches ? 'text-emerald-600' : 'text-danger'}`}>
                Recomputed: {reconcile.data.recomputedLedgerMinorUnits} —{' '}
                {reconcile.data.matches ? 'matches cached balance' : 'MISMATCH — investigate'}
              </span>
            )}
          </div>

          {canOperate && (
            <div className="mt-6 border-t border-ink-100 pt-6">
              <h3 className="font-semibold text-ink-900">Controlled operations</h3>
              <form
                className="mt-3 flex flex-wrap items-end gap-3"
                onSubmit={(e) => {
                  e.preventDefault();
                  adminFreeze.mutate();
                }}
              >
                <input
                  className="input-field"
                  placeholder="Freeze reason"
                  value={freezeReason}
                  onChange={(e) => setFreezeReason(e.target.value)}
                  required
                />
                <Button type="submit" variant="secondary" loading={adminFreeze.isPending}>
                  Request freeze
                </Button>
              </form>
              {adminFreeze.isSuccess && (
                <p className="mt-2 text-sm text-emerald-600">
                  Request filed ({adminFreeze.data?.id}) — see the Approvals queue.
                </p>
              )}

              <form
                className="mt-3 flex flex-wrap items-end gap-3"
                onSubmit={(e) => {
                  e.preventDefault();
                  reverse.mutate();
                }}
              >
                <input
                  className="input-field"
                  placeholder="Transaction ID to reverse"
                  value={transactionId}
                  onChange={(e) => setTransactionId(e.target.value)}
                  required
                />
                <input
                  className="input-field"
                  placeholder="Reason"
                  value={reverseReason}
                  onChange={(e) => setReverseReason(e.target.value)}
                />
                <Button type="submit" variant="secondary" loading={reverse.isPending}>
                  Request reversal (compensating entry)
                </Button>
              </form>
              {reverse.isSuccess && (
                <p className="mt-2 text-sm text-emerald-600">
                  Request filed ({reverse.data?.id}) — pending a different finance_approver&apos;s decision in the
                  Approvals queue.
                </p>
              )}
              {reverse.isError && (
                <p className="mt-2 text-sm text-danger">
                  {reverse.error?.response?.data?.error?.message || 'Reversal failed'}
                </p>
              )}
            </div>
          )}
        </div>
      )}
    </AppShell>
  );
}

export default AdminLedgerPage;
