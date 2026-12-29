import React, { useState } from 'react';
import { useMutation, useQuery } from '@tanstack/react-query';
import { formatDateTime } from '@beelapay/shared/format';
import { AppShell } from '../../components/AppShell.jsx';
import { Button } from '../../components/Button.jsx';
import { ConfirmDialog } from '../../components/ConfirmDialog.jsx';
import { useToast } from '../../components/Toast.jsx';
import { useAuth } from '../auth/AuthContext.jsx';
import {
  adminSearchCustomers,
  adminFetchCustomer,
  adminFetchCustomerDocuments,
  adminFetchCustomerAuditHistory,
  adminChangeAccountStatus,
  adminRequestWalletFreeze,
  adminRequestWalletUnfreeze,
  fetchDocumentAccessToken,
  documentRawUrl,
} from './adminOps.api.js';

const VIEWER_ROLES = ['finance_operator', 'finance_approver', 'compliance', 'admin', 'super_admin', 'support'];
const DOCUMENT_REVIEWER_ROLES = ['compliance', 'admin', 'super_admin'];
const ACCOUNT_STATUS_MANAGER_ROLES = ['support', 'admin', 'super_admin'];
const FINANCE_OPERATOR_ROLES = ['finance_operator', 'admin', 'super_admin'];
const ACCOUNT_STATUSES = ['active', 'restricted', 'suspended', 'closed'];

/**
 * Customer Management (Module M10 brief): search, profile (masked per the
 * caller's role server-side), KYC status, restricted document review,
 * account freeze/unfreeze with authorization, and audit history.
 */
