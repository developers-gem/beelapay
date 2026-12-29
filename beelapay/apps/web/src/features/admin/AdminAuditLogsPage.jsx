import React, { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { formatDateTime } from '@beelapay/shared/format';
import { AppShell } from '../../components/AppShell.jsx';
import { DataTable } from '../../components/DataTable.jsx';
import { adminFetchAuditEvents } from './adminOps.api.js';

/**
 * Audit logs (Phase I brief): the system-wide audit trail, backed by the
 * GET /admin/audit-events endpoint added this phase (previously only a
 * per-customer audit history existed, on the Customer management screen).
 */
export function AdminAuditLogsPage() {
  const [filters, setFilters] = useState({ entityType: '', action: '' });

  const { data: events, isLoading, error, refetch } = useQuery({
    queryKey: ['admin-audit-events', filters],
    queryFn: () =>
      adminFetchAuditEvents({
        entityType: filters.entityType || undefined,
        action: filters.action || undefined,
        limit: 200,
      }),
  });

  return (
    <AppShell>
      <h1 className="text-2xl font-semibold text-navy-900">Audit logs</h1>
      <p className="mt-1 text-sm text-ink-500">Every recorded action across the platform, newest first — who did what, to what, and when.</p>

      <div className="card mt-6">
        <DataTable
          isLoading={isLoading}
          error={error}
          onRetry={refetch}
          rows={events || []}
          pageSize={20}
          emptyTitle="No audit events match this filter"
          searchPlaceholder="Search by entity ID"
          searchableText={(e) => `${e.entityId} ${e.actorId || ''}`}
          filters={
            <>
              <select className="input-field w-40" value={filters.entityType} onChange={(e) => setFilters((f) => ({ ...f, entityType: e.target.value }))}>
                <option value="">All entities</option>
                {['User', 'Payment', 'Wallet', 'Merchant', 'KycCase', 'Device'].map((t) => (
                  <option key={t} value={t}>
                    {t}
                  </option>
                ))}
              </select>
              <input
                className="input-field w-56"
                placeholder="Filter by action (e.g. kyc)"
                value={filters.action}
                onChange={(e) => setFilters((f) => ({ ...f, action: e.target.value }))}
              />
            </>
          }
          columns={[
            { key: 'createdAt', header: 'When', render: (e) => formatDateTime(e.createdAt) },
            { key: 'action', header: 'Action', className: 'figure' },
            { key: 'entity', header: 'Entity', render: (e) => `${e.entityType} ${e.entityId}` },
            { key: 'actorId', header: 'Actor', render: (e) => e.actorId || 'system' },
            { key: 'ipAddress', header: 'IP', render: (e) => e.ipAddress || '—' },
            {
              key: 'approval',
              header: 'Approval',
              render: (e) => (e.approval ? `${e.approval.decision} by ${e.approval.decidedByUserId || '—'}` : '—'),
            },
          ]}
        />
      </div>
    </AppShell>
  );
}

export default AdminAuditLogsPage;
