'use client';

import React, { useEffect, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import {
  CheckCircle2,
  Eye,
  Info,
  Lock,
  PlayCircle,
  RotateCcw,
  ShieldCheck,
  XCircle,
} from 'lucide-react';
import { PermissionGate } from '../../permissions/PermissionGate';
import { identityService } from '../../services/identity.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type {
  AdminApplicationDetail,
  ApplicationAssetSummary,
  IdentityVerificationDto,
} from '../../services/api/types';
import { formatIstDateTime } from '../../lib/format';
import { useToast } from '../../providers/toast-provider';
import { ModalDialog } from '../dialogs/ConfirmDialog';
import { KycStatusBadge, toCanonicalKycStatus } from '../kyc/KycStatusBadge';
import { StatusBadge } from '../feedback/StatusBadge';
import {
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  TextAreaField,
  TextInput,
} from '../forms/FormFields';
import { SecureImageViewer } from '../media/SecureImageViewer';
import { GlassPanel, StudioDropdown } from '../studio/StudioPrimitives';

const ID_DOCUMENT_OPTIONS = [
  { value: 'AADHAAR', label: 'Aadhaar' },
  { value: 'PASSPORT', label: 'Passport' },
  { value: 'VOTER_ID', label: 'Voter ID' },
  { value: 'DRIVING_LICENSE', label: 'Driving License' },
];

