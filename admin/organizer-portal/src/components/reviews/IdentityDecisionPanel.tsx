'use client';

import React, { useEffect, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { CheckCircle2, Eye, Lock, PlayCircle, RotateCcw, ShieldCheck, XCircle } from 'lucide-react';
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
import { PanelCard } from '../cards/Cards';
import { ModalDialog } from '../dialogs/ConfirmDialog';
import { KycStatusBadge, toCanonicalKycStatus } from '../kyc/KycStatusBadge';
import { StatusBadge } from '../feedback/StatusBadge';
import {
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput,
} from '../forms/FormFields';
import { SecureImageViewer } from '../media/SecureImageViewer';

export function IdentityDecisionPanel({
  editionId,
  app,
  identityAsset,
  defaultPurpose = 'Official KYC verification review',
  title = 'KYC Document Inspection & Decision',
}: {
  editionId: string;
  app: AdminApplicationDetail;
  identityAsset: ApplicationAssetSummary | undefined;
  defaultPurpose?: string;
  title?: string;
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
    setNotes('');
    setPreviewSide('FRONT');
    setIdDocumentType(app.privateDetails?.idDocumentType || 'AADHAAR');
    setMaskedIdNumber(app.privateDetails?.maskedIdNumber || '');
  }, [
    app.id,
    identityAsset?.currentVersionId,
    app.privateDetails?.idDocumentType,
    app.privateDetails?.maskedIdNumber,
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

  return (
    <PanelCard
      title={title}
      subtitle="KYC (identity document verification) via AES-256-GCM encrypted storage. Every view and decision is audit logged."
      action={<KycStatusBadge status={canonicalKyc} />}
    >
      <div className="space-y-4 text-xs">
        <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-3.5 py-2.5">
          <div className="space-y-0.5">
            <div>
              <span className="text-[var(--muted)]">Uploaded KYC document: </span>
              <strong className="text-[var(--ink)]">
                {identityAsset ? identityAsset.state.replaceAll('_', ' ') : 'NOT UPLOADED'}
              </strong>
              {identityAsset?.currentVersionNumber != null && (
                <span className="ml-2 rounded bg-[#F1EBF7] px-1.5 py-0.5 font-mono text-[10px] font-semibold text-[#5E3E82]">
                  v{identityAsset.currentVersionNumber}
                </span>
              )}
            </div>
            {(app.privateDetails?.idDocumentType || app.privateDetails?.maskedIdNumber) && (
              <div className="text-[11px] text-[var(--muted)]">
                <span>{app.privateDetails?.idDocumentType || 'KYC Document'}</span>
                {app.privateDetails?.maskedIdNumber && (
                  <span className="ml-2 font-mono text-[var(--ink)]">
                    {app.privateDetails.maskedIdNumber}
                  </span>
                )}
                {identityAsset?.updatedAt && (
                  <span className="ml-2">
                    · Updated {formatIstDateTime(identityAsset.updatedAt)}
                  </span>
                )}
              </div>
            )}
          </div>
          <div className="flex items-center gap-2">
            <StatusBadge status={identityAsset?.state ?? 'NOT_UPLOADED'} />
            {identityAsset && identityAsset.state !== 'NOT_UPLOADED' && (
              <StatusBadge status={identityAsset.reviewState} />
            )}
          </div>
        </div>

        {identityAsset?.reviewFeedback && (
          <div className="rounded-xl border border-[#ECDABA] bg-[#F8EFDF] px-3.5 py-2.5 text-[11px] text-[#7A5923]">
            <strong>Latest KYC Note:</strong> {identityAsset.reviewFeedback}
          </div>
        )}

        {/* Encrypted ID Inspection */}
        {activeTicket ? (
          <div className="space-y-2.5">
            {identityAsset?.hasBackSide && (
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setPreviewSide('FRONT')}
                  className={`rounded-lg px-3 py-1.5 text-[11px] font-semibold transition-colors ${
                    previewSide === 'FRONT'
                      ? 'bg-[#28192F] text-white'
                      : 'border border-[var(--line)] bg-white text-[var(--ink)]'
                  }`}
                >
                  Front Side
                </button>
                <button
                  type="button"
                  onClick={() => setPreviewSide('BACK')}
                  className={`rounded-lg px-3 py-1.5 text-[11px] font-semibold transition-colors ${
                    previewSide === 'BACK'
                      ? 'bg-[#28192F] text-white'
                      : 'border border-[var(--line)] bg-white text-[var(--ink)]'
                  }`}
                >
                  Back Side
                </button>
              </div>
            )}
            <SecureImageViewer
              assetId={activeTicket.assetId}
              alt={`KYC document (${previewSide}) for ${app.fullName || app.id}`}
              variant="original"
              side={previewSide}
              purpose={accessPurpose.trim() || defaultPurpose}
              preIssuedTicket={previewSide === 'FRONT' ? activeTicket.ticket : null}
              className="aspect-[4/3] w-full"
            />
            <div className="flex items-center justify-between text-[11px] text-[var(--muted)]">
              <span>Single-use access ticket consumed and logged in AssetAccessLog.</span>
              <button
                type="button"
                onClick={() => setIssuedTicket(null)}
                className="font-semibold text-[#7955A5] hover:underline"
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
            <div className="space-y-3 rounded-xl border border-dashed border-[#DFD2E6] bg-[#FCFAFC] p-4">
              <div className="flex items-center gap-2.5">
                <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-[#F2DFB8]">
                  <Lock className="h-4 w-4" />
                </div>
                <div>
                  <p className="m-0 font-semibold text-[var(--ink)]">
                    {idAssetAvailable
                      ? 'Encrypted KYC document ready to inspect'
                      : identityAsset?.state === 'REJECTED'
                        ? `KYC upload rejected by automated validation${identityAsset.validationFailureCode ? ` (${identityAsset.validationFailureCode})` : ''}`
                        : identityAsset && identityAsset.state !== 'NOT_UPLOADED'
                          ? `KYC document validation in progress (${identityAsset.state})`
                          : 'No KYC document uploaded by contestant yet'}
                  </p>
                  <p className="m-0 text-[11px] text-[var(--muted)]">
                    {idAssetAvailable
                      ? 'Enter an audit purpose below to decrypt and inspect the KYC proof.'
                      : identityAsset?.state === 'REJECTED'
                        ? identityAsset.validationFailureMessage ||
                          'This upload failed automated security or format validation. The contestant must upload a valid file.'
                        : 'Once validated by the background worker, the KYC document can be decrypted here.'}
                  </p>
                </div>
              </div>

              {idAssetAvailable && (
                <div className="space-y-2.5">
                  <FormField label="Audit access purpose" htmlFor={`id-purpose-${app.id}`} required>
                    <TextInput
                      id={`id-purpose-${app.id}`}
                      value={accessPurpose}
                      onChange={(e) => setAccessPurpose(e.target.value)}
                      placeholder="Verify name and DOB against Aadhaar/Passport"
                    />
                  </FormField>
                  <PrimaryButton
                    type="button"
                    disabled={accessPurpose.trim().length < 5 || openingDoc}
                    onClick={() => void handleOpenDocument()}
                  >
                    <Eye className="h-4 w-4" />
                    {openingDoc ? 'Decrypting…' : 'View KYC Document'}
                  </PrimaryButton>
                </div>
              )}
            </div>
          </PermissionGate>
        )}

        {/* State-Driven Verification Section */}
        {isCurrentVersionVerified ? (
          <div className="space-y-3 rounded-xl border border-[#BFE0CD] bg-[#E9F3ED] p-4">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-start gap-2.5">
                <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-[#2E6B4E]" />
                <div className="space-y-1">
                  <p className="m-0 text-xs font-semibold text-[#2E6B4E]">
                    KYC Verified on Current Version
                    {identityAsset?.currentVersionNumber != null
                      ? ` (v${identityAsset.currentVersionNumber})`
                      : ''}
                  </p>
                  <p className="m-0 text-[11px] text-[#356F52]">
                    {app.privateDetails?.idDocumentType || 'KYC Document'}
                    {app.privateDetails?.maskedIdNumber
                      ? ` · ${app.privateDetails.maskedIdNumber}`
                      : ''}
                    {app.privateDetails?.idVerifiedAt
                      ? ` · Verified ${formatIstDateTime(app.privateDetails.idVerifiedAt)}`
                      : ''}
                  </p>
                  {app.privateDetails?.idVerificationNotes && (
                    <p className="m-0 text-[11px] text-[#2E6B4E]">
                      Note: {app.privateDetails.idVerificationNotes}
                    </p>
                  )}
                  <p className="m-0 pt-0.5 text-[11px] text-[#4E7E66]">
                    Replacing this document creates a new version that resets to Pending Review for
                    organizer re-verification.
                  </p>
                </div>
              </div>
              <PermissionGate capability="IDENTITY_VERIFY">
                <SecondaryButton
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => {
                    setModalReasonNotes(notes);
                    setReasonModalOutcome('REUPLOAD_REQUESTED');
                  }}
                  className="shrink-0 px-3 py-1.5 text-[11px]"
                >
                  <RotateCcw className="h-3 w-3" />
                  Request Correction
                </SecondaryButton>
              </PermissionGate>
            </div>
          </div>
        ) : isCurrentVersionRejected ? (
          <div className="rounded-xl border border-[#EBC7C5] bg-[#F8ECEB] p-4 text-xs text-[#A24B47]">
            <p className="m-0 font-semibold">KYC Not Approved on Current Version</p>
            <p className="mt-1 mb-0 text-[11px]">
              Awaiting a replacement KYC upload from the contestant before another review can occur.
            </p>
          </div>
        ) : (
          <PermissionGate capability="IDENTITY_VERIFY">
            <div className="space-y-3 rounded-xl border border-[var(--line)] bg-white p-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <p className="m-0 text-xs font-semibold text-[var(--ink)]">Record KYC Decision</p>
                {canStartReview && (
                  <SecondaryButton
                    type="button"
                    disabled={startingReview || Boolean(submittingOutcome)}
                    onClick={() => void handleStartReview()}
                    className="px-3 py-1.5 text-[11px]"
                  >
                    <PlayCircle className="h-3.5 w-3.5 text-[#2563EB]" />
                    {startingReview ? 'Starting…' : 'Start Review'}
                  </SecondaryButton>
                )}
              </div>
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                <FormField label="Document type" htmlFor={`id-doc-type-${app.id}`}>
                  <SelectField
                    id={`id-doc-type-${app.id}`}
                    value={idDocumentType}
                    onChange={(e) => setIdDocumentType(e.target.value)}
                  >
                    <option value="AADHAAR">Aadhaar</option>
                    <option value="PASSPORT">Passport</option>
                    <option value="VOTER_ID">Voter ID</option>
                    <option value="DRIVING_LICENSE">Driving License</option>
                  </SelectField>
                </FormField>
                <FormField
                  label="Masked ID number (last 4 digits only)"
                  htmlFor={`id-masked-${app.id}`}
                >
                  <TextInput
                    id={`id-masked-${app.id}`}
                    placeholder="XXXX-XXXX-4321"
                    value={maskedIdNumber}
                    onChange={(e) => setMaskedIdNumber(e.target.value)}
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
                />
              </FormField>

              <div className="flex flex-wrap items-center gap-2 pt-1">
                <PrimaryButton
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => void submitDecision('VERIFIED')}
                >
                  <ShieldCheck className="h-4 w-4" />
                  {submittingOutcome === 'VERIFIED' ? 'Verifying…' : 'Verify KYC'}
                </PrimaryButton>
                <SecondaryButton
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => {
                    setModalReasonNotes(notes);
                    setReasonModalOutcome('REUPLOAD_REQUESTED');
                  }}
                >
                  <RotateCcw className="h-3.5 w-3.5" />
                  Request Correction
                </SecondaryButton>
                <DangerButton
                  type="button"
                  disabled={Boolean(submittingOutcome) || !idAssetAvailable}
                  onClick={() => {
                    setModalReasonNotes(notes);
                    setReasonModalOutcome('REJECTED');
                  }}
                >
                  <XCircle className="h-3.5 w-3.5" />
                  Reject KYC
                </DangerButton>
              </div>
            </div>
          </PermissionGate>
        )}
      </div>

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
    </PanelCard>
  );
}
