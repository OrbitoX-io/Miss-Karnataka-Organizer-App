'use client';

import React, { Suspense, useEffect, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { useQuery } from '@tanstack/react-query';
import { useEdition } from '../../providers/edition-provider';
import { applicationsService } from '../../services/applications.service';
import { portfolioService } from '../../services/portfolio.service';
import { formatIstDate, formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import {
  AlertBanner,
  EmptyState,
  ErrorState,
  LoadingSkeleton,
} from '../../components/feedback/States';
import {
  KycProgressCard,
  KycStatusBadge,
  KycStatusTimeline,
} from '../../components/kyc/KycStatusBadge';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import { IdentityDecisionPanel } from '../../components/reviews/IdentityDecisionPanel';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader } from '../../components/shell/PageLayout';
import { getContestantCodeSummary, humanizeEnum } from '../contestants/contestant-labels';

function IdentityVerificationInner() {
  const searchParams = useSearchParams();
  const initialAppId = searchParams.get('applicationId');
  const { selectedEdition, selectedEditionId } = useEdition();

  const [selectedAppId, setSelectedAppId] = useState<string | null>(initialAppId);

  const queueQuery = useQuery({
    queryKey: ['admin', 'review-queue', selectedEditionId, 'identity'],
    queryFn: () => portfolioService.getReviewQueue(selectedEditionId!),
    enabled: Boolean(selectedEditionId),
  });

  const fallbackAppsQuery = useQuery({
    queryKey: ['admin', 'applications', selectedEditionId, 'identity-fallback'],
    queryFn: () => applicationsService.listApplications(selectedEditionId!, { limit: 25 }),
    enabled: Boolean(selectedEditionId),
  });

  const idQueue = (queueQuery.data ?? []).filter(
    (q) => q.assignmentType === 'IDENTITY_VERIFICATION' && q.application,
  );

  const queueMap = new Map<
    string,
    {
      id: string;
      fullName: string | null;
      contestantCode: string | null;
      applicationState?: string;
      identityVerificationState: string;
    }
  >();

  for (const q of idQueue) {
    queueMap.set(q.application!.id, {
      id: q.application!.id,
      fullName: q.application!.fullName,
      contestantCode: q.application!.contestantCode,
      identityVerificationState: q.application!.identityVerificationState,
    });
  }

  for (const a of fallbackAppsQuery.data?.items ?? []) {
    if (queueMap.has(a.id) || a.applicationState === 'WITHDRAWN') continue;
    if (a.applicationState === 'SUBMITTED' || a.identityVerificationState !== 'NOT_STARTED') {
      queueMap.set(a.id, {
        id: a.id,
        fullName: a.fullName ?? null,
        contestantCode: a.contestantCode ?? null,
        applicationState: a.applicationState,
        identityVerificationState: a.identityVerificationState,
      });
    }
  }

  const queueList = Array.from(queueMap.values());

  useEffect(() => {
    setSelectedAppId(initialAppId);
  }, [selectedEditionId, initialAppId]);

  useEffect(() => {
    if (initialAppId) {
      setSelectedAppId(initialAppId);
      return;
    }
    if (
      queueList.length > 0 &&
      (!selectedAppId || !queueList.some((item) => item.id === selectedAppId))
    ) {
      setSelectedAppId(queueList[0].id);
    }
  }, [initialAppId, selectedAppId, queueList]);

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, selectedAppId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, selectedAppId!),
    enabled: Boolean(selectedEditionId && selectedAppId),
  });

  const detail = detailQuery.data;
  const idAsset = detail?.assets.find((a) => a.slot === 'IDENTITY_DOCUMENT');

  return (
    <OrganizerAppShell section="KYC Verification">
      <PageHeader
        eyebrow="RESTRICTED PII VAULT · AUDIT LOGGED"
        title="KYC Verification"
        description={
          selectedEdition
            ? `Audited KYC (identity document verification) queue for ${selectedEdition.title}. Every document access and verification decision is recorded in the immutable audit log.`
            : 'Select an edition to review contestant KYC submissions.'
        }
      />

      {!selectedEditionId ? (
        <EmptyState
          showPalace
          title="Select an edition"
          description="Choose a Miss Karnataka edition from the top bar to view pending identity verifications."
        />
      ) : (
        <div className="grid grid-cols-1 gap-5 xl:grid-cols-[290px_minmax(0,1fr)]">
          {/* Queue */}
          <PanelCard title="Identity queue" subtitle={`${queueList.length} applicants`} noPadding>
            {queueQuery.isLoading && fallbackAppsQuery.isLoading ? (
              <div className="space-y-2 p-4">
                <LoadingSkeleton className="h-12" />
                <LoadingSkeleton className="h-12" />
              </div>
            ) : queueList.length === 0 ? (
              <div className="p-5 text-xs text-[var(--muted)]">
                No identity verification records in this edition.
              </div>
            ) : (
              <div className="max-h-[680px] divide-y divide-[#F0ECF1] overflow-y-auto">
                {queueList.map((item) => {
                  const active = item.id === selectedAppId;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => setSelectedAppId(item.id)}
                      className={`flex w-full items-center justify-between gap-2.5 px-4 py-3 text-left transition-colors ${
                        active ? 'bg-[#F1EBF7]' : 'bg-white hover:bg-[#FAF7FB]'
                      }`}
                    >
                      <div className="flex min-w-0 items-center gap-2.5">
                        <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-[10px] font-bold text-[#F2DFB8]">
                          {getInitials(item.fullName, 'MK')}
                        </span>
                        <div className="min-w-0">
                          <p className="m-0 truncate text-xs font-semibold text-[var(--ink)]">
                            {item.fullName || 'Unnamed'}
                          </p>
                          <p className="m-0 font-mono text-[10px] text-[var(--muted)]">
                            {getContestantCodeSummary(item).label}
                          </p>
                        </div>
                      </div>
                      <KycStatusBadge status={item.identityVerificationState} />
                    </button>
                  );
                })}
              </div>
            )}
          </PanelCard>

          {/* Identity Inspection & Verification */}
          <div className="space-y-5">
            {!selectedAppId ? (
              <EmptyState
                showPalace
                title="No applicant selected"
                description="Choose an applicant from the queue to inspect their encrypted identity document."
              />
            ) : detailQuery.isLoading ? (
              <LoadingSkeleton className="h-80" />
            ) : detailQuery.error ? (
              <ErrorState error={detailQuery.error} onRetry={() => void detailQuery.refetch()} />
            ) : !detail ? null : (
              <>
                <AlertBanner tone="warning" title="Audited KYC Document Access">
                  Every KYC document decryption ticket is recorded in <code>AssetAccessLog</code>{' '}
                  with your staff ID, purpose, and request ID. KYC documents are never cached in
                  browser storage and reviews reflect organizer inspection (not direct government
                  API lookup).
                </AlertBanner>

                <div className="grid grid-cols-1 gap-5 lg:grid-cols-[1.15fr_1fr]">
                  <IdentityDecisionPanel
                    editionId={selectedEditionId!}
                    app={detail}
                    identityAsset={idAsset}
                    defaultPurpose="Official KYC verification check"
                    title="Encrypted KYC document & decision"
                  />

                  {/* Right: Applicant comparison & decision history */}
                  <div className="space-y-5">
                    <PanelCard
                      title="Applicant comparison record"
                      action={
                        <Link
                          href={`/contestants/${detail.id}`}
                          className="text-xs font-semibold text-[#7955A5] no-underline hover:underline"
                        >
                          Full profile →
                        </Link>
                      }
                    >
                      <dl className="grid grid-cols-2 gap-3 text-xs">
                        <div>
                          <dt className="text-[var(--muted)]">Legal full name</dt>
                          <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                            {detail.fullName || '—'}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Date of birth</dt>
                          <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                            {formatIstDate(detail.dateOfBirth)}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Birth district</dt>
                          <dd className="m-0 mt-1 font-semibold">
                            {detail.birthDistrict?.name || '—'}
                          </dd>
                        </div>
                        <div>
                          <dt className="text-[var(--muted)]">Native district</dt>
                          <dd className="m-0 mt-1 font-semibold">
                            {detail.nativeDistrict?.name || '—'}
                          </dd>
                        </div>
                      </dl>
                    </PanelCard>

                    {detail.profileKyc && (
                      <PanelCard title="Profile KYC vs. Application Evidence">
                        <div className="space-y-2.5">
                          <KycProgressCard
                            title="Contestant Profile KYC (Latest)"
                            status={detail.profileKyc.kycStatus}
                            documentType={detail.profileKyc.documentType}
                            maskedIdNumber={detail.profileKyc.maskedIdNumber}
                            versionNumber={detail.profileKyc.currentVersionNumber}
                            timestampLabel={
                              detail.profileKyc.verifiedAt
                                ? `Verified ${formatIstDateTime(detail.profileKyc.verifiedAt)}`
                                : detail.profileKyc.updatedAt
                                  ? `Updated ${formatIstDateTime(detail.profileKyc.updatedAt)}`
                                  : undefined
                            }
                            feedback={detail.profileKyc.reviewNotes}
                          />
                          <KycProgressCard
                            title="This Application's KYC Evidence"
                            status={detail.kycStatus ?? detail.identityVerificationState}
                            documentType={detail.privateDetails?.idDocumentType}
                            maskedIdNumber={detail.privateDetails?.maskedIdNumber}
                            versionNumber={idAsset?.currentVersionNumber}
                            timestampLabel={
                              detail.privateDetails?.idVerifiedAt
                                ? `Verified ${formatIstDateTime(detail.privateDetails.idVerifiedAt)}`
                                : idAsset?.updatedAt
                                  ? `Updated ${formatIstDateTime(idAsset.updatedAt)}`
                                  : undefined
                            }
                            feedback={detail.privateDetails?.idVerificationNotes}
                          />
                        </div>
                      </PanelCard>
                    )}

                    {/* Verification History */}
                    <PanelCard title="KYC History">
                      <KycStatusTimeline
                        items={detail.reviews
                          .filter((r) => r.scope === 'IDENTITY')
                          .map((r) => ({
                            id: r.id,
                            title: humanizeEnum(r.outcome),
                            detail: r.notes,
                            status: r.outcome,
                            createdAt: r.createdAt,
                          }))}
                      />
                    </PanelCard>
                  </div>
                </div>
              </>
            )}
          </div>
        </div>
      )}
    </OrganizerAppShell>
  );
}

export function IdentityVerificationWorkspace() {
  return (
    <Suspense fallback={<div className="p-8 text-xs text-[var(--muted)]">Loading workspace…</div>}>
      <IdentityVerificationInner />
    </Suspense>
  );
}