export function AdminCustomersPage() {
  const { user } = useAuth();
  const canView = (user?.roles || []).some((r) => VIEWER_ROLES.includes(r));
  const canReviewDocuments = (user?.roles || []).some((r) => DOCUMENT_REVIEWER_ROLES.includes(r));
  const canManageAccountStatus = (user?.roles || []).some((r) => ACCOUNT_STATUS_MANAGER_ROLES.includes(r));
  const canOperateWallets = (user?.roles || []).some((r) => FINANCE_OPERATOR_ROLES.includes(r));

  const { showToast } = useToast();
  const [q, setQ] = useState('');
  const [selectedId, setSelectedId] = useState(null);
  const [statusReason, setStatusReason] = useState('');
  const [walletFreezeReason, setWalletFreezeReason] = useState({});
  const [docLinks, setDocLinks] = useState({});
  const [pendingStatus, setPendingStatus] = useState(null);
  const [pendingWalletAction, setPendingWalletAction] = useState(null); // { walletId, action: 'freeze'|'unfreeze' }

  const { data: customers, refetch: refetchSearch } = useQuery({
    queryKey: ['admin-customers', q],
    queryFn: () => adminSearchCustomers({ q: q || undefined }),
    enabled: canView,
  });

  const { data: profile, refetch: refetchProfile } = useQuery({
    queryKey: ['admin-customer', selectedId],
    queryFn: () => adminFetchCustomer(selectedId),
    enabled: canView && Boolean(selectedId),
  });

  const { data: documents } = useQuery({
    queryKey: ['admin-customer-documents', selectedId],
    queryFn: () => adminFetchCustomerDocuments(selectedId),
    enabled: canReviewDocuments && Boolean(selectedId),
  });

  const { data: auditHistory } = useQuery({
    queryKey: ['admin-customer-audit-history', selectedId],
    queryFn: () => adminFetchCustomerAuditHistory(selectedId, { limit: 50 }),
    enabled: canView && Boolean(selectedId),
  });

  const changeStatus = useMutation({
    mutationFn: (status) => adminChangeAccountStatus(selectedId, status, statusReason || undefined),
    onSuccess: () => {
      refetchProfile();
      setPendingStatus(null);
      showToast({ tone: 'success', message: 'Account status updated.' });
    },
  });

  const requestFreeze = useMutation({
    mutationFn: (walletId) => adminRequestWalletFreeze(walletId, walletFreezeReason[walletId] || 'Admin-initiated hold'),
    onSuccess: () => {
      setPendingWalletAction(null);
      showToast({ tone: 'success', message: 'Freeze request filed — pending a different approver.' });
    },
  });
  const requestUnfreeze = useMutation({
    mutationFn: (walletId) => adminRequestWalletUnfreeze(walletId, walletFreezeReason[walletId] || 'Hold lifted'),
    onSuccess: () => {
      setPendingWalletAction(null);
      showToast({ tone: 'success', message: 'Unfreeze request filed — pending a different approver.' });
    },
  });

  const viewDocument = useMutation({
    mutationFn: async (documentId) => {
      const { storageKey, token } = await fetchDocumentAccessToken(documentId);
      return { documentId, url: documentRawUrl({ storageKey, token }) };
    },
    onSuccess: ({ documentId, url }) => setDocLinks((d) => ({ ...d, [documentId]: url })),
  });

  if (!canView) {
    return (
      <AppShell>
        <h1 className="text-2xl font-semibold text-navy-900">Customer management</h1>
        <p className="mt-2 text-sm text-danger">Your role does not have access to customer management.</p>
      </AppShell>
    );
  }

  return (
    <AppShell>
      <h1 className="text-2xl font-semibold text-navy-900">Customer management</h1>
      <p className="mt-1 text-sm text-ink-500">
        Search customers, review their profile and KYC status, review documents with restricted access, freeze/unfreeze
        accounts and wallets, and view audit history (Module M10).
      </p>

      <form
        className="card mt-6 flex gap-3"
        onSubmit={(e) => {
          e.preventDefault();
          refetchSearch();
        }}
      >
        <input
          className="input-field flex-1"
          placeholder="Search by phone, email, name or customer id"
          value={q}
          onChange={(e) => setQ(e.target.value)}
        />
        <Button type="submit">Search</Button>
      </form>

      <div className="mt-6 grid grid-cols-1 gap-6 lg:grid-cols-5">
        <div className="card lg:col-span-2">
          <h2 className="text-lg font-semibold text-navy-900">Results</h2>
          <ul className="mt-3 divide-y divide-ink-100">
            {(customers || []).map((c) => (
              <li key={c.id}>
                <button
                  className={`w-full py-2 text-left text-sm hover:text-navy-900 ${selectedId === c.id ? 'font-semibold text-navy-900' : 'text-ink-700'}`}
                  onClick={() => setSelectedId(c.id)}
                >
                  <span className="block">{c.legalName || c.phone}</span>
                  <span className="block text-xs text-ink-500">
                    {c.phone} · {c.status} · KYC {c.kycStatus}
                  </span>
                </button>
              </li>
            ))}
            {customers && customers.length === 0 && <li className="py-4 text-center text-sm text-ink-500">No matches.</li>}
          </ul>
        </div>

        <div className="card lg:col-span-3">
          <h2 className="text-lg font-semibold text-navy-900">Profile</h2>
          {!selectedId && <p className="mt-3 text-sm text-ink-500">Select a customer from the results.</p>}
          {profile && (
            <>
              <dl className="mt-3 grid grid-cols-2 gap-x-4 gap-y-2 text-sm">
                <dt className="text-ink-500">Legal name</dt>
                <dd className="font-medium text-navy-900">{profile.legalName}</dd>
                <dt className="text-ink-500">Phone</dt>
                <dd className="figure font-medium text-navy-900">{profile.phone}</dd>
                <dt className="text-ink-500">Email</dt>
                <dd className="font-medium text-navy-900">{profile.email || '—'}</dd>
                <dt className="text-ink-500">Account status</dt>
                <dd className="font-medium text-navy-900">{profile.status}</dd>
                <dt className="text-ink-500">KYC status</dt>
                <dd className="font-medium text-navy-900">{profile.kycStatus}</dd>
                <dt className="text-ink-500">Roles</dt>
                <dd className="font-medium text-navy-900">{(profile.roles || []).join(', ')}</dd>
              </dl>
              <p className="mt-2 text-xs text-ink-400">
                Some fields above may be masked depending on your role — unmasked values are visible only to roles that
                need them for their function.
              </p>

              {canManageAccountStatus && (
                <div className="mt-4 border-t border-ink-100 pt-4">
                  <h3 className="font-semibold text-ink-900">Account status</h3>
                  <div className="mt-2 flex flex-wrap items-end gap-3">
                    <input
                      className="input-field"
                      placeholder="Reason"
                      value={statusReason}
                      onChange={(e) => setStatusReason(e.target.value)}
                    />
                    {ACCOUNT_STATUSES.filter((s) => s !== profile.status).map((s) => (
                      <Button key={s} variant="secondary" onClick={() => setPendingStatus(s)}>
                        Set {s}
                      </Button>
                    ))}
                  </div>
                </div>
              )}

              <div className="mt-4 border-t border-ink-100 pt-4">
                <h3 className="font-semibold text-ink-900">Wallets</h3>
                <table className="mt-2 w-full text-sm">
                  <thead className="text-left text-ink-500">
                    <tr>
                      <th className="pb-2">Currency</th>
                      <th className="pb-2">Status</th>
                      {canOperateWallets && <th className="pb-2">Action (requires a separate approver)</th>}
                    </tr>
                  </thead>
                  <tbody>
                    {(profile.wallets || []).map((w) => (
                      <tr key={w.id} className="border-t border-ink-100">
                        <td className="py-2 font-medium">{w.currency}</td>
                        <td className="py-2">{w.status}</td>
                        {canOperateWallets && (
                          <td className="py-2">
                            <div className="flex flex-wrap items-center gap-2">
                              <input
                                className="input-field w-40"
                                placeholder="Reason"
                                value={walletFreezeReason[w.id] || ''}
                                onChange={(e) => setWalletFreezeReason((d) => ({ ...d, [w.id]: e.target.value }))}
                              />
                              {w.status !== 'frozen' && (
                                <button className="text-danger" onClick={() => setPendingWalletAction({ walletId: w.id, action: 'freeze' })}>
                                  Request freeze
                                </button>
                              )}
                              {w.status === 'frozen' && (
                                <button className="text-emerald-600" onClick={() => setPendingWalletAction({ walletId: w.id, action: 'unfreeze' })}>
                                  Request unfreeze
                                </button>
                              )}
                            </div>
                          </td>
                        )}
                      </tr>
                    ))}
                    {(profile.wallets || []).length === 0 && (
                      <tr>
                        <td colSpan={3} className="py-3 text-center text-ink-500">
                          No wallets.
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
                {(requestFreeze.isSuccess || requestUnfreeze.isSuccess) && (
                  <p className="mt-2 text-sm text-emerald-600">
                    Request filed — pending a different finance_approver&apos;s decision in the Approvals queue.
                  </p>
                )}
              </div>

              <div className="mt-4 border-t border-ink-100 pt-4">
                <h3 className="font-semibold text-ink-900">Identity documents</h3>
                {!canReviewDocuments && (
                  <p className="mt-2 text-sm text-ink-500">
                    Restricted to compliance/admin/super_admin — your role cannot list this customer&apos;s documents.
                  </p>
                )}
                {canReviewDocuments && (
                  <table className="mt-2 w-full text-sm">
                    <thead className="text-left text-ink-500">
                      <tr>
                        <th className="pb-2">Type</th>
                        <th className="pb-2">Filename</th>
                        <th className="pb-2">Uploaded</th>
                        <th className="pb-2">Action</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(documents || []).map((d) => (
                        <tr key={d.id} className="border-t border-ink-100">
                          <td className="py-2 font-medium">{d.docType}</td>
                          <td className="py-2">{d.originalFilename}</td>
                          <td className="py-2 text-ink-500">{formatDateTime(d.uploadedAt)}</td>
                          <td className="py-2">
                            {docLinks[d.id] ? (
                              <a className="text-emerald-600 underline" href={docLinks[d.id]} target="_blank" rel="noreferrer">
                                Open (link expires shortly)
                              </a>
                            ) : (
                              <button className="text-emerald-600" onClick={() => viewDocument.mutate(d.id)}>
                                Get access link
                              </button>
                            )}
                          </td>
                        </tr>
                      ))}
                      {documents && documents.length === 0 && (
                        <tr>
                          <td colSpan={4} className="py-3 text-center text-ink-500">
                            No documents uploaded.
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                )}
              </div>

              <div className="mt-4 border-t border-ink-100 pt-4">
                <h3 className="font-semibold text-ink-900">Audit history</h3>
                <table className="mt-2 w-full text-sm">
                  <thead className="text-left text-ink-500">
                    <tr>
                      <th className="pb-2">When</th>
                      <th className="pb-2">Action</th>
                      <th className="pb-2">Entity</th>
                      <th className="pb-2">IP</th>
                    </tr>
                  </thead>
                  <tbody>
                    {(auditHistory || []).map((e) => (
                      <tr key={e.id} className="border-t border-ink-100">
                        <td className="py-2 text-ink-500">{formatDateTime(e.createdAt)}</td>
                        <td className="py-2 font-medium">{e.action}</td>
                        <td className="py-2">
                          {e.entityType} {e.entityId}
                        </td>
                        <td className="py-2 text-ink-500">{e.ipAddress || '—'}</td>
                      </tr>
                    ))}
                    {auditHistory && auditHistory.length === 0 && (
                      <tr>
                        <td colSpan={4} className="py-3 text-center text-ink-500">
                          No audit events yet.
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </>
          )}
        </div>
      </div>

      <ConfirmDialog
        open={Boolean(pendingStatus)}
        title={pendingStatus ? `Set account status to "${pendingStatus}"?` : ''}
        description="This takes effect immediately and is recorded in the audit log."
        confirmLabel={`Set ${pendingStatus}`}
        tone={pendingStatus === 'suspended' || pendingStatus === 'closed' ? 'danger' : 'default'}
        loading={changeStatus.isPending}
        onConfirm={() => changeStatus.mutate(pendingStatus)}
        onCancel={() => setPendingStatus(null)}
      />

      <ConfirmDialog
        open={Boolean(pendingWalletAction)}
        title={pendingWalletAction ? `Request a wallet ${pendingWalletAction.action}?` : ''}
        description="This files a request that a different finance_approver must still decide in the Approvals queue — it does not change the wallet by itself."
        confirmLabel={pendingWalletAction?.action === 'freeze' ? 'Request freeze' : 'Request unfreeze'}
        tone={pendingWalletAction?.action === 'freeze' ? 'danger' : 'default'}
        loading={requestFreeze.isPending || requestUnfreeze.isPending}
        onConfirm={() =>
          pendingWalletAction?.action === 'freeze'
            ? requestFreeze.mutate(pendingWalletAction.walletId)
            : requestUnfreeze.mutate(pendingWalletAction.walletId)
        }
        onCancel={() => setPendingWalletAction(null)}
      />
    </AppShell>
  );
}

export default AdminCustomersPage;
