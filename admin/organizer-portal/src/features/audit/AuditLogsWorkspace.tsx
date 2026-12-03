'use client';

import React, { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import type { ColumnDef } from '@tanstack/react-table';
import { ShieldCheck } from 'lucide-react';
import { useEdition } from '../../providers/edition-provider';
import { auditService } from '../../services/audit.service';
import type { AuditLogItem } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { AlertBanner, EmptyState } from '../../components/feedback/States';
import { DataTable, SearchInput } from '../../components/tables/DataTable';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

export function AuditLogsWorkspace() {
  const { selectedEdition, selectedEditionId } = useEdition();
  const [cursorStack, setCursorStack] = useState<string[]>([]);
  const [filterText, setFilterText] = useState('');
  const currentCursor = cursorStack[cursorStack.length - 1];

  const query = useQuery({
    queryKey: ['admin', 'audit-logs', selectedEditionId, currentCursor],
    queryFn: () => auditService.listAuditLogs(selectedEditionId!, currentCursor, 25),
    enabled: Boolean(selectedEditionId)
  });

  const filteredItems = useMemo(() => {
    const items = query.data?.items ?? [];
    const q = filterText.trim().toLowerCase();
    if (!q) return items;
    return items.filter(
      (item) =>
        item.action.toLowerCase().includes(q) ||
        item.entityType.toLowerCase().includes(q) ||
        (item.actorUserId || '').toLowerCase().includes(q) ||
        (item.requestId || '').toLowerCase().includes(q) ||
        (item.reasonCode || '').toLowerCase().includes(q)
    );
  }, [query.data, filterText]);

  const columns = useMemo<ColumnDef<AuditLogItem, unknown>[]>(
    () => [
      {
        id: 'createdAt',
        header: 'Timestamp (IST)',
        accessorKey: 'createdAt',
        cell: ({ row }) => (
          <span className="tabular-nums text-[11px] text-[var(--muted)]">
            {formatIstDateTime(row.original.createdAt)}
          </span>
        )
      },
      {
        id: 'action',
        header: 'Action',
        accessorKey: 'action',
        cell: ({ row }) => (
          <span className="rounded-md bg-[#F1EBF7] px-2 py-1 font-mono text-[11px] font-semibold text-[#5E3E85]">
            {row.original.action}
          </span>
        )
      },
      {
        id: 'entity',
        header: 'Resource',
        accessorFn: (r) => `${r.entityType} ${r.entityId || ''}`,
        cell: ({ row }) => (
          <div>
            <p className="m-0 font-semibold text-[var(--ink)]">{row.original.entityType}</p>
            <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
              {row.original.entityId || '—'}
            </p>
          </div>
        )
      },
      {
        id: 'actor',
        header: 'Actor',
        accessorFn: (r) => r.actorUserId || r.actorType || 'SYSTEM',
        cell: ({ row }) => (
          <div>
            <p className="m-0 text-xs font-medium text-[var(--ink)]">
              {row.original.actorType || 'ADMIN'}
            </p>
            <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
              {row.original.actorUserId || 'System'}
            </p>
          </div>
        )
      },
      {
        id: 'reasonCode',
        header: 'Reason / Context',
        accessorKey: 'reasonCode',
        cell: ({ row }) => (
          <span className="text-[11px] text-[var(--muted)]">
            {row.original.reasonCode || '—'}
          </span>
        )
      },
      {
        id: 'requestId',
        header: 'Request ID',
        accessorKey: 'requestId',
        cell: ({ row }) => (
          <span className="font-mono text-[10px] text-[var(--muted)]">
            {row.original.requestId || '—'}
          </span>
        )
      }
    ],
    []
  );

  return (
    <OrganizerAppShell section="Audit Logs">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · APPEND-ONLY TRAIL` : 'AUDIT LOGS'}
        title="Security & Business Audit Logs"
        description="Read-only, append-only ledger of administrative reviews, step-up authorizations, refunds, and governance actions."
        actions={
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[#C9E2D4] bg-[#E9F3ED] px-3 py-1.5 text-xs font-semibold text-[#2C5B44]">
            <ShieldCheck className="h-3.5 w-3.5" />
            Immutable Read-Only View
          </span>
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to view its audit trail."
        />
      ) : (
        <div className="space-y-4">
          <AlertBanner tone="info" title="Server-enforced immutability">
            Audit entries are written inside PostgreSQL transactions alongside business mutations and
            cannot be edited or deleted from the Organizer Portal.
          </AlertBanner>

          <DataTable
            data={filteredItems}
            columns={columns}
            isLoading={query.isLoading}
            error={query.error}
            onRetry={() => void query.refetch()}
            showPalaceInEmpty
            emptyTitle="No audit events found"
            emptyDescription="No audit logs matched your current page filter in this edition."
            toolbar={
              <SearchInput
                value={filterText}
                onChange={setFilterText}
                placeholder="Filter current page by action, actor, or request ID…"
                ariaLabel="Filter loaded audit logs"
              />
            }
            pagination={{
              hasNext: Boolean(query.data?.nextCursor),
              hasPrevious: cursorStack.length > 0,
              pageLabel: `Page ${cursorStack.length + 1} · ${query.data?.items.length ?? 0} entries`,
              onPrevious: () => setCursorStack((prev) => prev.slice(0, -1)),
              onNext: () => {
                if (query.data?.nextCursor) {
                  setCursorStack((prev) => [...prev, query.data!.nextCursor!]);
                }
              }
            }}
          />
        </div>
      )}
    </OrganizerAppShell>
  );
}