export function IdentityDecisionPanel({
  editionId,
  app,
  identityAsset,
  defaultPurpose = 'Official KYC verification check',
  title = 'Identity document',
  onAccessStateChange,
}: {
  editionId: string;
  app: AdminApplicationDetail;
  identityAsset: ApplicationAssetSummary | undefined;
  defaultPurpose?: string;
  title?: string;
  onAccessStateChange?: (unlocked: boolean) => void;
}) {
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [accessPurpose, setAccessPurpose] = useState(defaultPurpose);
  const [openingDoc, setOpeningDoc] = useState(false);
  const [issuedTicket, setIssuedTicket] = useState<{
    applicationId: string;
    assetId: string;
    ticket: string;
  } | null>(null);

  const [idDocumentType, setIdDocumentType] = useState(
    app.privateDetails?.idDocumentType || 'AADHAAR',
  );
  const [maskedIdNumber, setMaskedIdNumber] = useState(app.privateDetails?.maskedIdNumber || '');
  const [notes, setNotes] = useState('');
  const [previewSide, setPreviewSide] = useState<'FRONT' | 'BACK'>('FRONT');
  const [submittingOutcome, setSubmittingOutcome] = useState<
    IdentityVerificationDto['outcome'] | null
  >(null);

  const [reasonModalOutcome, setReasonModalOutcome] = useState<
    'REUPLOAD_REQUESTED' | 'REJECTED' | null
  >(null);
  const [modalReasonNotes, setModalReasonNotes] = useState('');
  const [startingReview, setStartingReview] = useState(false);

  useEffect(() => {
    setIssuedTicket(null);
    onAccessStateChange?.(false);
    setNotes('');
    setPreviewSide('FRONT');
    setIdDocumentType(app.privateDetails?.idDocumentType || 'AADHAAR');
    setMaskedIdNumber(app.privateDetails?.maskedIdNumber || '');
  }, [
    app.id,
    identityAsset?.currentVersionId,
    app.privateDetails?.idDocumentType,
    app.privateDetails?.maskedIdNumber,
    onAccessStateChange,
  ]);

  const idAssetAvailable = identityAsset?.state === 'AVAILABLE_FOR_REVIEW';
  const canonicalKyc =
    app.kycStatus ??
    toCanonicalKycStatus(app.identityVerificationState, {
      hasAsset: Boolean(identityAsset),
      assetState: identityAsset?.state,
      hasMaskedNumber: Boolean(app.privateDetails?.maskedIdNumber),
    });
  const isCurrentVersionVerified =
    app.identityVerificationState === 'VERIFIED' &&
    (!identityAsset || identityAsset.reviewState === 'APPROVED');
  const isCurrentVersionRejected =
    app.identityVerificationState === 'REJECTED' && identityAsset?.reviewState === 'REJECTED';
  const canStartReview = app.identityVerificationState === 'PENDING_REVIEW' && idAssetAvailable;
  const activeTicket = issuedTicket && issuedTicket.applicationId === app.id ? issuedTicket : null;

  async function invalidateAfterDecision() {
    await Promise.all([
      queryClient.invalidateQueries({
        queryKey: ['admin', 'application-detail', editionId, app.id],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'applications', editionId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'review-queue', editionId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'dashboard', editionId],
      }),
    ]);
  }

  async function handleOpenDocument() {
    if (accessPurpose.trim().length < 5 || openingDoc) return;
    setOpeningDoc(true);
    try {
      const res = await identityService.issueIdentityDocumentAccessTicket(
        editionId,
        app.id,
        accessPurpose.trim(),
      );
      setIssuedTicket({
        applicationId: app.id,
        assetId: res.assetId,
        ticket: res.ticket,
      });
      onAccessStateChange?.(true);
    } catch (err) {
      notify({
        title: 'Unable to open Government ID',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setOpeningDoc(false);
    }
  }

  async function handleStartReview() {
    if (startingReview || !canStartReview) return;
    setStartingReview(true);
    try {
      await identityService.startIdentityReview(
        editionId,
        app.id,
        identityAsset?.currentVersionId ?? undefined,
      );
      await invalidateAfterDecision();
      notify({
        title: 'KYC review started',
        description: 'Status updated to Under Review on this exact document version.',
        tone: 'success',
      });
    } catch (err) {
      notify({
        title: 'Unable to start KYC review',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setStartingReview(false);
    }
  }

  async function submitDecision(outcome: IdentityVerificationDto['outcome'], reasonNotes?: string) {
    if (submittingOutcome) return;
    const effectiveNotes = (reasonNotes ?? notes).trim();
    if (outcome !== 'VERIFIED' && effectiveNotes.length < 3) {
      notify({
        title: 'Reason required',
        description: 'Provide a clear reason when requesting KYC correction or rejecting.',
        tone: 'error',
      });
      return;
    }

    setSubmittingOutcome(outcome);
    try {
      await identityService.verifyIdentity(editionId, app.id, {
        outcome,
        idDocumentType: idDocumentType.trim() || undefined,
        maskedIdNumber: maskedIdNumber.trim() || undefined,
        notes: effectiveNotes || undefined,
        expectedVersionId: identityAsset?.currentVersionId ?? undefined,
      });
      await invalidateAfterDecision();
      setReasonModalOutcome(null);
      setModalReasonNotes('');
      notify({
        title:
          outcome === 'VERIFIED'
            ? 'KYC Verified'
            : outcome === 'REUPLOAD_REQUESTED'
              ? 'KYC correction requested'
              : 'KYC Not Approved',
        tone: 'success',
      });
    } catch (err) {
      notify({
        title: 'KYC decision failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    } finally {
      setSubmittingOutcome(null);
    }
  }

  const versionTag =
    identityAsset?.currentVersionNumber != null
      ? `VERSION ${String(identityAsset.currentVersionNumber).padStart(2, '0')}`
      : 'NOT UPLOADED';

  return (
    <div className="space-y-3.5">
      {/* Document Vault & Inspection Card */}
      <GlassPanel
        title={title}
        subtitle={`${app.privateDetails?.idDocumentType || 'Identity Proof'}${identityAsset?.updatedAt ? ` · Updated ${formatIstDateTime(identityAsset.updatedAt)}` : ''}`}
        action={
          <div className="flex flex-wrap items-center gap-1.5">
            <span className="rounded-full bg-[#f3eef9] px-2.5 py-1 font-mono text-[10px] font-bold text-[#7553ad]">
              {versionTag}
            </span>
            <KycStatusBadge status={canonicalKyc} />
          </div>
        }
      >
        <div className="space-y-3 text-xs">
          {/* Metadata strip */}
          <div className="flex flex-wrap items-center justify-between gap-2 rounded-[13px] border border-[var(--lav-line)] bg-[#f8f5fc]/85 px-3 py-2">
            <div className="min-w-0 space-y-0.5">
              <div className="text-[11px] text-[#756982]">
                <span>Uploaded proof: </span>
                <strong className="font-bold text-[#241d30]">
                  {identityAsset ? identityAsset.state.replaceAll('_', ' ') : 'NOT UPLOADED'}
                </strong>
                {app.privateDetails?.maskedIdNumber && (
                  <span className="ml-2 font-mono font-bold text-[#6f49b7]">
                    {app.privateDetails.maskedIdNumber}
                  </span>
                )}
              </div>
            </div>
            <div className="flex flex-wrap items-center gap-1.5">
              <StatusBadge status={identityAsset?.state ?? 'NOT_UPLOADED'} />
              {identityAsset && identityAsset.state !== 'NOT_UPLOADED' && (
                <StatusBadge status={identityAsset.reviewState} />
              )}
            </div>
          </div>

          {identityAsset?.reviewFeedback && (
            <div className="rounded-[12px] border border-[#eddcb8] bg-[#fbf4e9] px-3 py-2 text-[11px] text-[#8c612b]">
              <strong className="font-bold">Latest KYC Note:</strong> {identityAsset.reviewFeedback}
            </div>
          )}

          {/* Encrypted ID Access Gate / Unlocked Preview */}
          {activeTicket ? (
            <div className="space-y-2.5">
              {identityAsset?.hasBackSide && (
                <div className="flex items-center gap-1.5">
                  <button
                    type="button"
                    onClick={() => setPreviewSide('FRONT')}
                    className={`rounded-[9px] border px-3 py-1.5 text-[11px] font-bold transition-colors ${
                      previewSide === 'FRONT'
                        ? 'border-[#e3d6f2] bg-[#f1eafa] text-[#6f49b7]'
                        : 'border-[#ece6f3] bg-white text-[#7e728b] hover:bg-[#faf7fd]'
                    }`}
                  >
                    Front Side
                  </button>
                  <button
                    type="button"
                    onClick={() => setPreviewSide('BACK')}
                    className={`rounded-[9px] border px-3 py-1.5 text-[11px] font-bold transition-colors ${
                      previewSide === 'BACK'
                        ? 'border-[#e3d6f2] bg-[#f1eafa] text-[#6f49b7]'
                        : 'border-[#ece6f3] bg-white text-[#7e728b] hover:bg-[#faf7fd]'
                    }`}
                  >
                    Back Side
                  </button>
                </div>
              )}

              <div className="rounded-[16px] border border-white/95 bg-gradient-to-br from-[#e8e1f1] via-[#f2eaf6] to-[#e5e9f8] p-2.5 sm:p-3.5">
                <SecureImageViewer
                  assetId={activeTicket.assetId}
                  alt={`KYC document (${previewSide}) for ${app.fullName || app.id}`}
                  variant="original"
                  side={previewSide}
                  purpose={accessPurpose.trim() || defaultPurpose}
                  preIssuedTicket={previewSide === 'FRONT' ? activeTicket.ticket : null}
                  className="aspect-[4/3] w-full rounded-[12px] border-white/90"
                />
              </div>

              <div className="flex flex-wrap items-center justify-between gap-2 rounded-[11px] border border-[#dceee4] bg-[#eef8f2] px-3 py-2 text-[11px] text-[#457c60]">
                <span>Single-use access ticket consumed and logged in AssetAccessLog.</span>
                <button
                  type="button"
                  onClick={() => {
                    setIssuedTicket(null);
                    onAccessStateChange?.(false);
                  }}
                  className="font-bold text-[#6f49b7] hover:underline"
                >
                  Hide KYC preview
                </button>
              </div>
            </div>
          ) : (
            <PermissionGate
              capability="IDENTITY_DOCUMENT_READ"
              fallback={
                <p className="m-0 text-[var(--muted)]">
                  Viewing KYC documents requires <code>IDENTITY_DOCUMENT_READ</code>.
                </p>
              }
            >
              <div className="flex min-h-[260px] flex-col items-center justify-center rounded-[18px] border border-dashed border-[#dcd0ec] bg-gradient-to-br from-[#fbf9fe] to-[#f4effb] px-5 py-7 text-center">
                <div className="mx-auto mb-3.5 flex h-14 w-14 items-center justify-center rounded-[18px] border border-white bg-gradient-to-br from-[#f0e8fc] to-white text-[#845ec2] shadow-[0_12px_28px_rgba(124,92,181,0.14)]">
                  <Lock className="h-6 w-6" aria-hidden="true" />
                </div>

                <h3 className="m-0 text-[16px] font-bold tracking-[-0.02em] text-[#241d30]">
                  {idAssetAvailable
                    ? 'Encrypted KYC document ready to inspect'
                    : identityAsset?.state === 'REJECTED'
                      ? `KYC upload rejected by automated validation${identityAsset.validationFailureCode ? ` (${identityAsset.validationFailureCode})` : ''}`
                      : identityAsset && identityAsset.state !== 'NOT_UPLOADED'
                        ? `KYC document validation in progress (${identityAsset.state})`
                        : 'No KYC document uploaded by contestant yet'}
                </h3>

                <p className="mx-auto mt-1.5 mb-0 max-w-sm text-[11px] leading-relaxed text-[#8d849a]">
                  {idAssetAvailable
                    ? 'Confirm the purpose of access before decrypting this proof. Access is recorded in the immutable audit trail.'
                    : identityAsset?.state === 'REJECTED'
                      ? identityAsset.validationFailureMessage ||
                        'This upload failed automated security or format validation. The contestant must upload a valid file.'
                      : 'Once validated by the background worker, the KYC document can be decrypted here.'}
                </p>

                {idAssetAvailable && (
                  <div className="mt-4 w-full max-w-sm space-y-2.5 text-left">
                    <FormField
                      label="Audit access purpose"
                      htmlFor={`id-purpose-${app.id}`}
                      required
                    >
                      <TextInput
                        id={`id-purpose-${app.id}`}
                        value={accessPurpose}
                        onChange={(e) => setAccessPurpose(e.target.value)}
                        placeholder="Verify name and DOB against Aadhaar/Passport"
                        className="h-9 rounded-[11px] border-[#e6dcf0] text-xs"
                      />
                    </FormField>
                    <button
                      type="button"
                      disabled={accessPurpose.trim().length < 5 || openingDoc}
                      onClick={() => void handleOpenDocument()}
                      className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-[11px] bg-[#211a2b] px-4 text-xs font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845] disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      <Eye className="h-4 w-4" aria-hidden="true" />
                      <span>{openingDoc ? 'Decrypting…' : 'View KYC Document'}</span>
                    </button>
                    <p className="m-0 text-center text-[10px] text-[#a097aa]">
                      Minimum 5 characters · Audit logged · Temporary signed access
                    </p>
                  </div>
                )}
              </div>
            </PermissionGate>
          )}
        </div>
      </GlassPanel>

      {/* Review Decision Card */}
      {isCurrentVersionVerified ? (
        <GlassPanel
          title="Review decision"
          action={
            <span className="rounded-full bg-[#e9f6f0] px-2.5 py-0.5 text-[10px] font-bold text-[#3f7f64]">
              Verified
            </span>
          }
        >
          <div className="flex flex-wrap items-start justify-between gap-3 rounded-[14px] border border-[#cfe7da] bg-[#eef8f2] p-3.5">
            <div className="flex items-start gap-2.5">
              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-[#3f7f64]" />
              <div className="space-y-1">
                <p className="m-0 text-xs font-bold text-[#2f6950]">
                  KYC Verified on Current Version
                  {identityAsset?.currentVersionNumber != null
                    ? ` (v${identityAsset.currentVersionNumber})`
                    : ''}
                </p>
                <p className="m-0 text-[11px] text-[#457c60]">
                  {app.privateDetails?.idDocumentType || 'KYC Document'}
                  {app.privateDetails?.maskedIdNumber
                    ? ` · ${app.privateDetails.maskedIdNumber}`
                    : ''}
                  {app.privateDetails?.idVerifiedAt
                    ? ` · Verified ${formatIstDateTime(app.privateDetails.idVerifiedAt)}`
                    : ''}
                </p>
                {app.privateDetails?.idVerificationNotes && (
                  <p className="m-0 text-[11px] text-[#2f6950]">
                    Note: {app.privateDetails.idVerificationNotes}
                  </p>
                )}
                <p className="m-0 pt-0.5 text-[10.5px] text-[#558970]">
                  Replacing this document creates a new version that resets to Pending Review for
                  organizer re-verification.
                </p>
              </div>
            </div>
            <PermissionGate capability="IDENTITY_VERIFY">
              <button
                type="button"
                disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                onClick={() => {
                  setModalReasonNotes(notes);
                  setReasonModalOutcome('REUPLOAD_REQUESTED');
                }}
                className="inline-flex h-8 shrink-0 items-center gap-1.5 rounded-[10px] border border-[#d6ebe0] bg-white px-3 text-[11px] font-bold text-[#5a4e6b] transition-colors hover:bg-[#faf7fd] disabled:opacity-45"
              >
                <RotateCcw className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                Request Correction
              </button>
            </PermissionGate>
          </div>
        </GlassPanel>
      ) : isCurrentVersionRejected ? (
        <GlassPanel
          title="Review decision"
          action={
            <span className="rounded-full bg-[#fbeef4] px-2.5 py-0.5 text-[10px] font-bold text-[#a95674]">
              Not Approved
            </span>
          }
        >
          <div className="rounded-[14px] border border-[#f2d6e0] bg-[#fbeef4] p-3.5 text-xs text-[#a35170]">
            <p className="m-0 font-bold">KYC Not Approved on Current Version</p>
            <p className="mt-1 mb-0 text-[11px]">
              Awaiting a replacement KYC upload from the contestant before another review can occur.
            </p>
          </div>
        </GlassPanel>
      ) : (
        <PermissionGate capability="IDENTITY_VERIFY">
          <GlassPanel
            className="overflow-visible"
            title="Review decision"
            subtitle="Compare the decrypted proof with the contestant profile before deciding."
            action={
              <div className="flex items-center gap-2">
                {canStartReview && (
                  <button
                    type="button"
                    disabled={startingReview || Boolean(submittingOutcome)}
                    onClick={() => void handleStartReview()}
                    className="inline-flex h-7 items-center gap-1.5 rounded-[9px] border border-[#e7dff1] bg-white px-2.5 text-[10.5px] font-bold text-[#6f49b7] transition-colors hover:border-[#d5c3ee] hover:bg-[#f4effb] disabled:opacity-50"
                  >
                    <PlayCircle className="h-3.5 w-3.5" aria-hidden="true" />
                    {startingReview ? 'Starting…' : 'Start Review'}
                  </button>
                )}
                <span
                  className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold ${
                    activeTicket ? 'bg-[#e9f6f0] text-[#3f7f64]' : 'bg-[#f3edff] text-[#7553ad]'
                  }`}
                >
                  {activeTicket ? 'Ready for decision' : 'Inspect before deciding'}
                </span>
              </div>
            }
          >
            <div className="space-y-3">
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <div className="space-y-1">
                  <label
                    htmlFor={`id-doc-type-${app.id}`}
                    className="block text-[11px] font-bold text-[#5c4e6b]"
                  >
                    Document type
                  </label>
                  <StudioDropdown
                    id={`id-doc-type-${app.id}`}
                    ariaLabel="Document type"
                    value={idDocumentType}
                    onChange={(val) => setIdDocumentType(val)}
                    options={ID_DOCUMENT_OPTIONS}
                  />
                </div>
                <FormField
                  label="Masked ID number (last 4 digits only)"
                  htmlFor={`id-masked-${app.id}`}
                >
                  <TextInput
                    id={`id-masked-${app.id}`}
                    placeholder="XXXX-XXXX-4321"
                    value={maskedIdNumber}
                    onChange={(e) => setMaskedIdNumber(e.target.value)}
                    className="h-8 rounded-[10px] border-[#eae3f0] py-1 text-xs"
                  />
                </FormField>
              </div>

              <FormField
                label="Verification note (optional for verify)"
                htmlFor={`id-notes-${app.id}`}
              >
                <TextAreaField
                  id={`id-notes-${app.id}`}
                  rows={2}
                  placeholder="DOB and legal full name match official document…"
                  value={notes}
                  onChange={(e) => setNotes(e.target.value)}
                  className="rounded-[11px] border-[#eae3f0] py-2 text-xs"
                />
              </FormField>

              <div className="grid grid-cols-1 gap-2 pt-0.5 sm:grid-cols-3">
                <button
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => void submitDecision('VERIFIED')}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-[11px] bg-[#211a2b] px-3 text-[11px] font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845] disabled:cursor-not-allowed disabled:opacity-45"
                >
                  <ShieldCheck className="h-4 w-4" aria-hidden="true" />
                  <span>{submittingOutcome === 'VERIFIED' ? 'Verifying…' : 'Verify KYC'}</span>
                </button>
                <button
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => {
                    setModalReasonNotes(notes);
                    setReasonModalOutcome('REUPLOAD_REQUESTED');
                  }}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-[11px] border border-[#e6dcf0] bg-white px-3 text-[11px] font-bold text-[#625474] transition-colors hover:bg-[#f7f3fc] disabled:cursor-not-allowed disabled:opacity-45"
                >
                  <RotateCcw className="h-3.5 w-3.5 text-[#8d63d7]" aria-hidden="true" />
                  <span>Request Correction</span>
                </button>
                <button
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => {
                    setModalReasonNotes(notes);
                    setReasonModalOutcome('REJECTED');
                  }}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-[11px] border border-[#f2dce3] bg-[#fff8fa] px-3 text-[11px] font-bold text-[#b15a74] transition-colors hover:bg-[#fceef2] disabled:cursor-not-allowed disabled:opacity-45"
                >
                  <XCircle className="h-3.5 w-3.5" aria-hidden="true" />
                  <span>Reject KYC</span>
                </button>
              </div>

              <p className="m-0 flex items-center gap-1.5 text-[10px] text-[#9b91a6]">
                <Info className="h-3.5 w-3.5 shrink-0 text-[#8d63d7]" aria-hidden="true" />
                <span>
                  Correction and rejection require applicant-facing feedback. Verification note is
                  optional.
                </span>
              </p>
            </div>
          </GlassPanel>
        </PermissionGate>
      )}

      {/* Reason Dialog for Re-upload Request / Rejection */}
      <ModalDialog
        open={Boolean(reasonModalOutcome)}
        onClose={() => setReasonModalOutcome(null)}
        title={
          reasonModalOutcome === 'REUPLOAD_REQUESTED'
            ? 'Request KYC Correction / Re-upload'
            : 'Mark KYC Not Approved'
        }
        eyebrow="KYC VERIFICATION"
        description={
          reasonModalOutcome === 'REUPLOAD_REQUESTED'
            ? 'Describe what is unclear or missing so the contestant can update their KYC.'
            : 'Document the KYC rejection reason recorded in the immutable audit log.'
        }
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!reasonModalOutcome) return;
            void submitDecision(reasonModalOutcome, modalReasonNotes);
          }}
          className="space-y-4"
        >
          <FormField label="Verification feedback / reason" htmlFor="id-modal-reason" required>
            <TextAreaField
              id="id-modal-reason"
              required
              minLength={3}
              maxLength={500}
              placeholder={
                reasonModalOutcome === 'REUPLOAD_REQUESTED'
                  ? 'Photo of Aadhaar is blurry or cropped; please upload a clear copy.'
                  : 'Submitted document does not match applicant identity details.'
              }
              value={modalReasonNotes}
              onChange={(e) => setModalReasonNotes(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setReasonModalOutcome(null)}>
              Cancel
            </SecondaryButton>
            {reasonModalOutcome === 'REJECTED' ? (
              <DangerButton
                type="submit"
                disabled={Boolean(submittingOutcome) || modalReasonNotes.trim().length < 3}
              >
                {submittingOutcome === 'REJECTED' ? 'Saving…' : 'Confirm Reject KYC'}
              </DangerButton>
            ) : (
              <PrimaryButton
                type="submit"
                disabled={Boolean(submittingOutcome) || modalReasonNotes.trim().length < 3}
              >
                {submittingOutcome === 'REUPLOAD_REQUESTED'
                  ? 'Submitting…'
                  : 'Send KYC Correction Request'}
              </PrimaryButton>
            )}
          </FormActions>
        </form>
      </ModalDialog>
    </div>
  );
}
