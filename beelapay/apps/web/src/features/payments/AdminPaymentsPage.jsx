import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { minorToDisplay, formatDateTime } from '@beelapay/shared/format';
import { AppShell } from '../../components/AppShell.jsx';
import { Button } from '../../components/Button.jsx';
import { ConfirmDialog } from '../../components/ConfirmDialog.jsx';
import { useToast } from '../../components/Toast.jsx';
import { useAuth } from '../auth/AuthContext.jsx';
import {
  adminFetchPayments,
  adminDecideCompliance,
  adminReversePayment,
  adminRefundPayment,
  adminManuallyResolvePayment,
  adminSweepStalePayments,
  adminFetchDeadLetters,
  adminRecoverDeadLetter,
  adminFetchProviderConfigs,
  adminSetProviderConfig,
} from './adminPayments.api.js';

const VIEWER_ROLES = ['finance_operator', 'finance_approver', 'compliance', 'admin', 'super_admin'];
const FINANCE_ROLES = ['finance_operator', 'admin', 'super_admin'];
const COMPLIANCE_ROLES = ['compliance', 'admin', 'super_admin'];

const PROVIDER_MODES = ['success', 'failure', 'timeout', 'delayed', 'duplicate_callback', 'invalid_callback', 'outage'];


/**
 * The payment integration monitoring dashboard (Module M07 brief: "Build an
 * integration monitoring dashboard"). Shows live mock-provider simulation
 * config (toggle without redeploying), the dead-letter / manual-exception
 * queue, and read-only payment inspection plus the controlled operations
 * (compliance decision, reverse, refund, manual resolve, stale sweep).
 */
