'use client';

import React, { Suspense, useMemo, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { ColumnDef } from '@tanstack/react-table';
import {
  AlertTriangle,
  CheckCircle2,
  Clock,
  CreditCard,
  Download,
  RefreshCw,
  RotateCcw,
  ShieldCheck
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { paymentsService } from '../../services/payments.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { PaymentOrderRecord, PaymentState } from '../../services/api/types';
import {
  formatCompactInrFromPaise,
  formatInrFromPaise,
  formatIstDateTime
} from '../../lib/format';
import { MetricCard, PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import { StepUpDialog } from '../../components/dialogs/StepUpDialog';
import { AlertBanner, EmptyState } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput
} from '../../components/forms/FormFields';
import { DataTable, SearchInput } from '../../components/tables/DataTable';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';

const PAYMENT_STATES: PaymentState[] = [
  'CAPTURED',
  'AUTHORIZED',
  'PENDING',
  'ORDER_CREATED',
  'FAILED',
  'EXCEPTION',
  'REFUND_PENDING',
  'PARTIALLY_REFUNDED',
  'REFUNDED'
];

function FinanceWorkspaceInner() {
  const searchParams = useSearchParams();
  const initialState = (searchParams.get('state') as PaymentState) || '';
  const { user } = useAuth();
  const { selectedEdition, selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [stateFilter, setStateFilter] = useState<PaymentState | ''>(initialState);
  const [search, setSearch] = useState('');
  const [activePayment, setActivePayment] = useState<PaymentOrderRecord | null>(null);

  const [refundAmountRupees, setRefundAmountRupees] = useState('');
  const [refundReason, setRefundReason] = useState('');
  const [approveRefundId, setApproveRefundId] = useState<string | null>(null);
  const [rejectDraft, setRejectDraft] = useState<{ refundId: string; reason: string } | null>(null);
  const [rejectStepUp, setRejectStepUp] = useState<{ refundId: string; reason: string } | null>(null);

  const paymentsQuery = useQuery({
    queryKey: ['admin', 'payments', selectedEditionId, stateFilter],
    queryFn: () =>
      paymentsService.listPayments(selectedEditionId!, stateFilter || undefined),
    enabled: Boolean(selectedEditionId)
  });

  const reconcileMutation = useMutation({
    mutationFn: (paymentId: string) =>
      paymentsService.reconcilePayment(selectedEditionId!, paymentId),
    onSuccess: async (res) => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'payments', selectedEditionId] });
      notify({
        title: 'Reconciliation completed',
        description: `State: ${res.state}${res.providerStatus ? ` (Provider: ${res.providerStatus})` : ''}`,
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Reconciliation failed', description: getErrorMessage(err), tone: 'error' })
  });

  const initiateRefundMutation = useMutation({
    mutationFn: (payload: { paymentId: string; amountPaise: number; reason: string }) =>
      paymentsService.initiateRefund(selectedEditionId!, payload.paymentId, {
        amountPaise: payload.amountPaise,
        reason: payload.reason
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'payments', selectedEditionId] });
      setRefundAmountRupees('');
      setRefundReason('');
      setActivePayment(null);
      notify({
        title: 'Refund request initiated',
        description: 'A distinct second finance approver must authorize and execute this refund.',
        tone: 'success'
      });
    },
    onError: (err) => notify({ title: 'Unable to initiate refund', description: getErrorMessage(err), tone: 'error' })
  });

  const handleDownloadReceipt = async (paymentId: string) => {
    try {
      const res = await paymentsService.downloadReceipt(paymentId);
      const url = URL.createObjectURL(res.blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = res.filename || `receipt-${paymentId.slice(0, 8)}.pdf`;
      document.body.appendChild(link);
      link.click();
      link.remove();
      window.setTimeout(() => URL.revokeObjectURL(url), 1000);
    } catch (err) {
      notify({ title: 'Receipt unavailable', description: getErrorMessage(err), tone: 'error' });
    }
  };

  const allPayments = paymentsQuery.data ?? [];

  const filteredPayments = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return allPayments;
    return allPayments.filter(
      (p) =>
        p.providerOrderId.toLowerCase().includes(q) ||
        (p.providerPaymentId || '').toLowerCase().includes(q) ||
        (p.receipt?.receiptNumber || '').toLowerCase().includes(q) ||
        p.applicationId.toLowerCase().includes(q)
    );
  }, [allPayments, search]);

  const metrics = useMemo(() => {
    let capturedPaise = 0;
    let refundedPaise = 0;
    let capturedCount = 0;
    let pendingCount = 0;
    let failedCount = 0;
    let exceptionCount = 0;

    for (const p of allPayments) {
      if (p.state === 'CAPTURED' || p.state === 'PARTIALLY_REFUNDED') {
        capturedPaise += p.amountPaise;
        capturedCount += 1;
      }
      refundedPaise += p.refundedAmountPaise;
      if (p.state === 'PENDING' || p.state === 'ORDER_CREATED' || p.state === 'AUTHORIZED') {
        pendingCount += 1;
      }
      if (p.state === 'FAILED') failedCount += 1;
      if (p.state === 'EXCEPTION') exceptionCount += 1;
    }

    return {
      capturedPaise,
      refundedPaise,
      capturedCount,
      pendingCount,
      failedCount,
      exceptionCount
    };
  }, [allPayments]);

  const pendingRefundRequests = useMemo(() => {
    return allPayments.flatMap((payment) =>
      (payment.refunds ?? [])
        .filter((r) => r.state === 'REQUESTED')
        .map((refund) => ({ refund, payment }))
    );
  }, [allPayments]);

  const columns = useMemo<ColumnDef<PaymentOrderRecord, unknown>[]>(
    () => [
      {
        id: 'orderRef',
        header: 'Order / Payment Ref',
        accessorKey: 'providerOrderId',
        cell: ({ row }) => (
          <div>
            <p className="m-0 font-mono text-xs font-semibold text-[var(--ink)]">
              {row.original.providerOrderId}
            </p>
            <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
              {row.original.providerPaymentId || 'Awaiting capture'}
            </p>
          </div>
        )
      },
      {
        id: 'contestant',
        header: 'Contestant',
        accessorFn: (r) => r.application?.fullName || r.application?.contestantCode || r.applicationId,
        cell: ({ row }) => {
          const appInfo = row.original.application;
          return (
            <Link
              href={`/contestants/${row.original.applicationId}`}
              onClick={(e) => e.stopPropagation()}
              className="group inline-block no-underline"
            >
              <span className="block text-xs font-semibold text-[#5E4A68] group-hover:underline">
                {appInfo?.fullName || 'Contestant Profile'}
              </span>
              <span className="block font-mono text-[10px] text-[var(--muted)]">
                {appInfo?.contestantCode || row.original.applicationId.slice(0, 8)}
              </span>
            </Link>
          );
        }
      },
      {
        id: 'amount',
        header: 'Amount (INR)',
        accessorKey: 'amountPaise',
        cell: ({ row }) => (
          <div>
            <span className="tabular-nums font-semibold text-[var(--ink)]">
              {formatInrFromPaise(row.original.amountPaise)}
            </span>
            {row.original.refundedAmountPaise > 0 && (
              <p className="m-0 text-[10px] text-[#946A2C]">
                Refunded: {formatInrFromPaise(row.original.refundedAmountPaise)}
              </p>
            )}
          </div>
        )
      },
      {
        id: 'state',
        header: 'Payment State',
        accessorKey: 'state',
        cell: ({ row }) => <StatusBadge status={row.original.state} />
      },
      {
        id: 'receipt',
        header: 'Receipt',
        accessorFn: (r) => r.receipt?.receiptNumber ?? '',
        cell: ({ row }) =>
          row.original.receipt ? (
            <button
              type="button"
              onClick={(e) => {
                e.stopPropagation();
                void handleDownloadReceipt(row.original.id);
              }}
              className="inline-flex items-center gap-1 rounded-lg border border-[#E5DCE8] bg-white px-2.5 py-1 text-[11px] font-semibold text-[#5E4A68] hover:bg-[#FAF7FB]"
            >
              <Download className="h-3 w-3" />
              {row.original.receipt.receiptNumber}
            </button>
          ) : (
            <span className="text-[11px] text-[var(--muted)]">Pending</span>
          )
      },
      {
        id: 'createdAt',
        header: 'Date (IST)',
        accessorKey: 'createdAt',
        cell: ({ row }) => (
          <span className="tabular-nums text-[11px] text-[var(--muted)]">
            {formatIstDateTime(row.original.capturedAt || row.original.createdAt)}
          </span>
        )
      },
      {
        id: 'actions',
        header: '',
        enableHiding: false,
        enableSorting: false,
        cell: ({ row }) => (
          <div className="flex justify-end gap-2">
            <SecondaryButton
              type="button"
              onClick={(e) => {
                e.stopPropagation();
                setActivePayment(row.original);
              }}
              className="px-3 py-1.5 text-[11px]"
            >
              Details
            </SecondaryButton>
          </div>
        )
      }
    ],
    []
  );

  return (
    <OrganizerAppShell section="Payments & Refunds">
      <PageHeader
        eyebrow={selectedEdition ? `${selectedEdition.editionLabel} · RAZORPAY FINANCE` : 'FINANCE'}
        title="Payments & Refunds"
        description="Monitor Razorpay registration payments, reconcile gateway discrepancies, download receipts, and enforce dual-control refund approvals."
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to view its payment ledger."
        />
      ) : (
        <div className="space-y-6">
          <ResponsiveGrid cols={4}>
            <MetricCard
              title="Total collected"
              value={formatCompactInrFromPaise(metrics.capturedPaise)}
              note={`${metrics.capturedCount} captured orders`}
              icon={<CreditCard className="h-4 w-4" />}
              tone="green"
              loading={paymentsQuery.isLoading}
            />
            <MetricCard
              title="Pending / in-flight"
              value={metrics.pendingCount}
              note={`${metrics.failedCount} failed attempts`}
              icon={<Clock className="h-4 w-4" />}
              tone="gold"
              loading={paymentsQuery.isLoading}
            />
            <MetricCard
              title="Total refunded"
              value={formatCompactInrFromPaise(metrics.refundedPaise)}
              note={`${pendingRefundRequests.length} pending approvals`}
              icon={<RotateCcw className="h-4 w-4" />}
              tone="violet"
              loading={paymentsQuery.isLoading}
            />
            <MetricCard
              title="Reconciliation exceptions"
              value={metrics.exceptionCount}
              note="Duplicate captures or mismatches"
              icon={<AlertTriangle className="h-4 w-4" />}
              tone="crimson"
              loading={paymentsQuery.isLoading}
            />
          </ResponsiveGrid>

          {/* Dual-control Pending Refund Approvals */}
          {pendingRefundRequests.length > 0 && (
            <PanelCard
              title="Pending refund approvals (Two-Person Control)"
              subtitle="An officer who initiated a refund cannot approve their own request. Approval executes immediately via Razorpay."
            >
              <div className="space-y-3">
                {pendingRefundRequests.map(({ refund, payment }) => {
                  const isSelfInitiated = Boolean(user?.id && refund.initiatedByUserId === user.id);
                  return (
                    <div
                      key={refund.id}
                      className="flex flex-col justify-between gap-3 rounded-xl border border-[#ECDABA] bg-[#FBF6EC] p-4 sm:flex-row sm:items-center"
                    >
                      <div className="space-y-1 text-xs">
                        <div className="flex items-center gap-2">
                          <strong className="text-sm text-[var(--ink)]">
                            {formatInrFromPaise(refund.amountPaise)}
                          </strong>
                          <StatusBadge status={refund.state} />
                          <span className="font-mono text-[11px] text-[var(--muted)]">
                            Order {payment.providerOrderId}
                          </span>
                        </div>
                        <p className="m-0 text-[#5C4E63]">Reason: {refund.reason}</p>
                        <p
                          className="m-0 text-[11px] text-[var(--muted)]"
                          title={refund.initiatedByUserId}
                        >
                          Requested by{' '}
                          <span className="font-mono">
                            {refund.initiatedByUserId.slice(0, 8)}
                          </span>{' '}
                          · {formatIstDateTime(refund.createdAt)}
                        </p>
                      </div>
                      <PermissionGate capability="REFUND_APPROVE">
                        <div className="flex flex-wrap items-center gap-2">
                          <SecondaryButton
                            type="button"
                            disabled={isSelfInitiated}
                            title={
                              isSelfInitiated
                                ? 'Separation of duties: you initiated this refund.'
                                : 'Reject refund request'
                            }
                            onClick={() => setRejectDraft({ refundId: refund.id, reason: '' })}
                            className="border-[#E6B8B8] text-[#9A3434] hover:bg-[#FDF2F2]"
                          >
                            Reject Refund
                          </SecondaryButton>
                          <PrimaryButton
                            type="button"
                            disabled={isSelfInitiated}
                            title={
                              isSelfInitiated
                                ? 'Separation of duties: you initiated this refund.'
                                : 'Approve & execute refund'
                            }
                            onClick={() => setApproveRefundId(refund.id)}
                          >
                            <ShieldCheck className="h-4 w-4" />
                            {isSelfInitiated ? 'Awaiting Second Approver' : 'Approve & Execute'}
                          </PrimaryButton>
                        </div>
                      </PermissionGate>
                    </div>
                  );
                })}
              </div>
            </PanelCard>
          )}

          {/* Transaction Table */}
          <DataTable
            data={filteredPayments}
            columns={columns}
            isLoading={paymentsQuery.isLoading}
            error={paymentsQuery.error}
            onRetry={() => void paymentsQuery.refetch()}
            showPalaceInEmpty
            emptyTitle="No payment transactions found"
            emptyDescription="Registration payment orders and Razorpay settlement records for this edition will appear here."
            onRowClick={(row) => setActivePayment(row)}
            toolbar={
              <>
                <SearchInput
                  value={search}
                  onChange={setSearch}
                  placeholder="Search order ID, payment ID, or receipt…"
                  ariaLabel="Search payments"
                />
                <SelectField
                  aria-label="Filter by payment state"
                  value={stateFilter}
                  onChange={(e) => setStateFilter(e.target.value as PaymentState | '')}
                  className="h-10 w-full py-1.5 text-xs sm:w-48"
                >
                  <option value="">All payment states</option>
                  {PAYMENT_STATES.map((st) => (
                    <option key={st} value={st}>
                      {st}
                    </option>
                  ))}
                </SelectField>
              </>
            }
          />
        </div>
      )}

      {/* Payment Detail, Reconcile & Initiate Refund Modal */}
      <ModalDialog
        open={Boolean(activePayment)}
        onClose={() => setActivePayment(null)}
        title="Payment Order Details"
        eyebrow={activePayment?.providerOrderId}
        maxWidthClass="max-w-xl"
      >
        {activePayment && (
          <div className="space-y-5">
            <dl className="grid grid-cols-2 gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4 text-xs">
              <div>
                <dt className="text-[var(--muted)]">Amount</dt>
                <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                  {formatInrFromPaise(activePayment.amountPaise)} ({activePayment.currency})
                </dd>
              </div>
              <div>
                <dt className="text-[var(--muted)]">State</dt>
                <dd className="m-0 mt-1">
                  <StatusBadge status={activePayment.state} />
                </dd>
              </div>
              <div>
                <dt className="text-[var(--muted)]">Razorpay Order ID</dt>
                <dd className="m-0 mt-1 font-mono text-[11px]">{activePayment.providerOrderId}</dd>
              </div>
              <div>
                <dt className="text-[var(--muted)]">Razorpay Payment ID</dt>
                <dd className="m-0 mt-1 font-mono text-[11px]">
                  {activePayment.providerPaymentId || '—'}
                </dd>
              </div>
              <div>
                <dt className="text-[var(--muted)]">Contestant application</dt>
                <dd className="m-0 mt-1 text-xs font-semibold">
                  <Link
                    href={`/contestants/${activePayment.applicationId}`}
                    className="text-[#7955A5] no-underline hover:underline"
                  >
                    {activePayment.application?.fullName ||
                      activePayment.application?.contestantCode ||
                      'Open contestant profile'}{' '}
                    →
                  </Link>
                </dd>
              </div>
              <div>
                <dt className="text-[var(--muted)]">Captured at (IST)</dt>
                <dd className="m-0 mt-1">{formatIstDateTime(activePayment.capturedAt)}</dd>
              </div>
            </dl>

            <div className="flex flex-wrap gap-2">
              {activePayment.receipt && (
                <SecondaryButton
                  type="button"
                  onClick={() => void handleDownloadReceipt(activePayment.id)}
                >
                  <Download className="h-3.5 w-3.5" />
                  Download Receipt ({activePayment.receipt.receiptNumber})
                </SecondaryButton>
              )}
              <PermissionGate capability="PAYMENT_RECONCILE">
                <SecondaryButton
                  type="button"
                  disabled={reconcileMutation.isPending}
                  onClick={() => reconcileMutation.mutate(activePayment.id)}
                >
                  <RefreshCw className="h-3.5 w-3.5" />
                  {reconcileMutation.isPending ? 'Reconciling…' : 'Reconcile with Razorpay'}
                </SecondaryButton>
              </PermissionGate>
            </div>

            {activePayment.refunds && activePayment.refunds.length > 0 && (
              <div className="space-y-2">
                <h4 className="m-0 text-xs font-semibold text-[var(--ink)]">Refund history</h4>
                {activePayment.refunds.map((r) => (
                  <div
                    key={r.id}
                    className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[var(--line)] px-3 py-2 text-xs"
                  >
                    <div className="space-y-0.5">
                      <div>
                        <strong>{formatInrFromPaise(r.amountPaise)}</strong> · {r.reason}
                      </div>
                      {r.rejectionReason && (
                        <p className="m-0 text-[11px] text-[#9A3434]">
                          Rejected: {r.rejectionReason}
                        </p>
                      )}
                    </div>
                    <div className="flex items-center gap-2">
                      <StatusBadge status={r.state} />
                      {r.state === 'REQUESTED' && (
                        <PermissionGate capability="REFUND_APPROVE">
                          <SecondaryButton
                            type="button"
                            disabled={Boolean(user?.id && r.initiatedByUserId === user.id)}
                            onClick={() => {
                              setActivePayment(null);
                              setRejectDraft({ refundId: r.id, reason: '' });
                            }}
                            className="px-2.5 py-1 text-[11px]"
                          >
                            Reject
                          </SecondaryButton>
                        </PermissionGate>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}

            {(activePayment.state === 'CAPTURED' ||
              activePayment.state === 'PARTIALLY_REFUNDED' ||
              activePayment.state === 'EXCEPTION') && (
              <PermissionGate capability="REFUND_INITIATE">
                <form
                  onSubmit={(e) => {
                    e.preventDefault();
                    const paise = Math.round(Number(refundAmountRupees) * 100);
                    if (!Number.isFinite(paise) || paise < 100) {
                      notify({ title: 'Enter a valid refund amount (min ₹1)', tone: 'error' });
                      return;
                    }
                    initiateRefundMutation.mutate({
                      paymentId: activePayment.id,
                      amountPaise: paise,
                      reason: refundReason
                    });
                  }}
                  className="space-y-3 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4"
                >
                  <AlertBanner tone="info" title="Maker-Checker Refund Control">
                    Initiating a refund creates a <code>REQUESTED</code> refund record. Another
                    authorized finance officer must approve it with step-up MFA.
                  </AlertBanner>
                  <FormField
                    label={`Refund amount in INR (max ${formatInrFromPaise(
                      activePayment.amountPaise - activePayment.refundedAmountPaise
                    )})`}
                    htmlFor="ref-amt"
                    required
                  >
                    <TextInput
                      id="ref-amt"
                      type="number"
                      min="1"
                      step="0.01"
                      required
                      placeholder="2500"
                      value={refundAmountRupees}
                      onChange={(e) => setRefundAmountRupees(e.target.value)}
                    />
                  </FormField>
                  <FormField label="Refund justification" htmlFor="ref-reason" required>
                    <TextAreaField
                      id="ref-reason"
                      required
                      minLength={5}
                      placeholder="Duplicate capture exception verified against Razorpay settlement…"
                      value={refundReason}
                      onChange={(e) => setRefundReason(e.target.value)}
                    />
                  </FormField>
                  <FormActions>
                    <PrimaryButton type="submit" disabled={initiateRefundMutation.isPending}>
                      <CheckCircle2 className="h-4 w-4" />
                      {initiateRefundMutation.isPending ? 'Submitting…' : 'Initiate Refund Request'}
                    </PrimaryButton>
                  </FormActions>
                </form>
              </PermissionGate>
            )}
          </div>
        )}
      </ModalDialog>

      {/* Step-up Approval Dialog for Checker Refund Execution */}
      <StepUpDialog
        open={Boolean(approveRefundId)}
        scope="REFUND_APPROVE"
        title="Authorize & Execute Refund"
        description="This action executes the refund immediately through Razorpay under dual-control enforcement."
        onClose={() => setApproveRefundId(null)}
        onVerified={async (token) => {
          if (!approveRefundId || !selectedEditionId) return;
          await paymentsService.approveRefund(selectedEditionId, approveRefundId, token);
          await queryClient.invalidateQueries({ queryKey: ['admin', 'payments', selectedEditionId] });
          notify({
            title: 'Refund approved & processed',
            description: 'Razorpay refund executed and ledger updated.',
            tone: 'success'
          });
        }}
      />

      {/* Reject Refund Reason Modal */}
      <ModalDialog
        open={Boolean(rejectDraft)}
        onClose={() => setRejectDraft(null)}
        title="Reject Refund Request"
        eyebrow="DUAL-CONTROL CHECKER"
      >
        {rejectDraft && (
          <form
            onSubmit={(e) => {
              e.preventDefault();
              if (rejectDraft.reason.trim().length < 5) {
                notify({ title: 'Enter a rejection reason (min 5 characters)', tone: 'error' });
                return;
              }
              setRejectStepUp({
                refundId: rejectDraft.refundId,
                reason: rejectDraft.reason.trim()
              });
              setRejectDraft(null);
            }}
            className="space-y-4"
          >
            <AlertBanner tone="warning" title="Audit-logged checker rejection">
              Rejected refunds remain permanently closed and cannot be altered afterward. A distinct{' '}
              <code>REFUND_APPROVE</code> officer must authorize via step-up MFA.
            </AlertBanner>
            <FormField label="Rejection reason" htmlFor="rej-reason" required>
              <TextAreaField
                id="rej-reason"
                required
                minLength={5}
                maxLength={300}
                placeholder="Duplicate claim already settled or ineligible per policy…"
                value={rejectDraft.reason}
                onChange={(e) =>
                  setRejectDraft({ ...rejectDraft, reason: e.target.value })
                }
              />
            </FormField>
            <FormActions>
              <SecondaryButton type="button" onClick={() => setRejectDraft(null)}>
                Cancel
              </SecondaryButton>
              <PrimaryButton type="submit">
                Continue to Step-Up MFA
              </PrimaryButton>
            </FormActions>
          </form>
        )}
      </ModalDialog>

      {/* Step-up Dialog for Refund Rejection */}
      <StepUpDialog
        open={Boolean(rejectStepUp)}
        scope="REFUND_APPROVE"
        title="Authorize Refund Rejection"
        description="Confirm your TOTP code to permanently reject this refund request."
        onClose={() => setRejectStepUp(null)}
        onVerified={async (token) => {
          if (!rejectStepUp || !selectedEditionId) return;
          await paymentsService.rejectRefund(
            selectedEditionId,
            rejectStepUp.refundId,
            rejectStepUp.reason,
            token
          );
          await queryClient.invalidateQueries({ queryKey: ['admin', 'payments', selectedEditionId] });
          setRejectStepUp(null);
          notify({
            title: 'Refund request rejected',
            description: 'Rejection decision and audit log entry recorded.',
            tone: 'success'
          });
        }}
      />
    </OrganizerAppShell>
  );
}

export function FinanceWorkspace() {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading finance ledger…</div>}>
      <FinanceWorkspaceInner />
    </Suspense>
  );
}
