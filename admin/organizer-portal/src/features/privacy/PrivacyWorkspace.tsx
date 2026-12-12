'use client';

import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { FileLock2, ShieldAlert, ShieldCheck } from 'lucide-react';
import { useToast } from '../../providers/toast-provider';
import { privacyService } from '../../services/privacy.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { PrivacyRequestRecord } from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
} from '../../components/forms/FormFields';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';

export function PrivacyWorkspace() {
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [selectedReq, setSelectedReq] = useState<PrivacyRequestRecord | null>(null);
  const [actionType, setActionType] = useState<'APPROVE_AND_EXECUTE' | 'REJECT'>(
    'APPROVE_AND_EXECUTE',
  );
  const [resolutionNotes, setResolutionNotes] = useState('');

  const query = useQuery({
    queryKey: ['admin', 'privacy-requests'],
    queryFn: () => privacyService.listPrivacyRequests(),
  });

  const actionMutation = useMutation({
    mutationFn: () =>
      privacyService.handlePrivacyAction(selectedReq!.id, {
        action: actionType,
        resolutionNotes: resolutionNotes.trim(),
      }),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: ['admin', 'privacy-requests'] });
      const completedAction = actionType;
      setSelectedReq(null);
      setResolutionNotes('');
      notify({
        title:
          completedAction === 'APPROVE_AND_EXECUTE'
            ? 'Privacy request completed'
            : 'Privacy request rejected',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Privacy action failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const requests = query.data ?? [];

  return (
    <OrganizerAppShell section="Privacy Requests">
      <PageHeader
        eyebrow="DPDP COMPLIANCE · GOVERNANCE CONTROL"
        title="Privacy & Data Erasure Requests"
        description="Process contestant data access, correction, and deletion requests. Legal holds block automated erasure until resolved."
      />

      <div className="space-y-5">
        <AlertBanner tone="warning" title="Atomic DPDP Erasure & Legal Hold Enforcement">
          Approving a <code>DELETION</code> request scrubs PII in PostgreSQL and enqueues encrypted
          media + Firebase Auth erasure in the worker outbox. Requests tied to an application under
          active legal hold are automatically rejected by the backend.
        </AlertBanner>

        {query.isLoading ? (
          <LoadingSkeleton className="h-56" />
        ) : query.error ? (
          <ErrorState error={query.error} onRetry={() => void query.refetch()} />
        ) : requests.length === 0 ? (
          <EmptyState
            showPalace
            title="No DPDP privacy requests"
            description="Contestant requests for data access, correction, or deletion will appear here."
          />
        ) : (
          <PanelCard title={`Privacy request queue (${requests.length})`} noPadding>
            <div className="divide-y divide-[#F0ECF1] px-5 py-2">
              {requests.map((req) => {
                const finalized = req.state === 'COMPLETED' || req.state === 'REJECTED';
                return (
                  <div
                    key={req.id}
                    className="flex flex-col justify-between gap-3 py-4 sm:flex-row sm:items-center"
                  >
                    <div className="space-y-1 text-xs">
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#F1EBF7] px-2.5 py-0.5 text-[10px] font-bold text-[#6E4A97]">
                          <FileLock2 className="h-3 w-3" />
                          {req.requestType}
                        </span>
                        <StatusBadge status={req.state} />
                        <span
                          className="text-xs font-semibold text-[var(--ink)]"
                          title={`User ID: ${req.userId}`}
                        >
                          {req.user?.displayName ||
                            req.user?.email ||
                            `Applicant ${req.userId.slice(0, 8)}`}
                        </span>
                        {req.user?.displayName && req.user?.email && (
                          <span className="text-[11px] text-[var(--muted)]">
                            ({req.user.email})
                          </span>
                        )}
                      </div>
                      {req.reason && <p className="m-0 text-[#4C3E54]">Reason: {req.reason}</p>}
                      {req.resolutionNotes && (
                        <p className="m-0 text-[11px] text-[#438A6C]">
                          Resolution: {req.resolutionNotes}
                        </p>
                      )}
                      <p className="m-0 text-[11px] text-[var(--muted)]">
                        Submitted: {formatIstDateTime(req.createdAt)}
                      </p>
                    </div>

                    {!finalized && (
                      <div className="flex shrink-0 gap-2">
                        <SecondaryButton
                          type="button"
                          onClick={() => {
                            setSelectedReq(req);
                            setActionType('REJECT');
                            setResolutionNotes('');
                          }}
                          className="px-3 py-1.5 text-[11px]"
                        >
                          Reject
                        </SecondaryButton>
                        <PrimaryButton
                          type="button"
                          onClick={() => {
                            setSelectedReq(req);
                            setActionType('APPROVE_AND_EXECUTE');
                            setResolutionNotes('');
                          }}
                          className="px-3 py-1.5 text-[11px]"
                        >
                          <ShieldCheck className="h-3.5 w-3.5" />
                          Approve & Execute
                        </PrimaryButton>
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          </PanelCard>
        )}
      </div>

      <ModalDialog
        open={Boolean(selectedReq)}
        onClose={() => setSelectedReq(null)}
        title={
          actionType === 'APPROVE_AND_EXECUTE'
            ? `Approve & Execute ${selectedReq?.requestType || ''} Request`
            : 'Reject Privacy Request'
        }
        eyebrow="DPDP CONFIRMATION"
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            actionMutation.mutate();
          }}
          className="space-y-4"
        >
          {actionType === 'APPROVE_AND_EXECUTE' && selectedReq?.requestType === 'DELETION' && (
            <AlertBanner tone="danger" title="Irreversible PII erasure">
              This will permanently anonymize the contestant&apos;s user record, redact application
              PII, and purge encrypted files immediately upon confirmation.
            </AlertBanner>
          )}

          <FormField label="Resolution notes (audited)" htmlFor="priv-notes" required>
            <TextAreaField
              id="priv-notes"
              required
              minLength={3}
              placeholder="Verified identity and legal-hold clearance; proceeding per DPDP policy…"
              value={resolutionNotes}
              onChange={(e) => setResolutionNotes(e.target.value)}
            />
          </FormField>

          <FormActions>
            <SecondaryButton
              type="button"
              onClick={() => setSelectedReq(null)}
              disabled={actionMutation.isPending}
            >
              Cancel
            </SecondaryButton>
            {actionType === 'APPROVE_AND_EXECUTE' ? (
              <DangerButton
                type="submit"
                disabled={actionMutation.isPending || resolutionNotes.trim().length < 3}
              >
                <ShieldAlert className="h-4 w-4" />
                {actionMutation.isPending ? 'Executing…' : 'Confirm & Execute'}
              </DangerButton>
            ) : (
              <PrimaryButton
                type="submit"
                disabled={actionMutation.isPending || resolutionNotes.trim().length < 3}
              >
                {actionMutation.isPending ? 'Rejecting…' : 'Confirm Rejection'}
              </PrimaryButton>
            )}
          </FormActions>
        </form>
      </ModalDialog>
    </OrganizerAppShell>
  );
}