export function AdminPaymentsPage() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const { showToast } = useToast();
  const canView = (user?.roles || []).some((r) => VIEWER_ROLES.includes(r));
  const canOperate = (user?.roles || []).some((r) => FINANCE_ROLES.includes(r));
  const canDecideCompliance = (user?.roles || []).some((r) => COMPLIANCE_ROLES.includes(r));

  const [statusFilter, setStatusFilter] = useState('');
  const [reasonDrafts, setReasonDrafts] = useState({});
  const [configDrafts, setConfigDrafts] = useState({});
  const [pendingAction, setPendingAction] = useState(null); // { paymentId, kind: 'compliance'|'reverse'|'refund'|'resolve', decision?, outcome? }

  const { data: payments, refetch: refetchPayments } = useQuery({
    queryKey: ['admin-payments', statusFilter],
    queryFn: () => adminFetchPayments(statusFilter || undefined),
    enabled: canView,
  });
  const { data: deadLetters, refetch: refetchDeadLetters } = useQuery({
    queryKey: ['admin-dead-letters'],
    queryFn: () => adminFetchDeadLetters('pending'),
    enabled: canOperate,
  });
  const { data: providerConfigs } = useQuery({
    queryKey: ['admin-provider-configs'],
    queryFn: adminFetchProviderConfigs,
    enabled: canView,
  });

  const invalidatePayments = () => {
    queryClient.invalidateQueries({ queryKey: ['admin-payments'] });
    refetchDeadLetters();
  };

  const closeAction = () => setPendingAction(null);

  const decideCompliance = useMutation({
    mutationFn: ({ paymentId, decision }) => adminDecideCompliance(paymentId, decision, reasonDrafts[paymentId]),
    onSuccess: () => {
      invalidatePayments();
      closeAction();
      showToast({ tone: 'success', message: 'Compliance decision recorded.' });
    },
  });
  const reverse = useMutation({
    mutationFn: (paymentId) => adminReversePayment(paymentId, reasonDrafts[paymentId] || 'Reversed via admin console'),
    onSuccess: () => {
      invalidatePayments();
      closeAction();
      showToast({ tone: 'success', message: 'Reversal request filed — pending a different approver.' });
    },
  });
  const refund = useMutation({
    mutationFn: (paymentId) => adminRefundPayment(paymentId, reasonDrafts[paymentId] || 'Refunded via admin console'),
    onSuccess: () => {
      invalidatePayments();
      closeAction();
      showToast({ tone: 'success', message: 'Refund request filed — pending a different approver.' });
    },
  });
  const manualResolve = useMutation({
    mutationFn: ({ paymentId, outcome }) => adminManuallyResolvePayment(paymentId, outcome, reasonDrafts[paymentId]),
    onSuccess: () => {
      invalidatePayments();
      closeAction();
      showToast({ tone: 'success', message: 'Payment manually resolved.' });
    },
  });
  const sweep = useMutation({ mutationFn: adminSweepStalePayments, onSuccess: invalidatePayments });
  const recoverDeadLetter = useMutation({
    mutationFn: ({ dlqId, action }) => adminRecoverDeadLetter(dlqId, action),
    onSuccess: () => refetchDeadLetters(),
  });
  const setProviderConfig = useMutation({
    mutationFn: (provider) => {
      const draft = configDrafts[provider] || {};
      const config = providerConfigs?.find((c) => c.provider === provider);
      return adminSetProviderConfig(provider, draft.mode || config?.mode || 'success', draft.delayMs ? Number(draft.delayMs) : config?.delayMs);
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['admin-provider-configs'] }),
  });

  if (!canView) {
    return (
      <AppShell>
        <h1 className="text-2xl font-semibold text-navy-900">Payment integration monitoring</h1>
        <p className="mt-2 text-sm text-danger">Your role does not have access to the payment monitoring dashboard.</p>
      </AppShell>
    );
  }

  return (
    <AppShell>
      <h1 className="text-2xl font-semibold text-navy-900">Payment integration monitoring</h1>
      <p className="mt-1 text-sm text-ink-500">
        Live mock-provider simulation config, dead-letter / manual exception recovery, and payment inspection. A
        reversal or refund request here only files a pending approval (Module M10 maker-checker) — a different
        finance_approver must decide it in the Approvals queue before the money actually moves.
      </p>

      <div className="card mt-6">
        <h2 className="text-lg font-semibold text-navy-900">Provider simulation (mock integrations)</h2>
        <table className="mt-4 w-full text-sm">
          <thead className="text-left text-ink-500">
            <tr>
              <th className="pb-2">Provider</th>
              <th className="pb-2">Mode</th>
              <th className="pb-2">Delay (ms)</th>
              <th className="pb-2">Last updated</th>
              {canOperate && <th className="pb-2">Action</th>}
            </tr>
          </thead>
          <tbody>
            {(providerConfigs || []).map((c) => (
              <tr key={c.provider} className="border-t border-ink-100">
                <td className="py-2 font-medium">{c.provider}</td>
                <td className="py-2">
                  {canOperate ? (
                    <select
                      className="input-field"
                      value={configDrafts[c.provider]?.mode ?? c.mode}
                      onChange={(e) => setConfigDrafts((d) => ({ ...d, [c.provider]: { ...d[c.provider], mode: e.target.value } }))}
                    >
                      {PROVIDER_MODES.map((m) => (
                        <option key={m} value={m}>
                          {m}
                        </option>
                      ))}
                    </select>
                  ) : (
                    c.mode
                  )}
                </td>
                <td className="py-2">
                  {canOperate ? (
                    <input
                      className="input-field w-24"
                      type="number"
                      value={configDrafts[c.provider]?.delayMs ?? c.delayMs}
                      onChange={(e) => setConfigDrafts((d) => ({ ...d, [c.provider]: { ...d[c.provider], delayMs: e.target.value } }))}
                    />
                  ) : (
                    c.delayMs
                  )}
                </td>
                <td className="py-2 text-ink-500">{formatDateTime(c.updatedAt)}</td>
                {canOperate && (
                  <td className="py-2">
                    <Button variant="secondary" loading={setProviderConfig.isPending} onClick={() => setProviderConfig.mutate(c.provider)}>
                      Apply
                    </Button>
                  </td>
                )}
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {canOperate && (
        <div className="card mt-8">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-semibold text-navy-900">Dead-letter / manual exception queue</h2>
            <Button variant="secondary" loading={sweep.isPending} onClick={() => sweep.mutate()}>
              Sweep stale pending payments
            </Button>
          </div>
          {sweep.data && (
            <p className="mt-2 text-sm text-ink-500">
              Flagged {sweep.data.flaggedPaymentIds.length} stale payment(s).
            </p>
          )}
          <table className="mt-4 w-full text-sm">
            <thead className="text-left text-ink-500">
              <tr>
                <th className="pb-2">Date</th>
                <th className="pb-2">Kind</th>
                <th className="pb-2">Provider</th>
                <th className="pb-2">Error</th>
                <th className="pb-2">Action</th>
              </tr>
            </thead>
            <tbody>
              {(deadLetters || []).map((d) => (
                <tr key={d.id} className="border-t border-ink-100 align-top">
                  <td className="py-2">{formatDateTime(d.createdAt)}</td>
                  <td className="py-2">{d.kind}</td>
                  <td className="py-2">{d.provider || '—'}</td>
                  <td className="py-2 text-ink-500">{d.error}</td>
                  <td className="py-2">
                    <div className="flex gap-2">
                      <button className="text-emerald-600" onClick={() => recoverDeadLetter.mutate({ dlqId: d.id, action: 'retry' })}>
                        Retry
                      </button>
                      <button className="text-emerald-600" onClick={() => recoverDeadLetter.mutate({ dlqId: d.id, action: 'resolve' })}>
                        Resolve
                      </button>
                      <button className="text-danger" onClick={() => recoverDeadLetter.mutate({ dlqId: d.id, action: 'discard' })}>
                        Discard
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
              {deadLetters && deadLetters.length === 0 && (
                <tr>
                  <td colSpan={5} className="py-4 text-center text-ink-500">
                    Nothing pending.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      )}

      <div className="card mt-8">
        <div className="flex items-center justify-between">
          <h2 className="text-lg font-semibold text-navy-900">Payments</h2>
          <select className="input-field w-48" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
            <option value="">All statuses</option>
            {['initiated', 'validated', 'authorized', 'processing', 'posted', 'settled', 'pending', 'failed', 'reversed', 'refunded', 'rejected', 'under_review'].map(
              (s) => (
                <option key={s} value={s}>
                  {s}
                </option>
              ),
            )}
          </select>
        </div>
        <table className="mt-4 w-full text-sm">
          <thead className="text-left text-ink-500">
            <tr>
              <th className="pb-2">Date</th>
              <th className="pb-2">Type / rail</th>
              <th className="pb-2 text-right">Amount</th>
              <th className="pb-2">Status</th>
              <th className="pb-2">Reason / note</th>
              <th className="pb-2">Action</th>
            </tr>
          </thead>
          <tbody>
            {(payments || []).map((p) => (
              <tr key={p.id} className="border-t border-ink-100 align-top">
                <td className="py-2">{formatDateTime(p.createdAt)}</td>
                <td className="py-2">
                  {p.type} / {p.rail}
                </td>
                <td className="figure py-2 text-right">
                  {minorToDisplay(p.amountMinor)} {p.currency}
                </td>
                <td className="py-2 font-medium">{p.status}</td>
                <td className="py-2">
                  <input
                    className="input-field"
                    placeholder="Reason / note"
                    value={reasonDrafts[p.id] || ''}
                    onChange={(e) => setReasonDrafts((d) => ({ ...d, [p.id]: e.target.value }))}
                  />
                </td>
                <td className="py-2">
                  <div className="flex flex-wrap gap-2">
                    {p.status === 'under_review' && canDecideCompliance && (
                      <>
                        <button className="text-emerald-600" onClick={() => setPendingAction({ paymentId: p.id, kind: 'compliance', decision: 'approve' })}>
                          Approve
                        </button>
                        <button className="text-danger" onClick={() => setPendingAction({ paymentId: p.id, kind: 'compliance', decision: 'reject' })}>
                          Reject
                        </button>
                      </>
                    )}
                    {p.status === 'settled' && canOperate && (
                      <>
                        <button className="text-ink-700" onClick={() => setPendingAction({ paymentId: p.id, kind: 'reverse' })}>
                          Request reversal
                        </button>
                        <button className="text-ink-700" onClick={() => setPendingAction({ paymentId: p.id, kind: 'refund' })}>
                          Request refund
                        </button>
                      </>
                    )}
                    {(p.status === 'processing' || p.status === 'pending') && canOperate && (
                      <>
                        <button className="text-emerald-600" onClick={() => setPendingAction({ paymentId: p.id, kind: 'resolve', outcome: 'success' })}>
                          Resolve: success
                        </button>
                        <button className="text-danger" onClick={() => setPendingAction({ paymentId: p.id, kind: 'resolve', outcome: 'failure' })}>
                          Resolve: failure
                        </button>
                      </>
                    )}
                  </div>
                </td>
              </tr>
            ))}
            {payments && payments.length === 0 && (
              <tr>
                <td colSpan={6} className="py-4 text-center text-ink-500">
                  No payments match this filter.
                </td>
              </tr>
            )}
          </tbody>
        </table>
        {(reverse.isSuccess || refund.isSuccess) && (
          <p className="mt-2 text-sm text-emerald-600">
            Request filed ({(reverse.data || refund.data)?.id}) — pending a different finance_approver&apos;s decision
            in the Approvals queue.
          </p>
        )}
        {(decideCompliance.isError || reverse.isError || refund.isError || manualResolve.isError) && (
          <p className="mt-2 text-sm text-danger">
            {decideCompliance.error?.friendlyMessage ||
              reverse.error?.friendlyMessage ||
              refund.error?.friendlyMessage ||
              manualResolve.error?.friendlyMessage ||
              'Action failed'}
          </p>
        )}
        <div className="mt-3">
          <Button variant="secondary" onClick={() => refetchPayments()}>
            Refresh
          </Button>
        </div>
      </div>

      <ConfirmDialog
        open={Boolean(pendingAction)}
        title={(() => {
          if (!pendingAction) return '';
          if (pendingAction.kind === 'compliance') return pendingAction.decision === 'approve' ? 'Approve this payment?' : 'Reject this payment?';
          if (pendingAction.kind === 'reverse') return 'Request a reversal?';
          if (pendingAction.kind === 'refund') return 'Request a refund?';
          return pendingAction.outcome === 'success' ? 'Resolve this payment as successful?' : 'Resolve this payment as failed?';
        })()}
        description={
          pendingAction?.kind === 'compliance'
            ? 'This takes effect immediately.'
            : 'This files a request that a different finance_approver must still decide in the Approvals queue.'
        }
        confirmLabel="Confirm"
        tone={pendingAction?.decision === 'reject' || pendingAction?.outcome === 'failure' ? 'danger' : 'default'}
        loading={decideCompliance.isPending || reverse.isPending || refund.isPending || manualResolve.isPending}
        onConfirm={() => {
          if (!pendingAction) return;
          if (pendingAction.kind === 'compliance') decideCompliance.mutate({ paymentId: pendingAction.paymentId, decision: pendingAction.decision });
          else if (pendingAction.kind === 'reverse') reverse.mutate(pendingAction.paymentId);
          else if (pendingAction.kind === 'refund') refund.mutate(pendingAction.paymentId);
          else manualResolve.mutate({ paymentId: pendingAction.paymentId, outcome: pendingAction.outcome });
        }}
        onCancel={closeAction}
      />
    </AppShell>
  );
}

export default AdminPaymentsPage;
