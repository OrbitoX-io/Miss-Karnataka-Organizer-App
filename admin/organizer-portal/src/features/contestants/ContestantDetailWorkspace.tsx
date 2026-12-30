'use client';

import React, { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  ArrowLeft,
  Award,
  Check,
  CheckCircle2,
  Clock,
  Edit3,
  Images,
  Mail,
  MapPin,
  Phone,
  Send,
  ShieldCheck,
  Upload,
  UserPlus,
  XCircle,
} from 'lucide-react';
import { useAuth } from '../../providers/auth-provider';
import { useEdition } from '../../providers/edition-provider';
import { useToast } from '../../providers/toast-provider';
import { PermissionGate } from '../../permissions/PermissionGate';
import { applicationsService } from '../../services/applications.service';
import { editionsService } from '../../services/editions.service';
import { helpCentreService } from '../../services/help-centre.service';
import { portfolioService } from '../../services/portfolio.service';
import { selectionService } from '../../services/selection.service';
import { staffService } from '../../services/staff.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type {
  AdminApplicationDetail,
  ApplicationAssetSummary,
  ApplicationDecisionDto,
  AssetSlot,
  SetStageResultDto,
  UpdateAdminApplicationDto,
} from '../../services/api/types';
import { formatBytes, formatIstDate, formatIstDateTime, getInitials } from '../../lib/format';
import { PanelCard } from '../../components/cards/Cards';
import { ConfirmDialog, ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  KycProgressCard,
  KycStatusBadge,
  KycStatusTimeline,
  toCanonicalKycStatus,
} from '../../components/kyc/KycStatusBadge';
import { AlertBanner, ErrorState, LoadingSkeleton } from '../../components/feedback/States';
import { StatusBadge } from '../../components/feedback/StatusBadge';
import {
  DateField,
  DangerButton,
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { SecureImageViewer } from '../../components/media/SecureImageViewer';
import { IdentityDecisionPanel } from '../../components/reviews/IdentityDecisionPanel';
import { PortfolioSlotCard } from '../../components/reviews/PortfolioSlotCard';
import { OrganizerAppShell } from '../../components/shell/OrganizerAppShell';
import { PageHeader, ResponsiveGrid } from '../../components/shell/PageLayout';
import {
  buildUnifiedHistory,
  getContestantCodeSummary,
  humanizeEnum,
  PORTFOLIO_SLOT_LABELS,
  PORTFOLIO_SLOTS_ORDER,
} from './contestant-labels';
import {
  HelpCentreKycUploadModal,
  HelpCentrePortfolioUploadModal,
  HelpCentreSubmitModal,
} from './ContestantHelpCentreModals';
import { ContestantTelemetryCard } from './ContestantTelemetryCard';

type ProfileTab = 'overview' | 'connections' | 'portfolio' | 'assignments' | 'history';

type StepStatus = 'done' | 'current' | 'attention' | 'upcoming';

interface JourneyStep {
  stepNumber: number;
  title: string;
  detail: string;
  status: StepStatus;
}

/** Derives sequential contestant journey steps from authoritative backend state. */
function getApplicationJourney(
  app: AdminApplicationDetail,
  portfolioAssets: ApplicationAssetSummary[],
  identityAsset: ApplicationAssetSummary | undefined,
): { steps: JourneyStep[]; currentStep: JourneyStep; completedCount: number } {
  const eligibilityDone = app.eligibilityState === 'PASSED';
  const eligibilityAttention =
    app.eligibilityState === 'FAILED' || app.eligibilityState === 'MANUAL_REVIEW';

  const profileDone = Boolean(
    app.fullName &&
    app.dateOfBirth &&
    app.heightCm &&
    (app.currentDistrict || app.nativeDistrict || app.birthDistrict),
  );

  const uploadedPortfolioCount = portfolioAssets.filter((a) => a.state !== 'NOT_UPLOADED').length;
  const approvedPortfolioCount = portfolioAssets.filter((a) => a.reviewState === 'APPROVED').length;
  const portfolioAttention = portfolioAssets.some(
    (a) => a.reviewState === 'REUPLOAD_REQUESTED' || a.reviewState === 'REJECTED',
  );
  const portfolioDone = uploadedPortfolioCount >= 4 && !portfolioAttention;

  const idUploaded = Boolean(identityAsset && identityAsset.state !== 'NOT_UPLOADED');
  const idVerified = app.identityVerificationState === 'VERIFIED';
  const idAttention =
    app.identityVerificationState === 'REUPLOAD_REQUESTED' ||
    app.identityVerificationState === 'REJECTED' ||
    identityAsset?.reviewState === 'REUPLOAD_REQUESTED' ||
    identityAsset?.reviewState === 'REJECTED';
  const idDone = (idUploaded || idVerified) && !idAttention;

  const submittedDone = app.applicationState === 'SUBMITTED';
  const withdrawn =
    app.applicationState === 'WITHDRAWN' || app.applicationState === 'WITHDRAWAL_REQUESTED';

  const selectionDone =
    app.reviewState === 'VERIFIED' ||
    Boolean(app.finalOutcome && app.finalOutcome !== 'NONE') ||
    app.currentSelectionResult === 'INVITED' ||
    app.currentSelectionResult === 'ADVANCED';

  const rawSteps: Array<Omit<JourneyStep, 'status'> & { done: boolean; attention?: boolean }> = [
    {
      stepNumber: 1,
      title: 'Eligibility',
      detail: eligibilityDone ? 'Passed' : humanizeEnum(app.eligibilityState),
      done: eligibilityDone,
      attention: eligibilityAttention,
    },
    {
      stepNumber: 2,
      title: 'Profile & Districts',
      detail: profileDone ? 'Personal details saved' : 'Incomplete details',
      done: profileDone,
    },
    {
      stepNumber: 3,
      title: 'Portfolio Photos',
      detail:
        approvedPortfolioCount === 4 ? '4/4 approved' : `${uploadedPortfolioCount}/4 uploaded`,
      done: portfolioDone,
      attention: portfolioAttention,
    },
    {
      stepNumber: 4,
      title: 'KYC',
      detail: idVerified
        ? 'KYC Verified'
        : app.identityVerificationState === 'UNDER_REVIEW'
          ? 'Under Review'
          : idAttention
            ? 'Action Required'
            : idUploaded
              ? 'Submitted · Pending Review'
              : 'Not Started',
      done: idDone,
      attention: idAttention,
    },
    {
      stepNumber: 5,
      title: 'Submission',
      detail: withdrawn
        ? humanizeEnum(app.applicationState)
        : submittedDone
          ? app.contestantCode
            ? `Submitted · ${app.contestantCode}`
            : 'Submitted'
          : humanizeEnum(app.applicationState),
      done: submittedDone,
      attention: withdrawn,
    },
    {
      stepNumber: 6,
      title: 'Review & Selection',
      detail:
        app.finalOutcome && app.finalOutcome !== 'NONE'
          ? humanizeEnum(app.finalOutcome)
          : app.currentSelectionResult
            ? humanizeEnum(app.currentSelectionResult)
            : humanizeEnum(app.reviewState),
      done: selectionDone,
      attention: app.reviewState === 'NOT_APPROVED' || app.reviewState === 'ACTION_REQUIRED',
    },
  ];

  const firstPendingIndex = rawSteps.findIndex((s) => !s.done);
  const activeIndex = firstPendingIndex === -1 ? rawSteps.length - 1 : firstPendingIndex;

  const steps: JourneyStep[] = rawSteps.map((s, idx) => ({
    stepNumber: s.stepNumber,
    title: s.title,
    detail: s.detail,
    status: s.attention
      ? 'attention'
      : s.done
        ? 'done'
        : idx === activeIndex
          ? 'current'
          : 'upcoming',
  }));

  return {
    steps,
    currentStep: steps[activeIndex] ?? steps[0]!,
    completedCount: rawSteps.filter((s) => s.done).length,
  };
}

export function ContestantDetailWorkspace({ applicationId }: { applicationId: string }) {
  const router = useRouter();
  const { hasCapability } = useAuth();
  const { selectedEditionId } = useEdition();
  const { notify } = useToast();
  const queryClient = useQueryClient();

  const [tab, setTab] = useState<ProfileTab>('overview');
  const [assignModalOpen, setAssignModalOpen] = useState(false);
  const [decisionModalOpen, setDecisionModalOpen] = useState(false);
  const [verifyConfirmOpen, setVerifyConfirmOpen] = useState(false);
  const [editModalOpen, setEditModalOpen] = useState(false);
  const [selectionModalOpen, setSelectionModalOpen] = useState(false);
  const [uploadSlotModal, setUploadSlotModal] = useState<
    Exclude<AssetSlot, 'IDENTITY_DOCUMENT'> | null
  >(null);
  const [kycUploadOpen, setKycUploadOpen] = useState(false);
  const [submitAssistOpen, setSubmitAssistOpen] = useState(false);
  const [messageModalOpen, setMessageModalOpen] = useState(false);
  const [msgSendPush, setMsgSendPush] = useState(true);
  const [msgSendEmail, setMsgSendEmail] = useState(true);
  const [msgTitle, setMsgTitle] = useState('');
  const [msgBody, setMsgBody] = useState('');

  // Portfolio slot modal state
  const [slotFeedbackModal, setSlotFeedbackModal] = useState<{
    asset: ApplicationAssetSummary;
    outcome: 'REUPLOAD_REQUESTED' | 'REJECTED';
  } | null>(null);
  const [slotFeedbackText, setSlotFeedbackText] = useState('');
  const [slotReasonCode, setSlotReasonCode] = useState('');
  const [versionsModalAsset, setVersionsModalAsset] = useState<ApplicationAssetSummary | null>(
    null,
  );

  // Assign reviewer state
  const [assigneeUserId, setAssigneeUserId] = useState('');
  const [showManualAssigneeId, setShowManualAssigneeId] = useState(false);
  const [assignmentType, setAssignmentType] = useState<
    'PORTFOLIO_REVIEW' | 'IDENTITY_VERIFICATION'
  >('PORTFOLIO_REVIEW');

  // Application decision state
  const [decisionOutcome, setDecisionOutcome] =
    useState<ApplicationDecisionDto['outcome']>('IN_REVIEW');
  const [decisionReason, setDecisionReason] = useState('');
  const [decisionNotes, setDecisionNotes] = useState('');

  // Selection stage update state
  const [selStageId, setSelStageId] = useState('');
  const [selResult, setSelResult] = useState<SetStageResultDto['result']>('ADVANCED');
  const [selFinalOutcome, setSelFinalOutcome] =
    useState<NonNullable<SetStageResultDto['finalOutcome']>>('NONE');
  const [selReasonCode, setSelReasonCode] = useState('');
  const [selNotes, setSelNotes] = useState('');

  // Admin edit contestant particulars & eligibility state
  const [editFullName, setEditFullName] = useState('');
  const [editPreferredName, setEditPreferredName] = useState('');
  const [editDob, setEditDob] = useState('');
  const [editHeightCm, setEditHeightCm] = useState('');
  const [editInstagram, setEditInstagram] = useState('');
  const [editBirthDistrictId, setEditBirthDistrictId] = useState('');
  const [editNativeDistrictId, setEditNativeDistrictId] = useState('');
  const [editCurrentDistrictId, setEditCurrentDistrictId] = useState('');
  const [editOutsideNote, setEditOutsideNote] = useState('');
  const [editEligibilityState, setEditEligibilityState] = useState<'' | 'PASSED' | 'FAILED'>('');
  const [editEmergencyName, setEditEmergencyName] = useState('');
  const [editEmergencyPhone, setEditEmergencyPhone] = useState('');
  const [editConfirmDeclarations, setEditConfirmDeclarations] = useState(false);
  const [editReason, setEditReason] = useState('');

  const detailQuery = useQuery({
    queryKey: ['admin', 'application-detail', selectedEditionId, applicationId],
    queryFn: () => applicationsService.getApplicationDetail(selectedEditionId!, applicationId),
    enabled: Boolean(selectedEditionId && applicationId),
  });

  const districtsQuery = useQuery({
    queryKey: ['public', 'districts'],
    queryFn: () => editionsService.listDistricts(),
    enabled: editModalOpen,
    staleTime: 60 * 60 * 1000,
  });

  const stagesQuery = useQuery({
    queryKey: ['admin', 'stages', selectedEditionId],
    queryFn: () => selectionService.listStages(selectedEditionId!),
    enabled: Boolean(selectedEditionId) && hasCapability('SELECTION_READ'),
  });

  const staffQuery = useQuery({
    queryKey: ['admin', 'staff', selectedEditionId],
    queryFn: () => staffService.listStaff(selectedEditionId!),
    enabled:
      Boolean(selectedEditionId) &&
      hasCapability('STAFF_READ') &&
      (assignModalOpen || tab === 'assignments'),
    retry: false,
  });

  const versionsQuery = useQuery({
    queryKey: ['admin', 'asset-versions', versionsModalAsset?.id],
    queryFn: () => portfolioService.listAssetVersions(versionsModalAsset!.id),
    enabled: Boolean(versionsModalAsset?.id),
  });

  async function invalidateProfileQueries() {
    await Promise.all([
      queryClient.invalidateQueries({
        queryKey: ['admin', 'application-detail', selectedEditionId, applicationId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'applications', selectedEditionId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'review-queue', selectedEditionId],
      }),
      queryClient.invalidateQueries({
        queryKey: ['admin', 'dashboard', selectedEditionId],
      }),
    ]);
  }

  function openEditModal(current: AdminApplicationDetail) {
    setEditFullName(current.fullName ?? '');
    setEditPreferredName(current.preferredDisplayName ?? '');
    setEditDob(current.dateOfBirth ? current.dateOfBirth.slice(0, 10) : '');
    setEditHeightCm(current.heightCm ? String(current.heightCm) : '');
    setEditInstagram(current.instagramHandle ?? '');
    setEditBirthDistrictId(current.birthDistrict?.id ?? '');
    setEditNativeDistrictId(current.nativeDistrict?.id ?? '');
    setEditCurrentDistrictId(current.currentDistrict?.id ?? '');
    setEditOutsideNote(current.outsideKarnatakaNote ?? '');
    setEditEligibilityState('');
    setEditEmergencyName(current.privateDetails?.emergencyContactName ?? '');
    setEditEmergencyPhone(current.privateDetails?.emergencyContactPhone ?? '');
    setEditConfirmDeclarations(false);
    setEditReason('');
    setEditModalOpen(true);
  }

  function openDecisionModal(preset: ApplicationDecisionDto['outcome']) {
    setDecisionOutcome(preset);
    setDecisionReason('');
    setDecisionNotes('');
    setDecisionModalOpen(true);
  }

  const editMutation = useMutation({
    mutationFn: () => {
      const current = detailQuery.data!;
      const dto: UpdateAdminApplicationDto = {
        expectedUpdatedAt: current.updatedAt,
      };
      const trimmedName = editFullName.trim();
      if (trimmedName && trimmedName !== (current.fullName ?? '')) {
        dto.fullName = trimmedName;
      }
      const nextPreferred = editPreferredName.trim() || null;
      if (nextPreferred !== (current.preferredDisplayName ?? null)) {
        dto.preferredDisplayName = nextPreferred;
      }
      const curDob = current.dateOfBirth ? current.dateOfBirth.slice(0, 10) : '';
      if (editDob && editDob !== curDob) {
        dto.dateOfBirth = editDob;
      }
      const nextHeight = editHeightCm.trim() ? Number(editHeightCm.trim()) : null;
      if (nextHeight !== (current.heightCm ?? null)) {
        dto.heightCm = nextHeight;
      }
      const nextInsta = editInstagram.trim().replace(/^@+/, '') || null;
      if (nextInsta !== (current.instagramHandle ?? null)) {
        dto.instagramHandle = nextInsta;
      }
      const nextBirth = editBirthDistrictId || null;
      if (nextBirth !== (current.birthDistrict?.id ?? null)) {
        dto.birthDistrictId = nextBirth;
      }
      const nextNative = editNativeDistrictId || null;
      if (nextNative !== (current.nativeDistrict?.id ?? null)) {
        dto.nativeDistrictId = nextNative;
      }
      const nextCurrent = editCurrentDistrictId || null;
      if (nextCurrent !== (current.currentDistrict?.id ?? null)) {
        dto.currentDistrictId = nextCurrent;
      }
      const nextNote = editOutsideNote.trim() || null;
      if (nextNote !== (current.outsideKarnatakaNote ?? null)) {
        dto.outsideKarnatakaNote = nextNote;
      }
      if (editEligibilityState) {
        dto.eligibilityState = editEligibilityState;
      }
      if (editReason.trim()) {
        dto.reason = editReason.trim();
      }
      const nextEmergencyName = editEmergencyName.trim() || null;
      const nextEmergencyPhone = editEmergencyPhone.trim() || null;
      const emergencyChanged =
        nextEmergencyName !== (current.privateDetails?.emergencyContactName ?? null) ||
        nextEmergencyPhone !== (current.privateDetails?.emergencyContactPhone ?? null);

      if (emergencyChanged || editConfirmDeclarations) {
        return helpCentreService.updateProfileAndDeclarations(selectedEditionId!, applicationId, {
          ...dto,
          ...(emergencyChanged
            ? {
                emergencyContactName: nextEmergencyName,
                emergencyContactPhone: nextEmergencyPhone,
              }
            : {}),
          ...(editConfirmDeclarations &&
          Array.isArray(current.eligibilityVersion?.requiredDeclarations)
            ? {
                acceptedDeclarations: current.eligibilityVersion!.requiredDeclarations,
              }
            : {}),
          reason: editReason.trim(),
        });
      }
      return applicationsService.updateApplicationDetails(selectedEditionId!, applicationId, dto);
    },
    onSuccess: async () => {
      await invalidateProfileQueries();
      setEditModalOpen(false);
      notify({ title: 'Contestant profile updated', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Update failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const assignMutation = useMutation({
    mutationFn: () =>
      applicationsService.assignReviewer(selectedEditionId!, applicationId, {
        assigneeUserId: assigneeUserId.trim(),
        assignmentType,
      }),
    onSuccess: async () => {
      await invalidateProfileQueries();
      setAssignModalOpen(false);
      notify({ title: 'Reviewer assigned', tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Assignment failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const decisionMutation = useMutation({
    mutationFn: (payload: ApplicationDecisionDto) =>
      applicationsService.decideApplicationReview(selectedEditionId!, applicationId, payload),
    onSuccess: async (_data, vars) => {
      await invalidateProfileQueries();
      setDecisionModalOpen(false);
      setVerifyConfirmOpen(false);
      notify({ title: `Application marked ${humanizeEnum(vars.outcome)}`, tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Decision failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const slotDecisionMutation = useMutation({
    mutationFn: (payload: {
      assetId: string;
      outcome: 'APPROVED' | 'REUPLOAD_REQUESTED' | 'REJECTED';
      feedback?: string;
      reasonCode?: string;
      expectedVersionId?: string;
    }) =>
      portfolioService.decidePortfolioAsset(selectedEditionId!, payload.assetId, {
        outcome: payload.outcome,
        feedback: payload.feedback,
        reasonCode: payload.reasonCode,
        expectedVersionId: payload.expectedVersionId,
      }),
    onSuccess: async (_data, vars) => {
      await invalidateProfileQueries();
      setSlotFeedbackModal(null);
      setSlotFeedbackText('');
      setSlotReasonCode('');
      notify({ title: `Photo marked ${humanizeEnum(vars.outcome)}`, tone: 'success' });
    },
    onError: (err) =>
      notify({ title: 'Photo decision failed', description: getErrorMessage(err), tone: 'error' }),
  });

  const selectionMutation = useMutation({
    mutationFn: () =>
      selectionService.setStageResult(selectedEditionId!, applicationId, {
        stageId: selStageId,
        result: selResult,
        finalOutcome: selFinalOutcome,
        reasonCode: selReasonCode.trim() || undefined,
        notes: selNotes.trim() || undefined,
      }),
    onSuccess: async () => {
      await invalidateProfileQueries();
      setSelectionModalOpen(false);
      setSelReasonCode('');
      setSelNotes('');
      notify({ title: 'Selection status updated', tone: 'success' });
    },
    onError: (err) =>
      notify({
        title: 'Selection update failed',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  const sendMessageMutation = useMutation({
    mutationFn: () => {
      const channels: Array<'FCM' | 'EMAIL'> = [];
      if (msgSendPush) channels.push('FCM');
      if (msgSendEmail && Boolean(detailQuery.data?.ownerContact?.email)) channels.push('EMAIL');
      return applicationsService.sendNotification(selectedEditionId!, applicationId, {
        channels,
        title: msgTitle.trim(),
        message: msgBody.trim(),
      });
    },
    onSuccess: (res) => {
      setMessageModalOpen(false);
      setMsgTitle('');
      setMsgBody('');
      const parts: string[] = [];
      if (res.pushQueued) parts.push('Push notification');
      if (res.emailQueued) parts.push('Email');
      notify({
        title: 'Message queued for delivery',
        description:
          parts.length > 0
            ? `Queued ${parts.join(' & ')} for ${app?.fullName || 'contestant'}.`
            : 'Notification processed.',
        tone: 'success',
      });
    },
    onError: (err) =>
      notify({
        title: 'Failed to send message',
        description: getErrorMessage(err),
        tone: 'error',
      }),
  });

  function openMessageModal(current: AdminApplicationDetail) {
    setMsgSendPush(true);
    setMsgSendEmail(Boolean(current.ownerContact?.email));
    setMsgTitle('');
    setMsgBody('');
    setMessageModalOpen(true);
  }

  useEffect(() => {
    const stages = stagesQuery.data;
    if (stages && stages.length > 0 && !selStageId) {
      setSelStageId(detailQuery.data?.currentStage?.id ?? stages[0]!.id);
    }
  }, [stagesQuery.data, detailQuery.data?.currentStage?.id, selStageId]);

  const app = detailQuery.data;
  const portfolioAssets = app?.assets.filter((a) => a.slot !== 'IDENTITY_DOCUMENT') ?? [];
  const identityAsset = app?.assets.find((a) => a.slot === 'IDENTITY_DOCUMENT');
  const closeUpAsset = portfolioAssets.find((a) => a.slot === 'CLOSE_UP');
  const journey = app ? getApplicationJourney(app, portfolioAssets, identityAsset) : null;
  const unifiedHistory = useMemo(() => (app ? buildUnifiedHistory(app) : []), [app]);
  const approvedPortfolioCount = portfolioAssets.filter((a) => a.reviewState === 'APPROVED').length;
  const journeySections: Array<{
    tab: ProfileTab;
    title: string;
    stepNumbers: number[];
  }> = [
    { tab: 'overview', title: 'Personal Overview', stepNumbers: [1, 5] },
    { tab: 'connections', title: 'Karnataka Connections', stepNumbers: [2] },
    {
      tab: 'portfolio',
      title: `Portfolio (${approvedPortfolioCount}/4 Approved)`,
      stepNumbers: [3],
    },
    { tab: 'assignments', title: 'KYC & Assignments', stepNumbers: [4] },
    {
      tab: 'history',
      title: `Review & Decision History (${unifiedHistory.length})`,
      stepNumbers: [6],
    },
  ];

  const codeSummary = app ? getContestantCodeSummary(app) : null;
  const readiness = app?.readiness;
  const isWithdrawn =
    app?.applicationState === 'WITHDRAWN' || app?.applicationState === 'WITHDRAWAL_REQUESTED';
  const isAppVerified = app?.reviewState === 'VERIFIED';
  const latestOverallVerifyReview = useMemo(
    () =>
      app?.reviews.find((r) => r.scope === 'APPLICATION_OVERALL' && r.outcome === 'VERIFIED') ??
      null,
    [app],
  );

  return (
    <OrganizerAppShell
      section="Contestants"
      detail={app?.contestantCode || applicationId.slice(0, 8)}
    >
      <PageHeader
        eyebrow={`CONTESTANT PROFILE · ${app?.contestantCode || applicationId.slice(0, 8)}`}
        title={app?.fullName || 'Contestant Application'}
        description={
          app
            ? `${
                app.submittedAt
                  ? `Submitted ${formatIstDateTime(app.submittedAt)}`
                  : `Created ${formatIstDateTime(app.createdAt)}`
              } · Overall review: ${humanizeEnum(app.reviewState)}`
            : 'Loading applicant record…'
        }
        actions={
          <>
            <SecondaryButton
              type="button"
              onClick={() => {
                if (typeof window !== 'undefined' && window.history.length > 1) {
                  router.back();
                } else {
                  router.push('/contestants');
                }
              }}
            >
              <ArrowLeft className="h-3.5 w-3.5" />
              Back to Roster
            </SecondaryButton>
            {app && !isWithdrawn && (
              <PermissionGate capability="APPLICATION_DECIDE">
                <SecondaryButton type="button" onClick={() => openEditModal(app)}>
                  <Edit3 className="h-3.5 w-3.5" />
                  Edit Profile
                </SecondaryButton>
              </PermissionGate>
            )}
            <PermissionGate capability="REVIEW_ASSIGN">
              <SecondaryButton
                type="button"
                onClick={() => {
                  setShowManualAssigneeId(false);
                  setAssignModalOpen(true);
                }}
              >
                <UserPlus className="h-3.5 w-3.5" />
                Assign Reviewer
              </SecondaryButton>
            </PermissionGate>
            {app && (
              <PermissionGate capability="NOTIFICATION_SEND">
                <SecondaryButton type="button" onClick={() => openMessageModal(app)}>
                  <Send className="h-3.5 w-3.5" />
                  Send Message
                </SecondaryButton>
              </PermissionGate>
            )}
            {app && app.applicationState === 'SUBMITTED' && (
              <PermissionGate capability="SELECTION_MANAGE">
                <SecondaryButton
                  type="button"
                  onClick={() => {
                    setSelStageId(app.currentStage?.id ?? stagesQuery.data?.[0]?.id ?? '');
                    setSelFinalOutcome(
                      (app.finalOutcome as NonNullable<SetStageResultDto['finalOutcome']>) ||
                        'NONE',
                    );
                    setSelectionModalOpen(true);
                  }}
                >
                  <Award className="h-3.5 w-3.5" />
                  Update Selection
                </SecondaryButton>
              </PermissionGate>
            )}
            {app && !isWithdrawn && (
              <PermissionGate capability="APPLICATION_DECIDE">
                {isAppVerified ? (
                  <SecondaryButton
                    type="button"
                    onClick={() => openDecisionModal('ACTION_REQUIRED')}
                  >
                    <Edit3 className="h-3.5 w-3.5" />
                    Change Review Status
                  </SecondaryButton>
                ) : (
                  <PrimaryButton
                    type="button"
                    onClick={() =>
                      openDecisionModal(readiness?.isReadyForApproval ? 'VERIFIED' : 'IN_REVIEW')
                    }
                  >
                    <CheckCircle2 className="h-3.5 w-3.5" />
                    Verify / Decide
                  </PrimaryButton>
                )}
              </PermissionGate>
            )}
          </>
        }
      />

      {!selectedEditionId ? (
        <AlertBanner tone="warning" title="No edition selected">
          Select a pageant edition from the top bar to inspect this contestant.
        </AlertBanner>
      ) : detailQuery.isLoading ? (
        <LoadingSkeleton className="h-72" />
      ) : detailQuery.error ? (
        <ErrorState error={detailQuery.error} onRetry={() => void detailQuery.refetch()} />
      ) : !app ? null : (
        <div className="space-y-5">
          {app.legalHold && (
            <AlertBanner tone="danger" title="Active Legal Hold">
              Reason: {app.legalHoldReason || 'Compliance hold active'}. Erasure requests are
              blocked while legal hold remains enabled.
            </AlertBanner>
          )}

          {/* Profile header summary card */}
          <PanelCard>
            <div className="flex flex-col justify-between gap-4 lg:flex-row lg:items-center">
              <div className="flex items-center gap-4">
                {closeUpAsset && closeUpAsset.state === 'AVAILABLE_FOR_REVIEW' ? (
                  <PermissionGate
                    capability="PORTFOLIO_REVIEW"
                    fallback={
                      <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-base font-bold text-[#F2DFB8]">
                        {getInitials(app.fullName, 'MK')}
                      </div>
                    }
                  >
                    <div className="h-14 w-14 shrink-0 overflow-hidden rounded-full border border-[#DFD2E6] bg-[#28192F]">
                      <SecureImageViewer
                        assetId={closeUpAsset.id}
                        alt={app.fullName || 'Contestant Portrait'}
                        variant="preview"
                        purpose="CONTESTANT_PROFILE_AVATAR"
                        className="aspect-square h-14 w-14"
                      />
                    </div>
                  </PermissionGate>
                ) : (
                  <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-full bg-[#28192F] text-base font-bold text-[#F2DFB8]">
                    {getInitials(app.fullName, 'MK')}
                  </div>
                )}
                <div>
                  <h2 className="font-editorial m-0 text-2xl font-semibold text-[var(--ink)]">
                    {app.fullName || 'Unnamed Contestant'}
                  </h2>
                  <p className="mt-0.5 text-xs text-[var(--muted)]">
                    <span
                      className={
                        codeSummary?.isCode ? 'font-mono font-semibold text-[#5E3E82]' : ''
                      }
                    >
                      {codeSummary?.isCode ? `Code: ${codeSummary.label}` : codeSummary?.label}
                    </span>
                    {app.preferredDisplayName ? ` · Stage name: ${app.preferredDisplayName}` : ''}
                    {app.instagramHandle ? ` · @${app.instagramHandle.replace(/^@/, '')}` : ''}
                  </p>
                </div>
              </div>

              {/* Explicitly labeled dimension status chips */}
              <div className="flex flex-wrap gap-3">
                <div className="space-y-1">
                  <span className="block text-[10px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                    Application
                  </span>
                  <StatusBadge status={app.applicationState} />
                </div>
                <div className="space-y-1">
                  <span className="block text-[10px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                    KYC Status
                  </span>
                  <KycStatusBadge
                    status={
                      app.kycStatus ??
                      toCanonicalKycStatus(app.identityVerificationState, {
                        hasAsset: Boolean(identityAsset),
                        assetState: identityAsset?.state,
                        hasMaskedNumber: Boolean(app.privateDetails?.maskedIdNumber),
                      })
                    }
                  />
                </div>
                <div className="space-y-1">
                  <span className="block text-[10px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                    Overall Review
                  </span>
                  <StatusBadge status={app.reviewState} />
                </div>
                <div className="space-y-1">
                  <span className="block text-[10px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                    Selection
                  </span>
                  <StatusBadge
                    status={
                      app.finalOutcome && app.finalOutcome !== 'NONE'
                        ? app.finalOutcome
                        : app.currentSelectionResult || 'PENDING'
                    }
                  />
                </div>
              </div>
            </div>
          </PanelCard>

          {/* One progress-aware navigation row for the application detail sections. */}
          {journey && (
            <PanelCard
              title="Application Progress"
              subtitle={`Current step: Step ${journey.currentStep.stepNumber} of ${journey.steps.length} — ${journey.currentStep.title} (${journey.currentStep.detail})`}
              action={
                <span className="inline-flex items-center gap-1.5 rounded-full bg-[#EFE8F6] px-3 py-1 text-[11px] font-semibold text-[#5E3E82]">
                  {journey.completedCount} / {journey.steps.length} steps completed
                </span>
              }
            >
              <div
                role="tablist"
                aria-label="Contestant detail sections"
                className="grid grid-cols-2 gap-2.5 md:grid-cols-3 lg:grid-cols-5"
              >
                {journeySections.map((section) => {
                  const sectionSteps = journey.steps.filter((step) =>
                    section.stepNumbers.includes(step.stepNumber),
                  );
                  const isDone = sectionSteps.every((step) => step.status === 'done');
                  const isAttention = sectionSteps.some((step) => step.status === 'attention');
                  const isCurrent = sectionSteps.some((step) => step.status === 'current');
                  const status: StepStatus = isAttention
                    ? 'attention'
                    : isDone
                      ? 'done'
                      : isCurrent
                        ? 'current'
                        : 'upcoming';
                  const detail = sectionSteps
                    .map((step) => `${step.title}: ${step.detail}`)
                    .join(' · ');
                  const statusLabel =
                    status === 'done'
                      ? 'Done'
                      : status === 'current'
                        ? 'In progress'
                        : status === 'attention'
                          ? 'Attention'
                          : 'Pending';

                  return (
                    <button
                      key={section.tab}
                      type="button"
                      role="tab"
                      aria-selected={tab === section.tab}
                      aria-label={`${section.title}. ${statusLabel}. ${detail}`}
                      onClick={() => setTab(section.tab)}
                      className={`flex min-w-0 flex-col items-start gap-1.5 rounded-xl border p-3 text-left transition-colors ${
                        tab === section.tab
                          ? 'border-[#7955A5] bg-[#FAF6FE] ring-1 ring-[#7955A5]/30'
                          : isDone
                            ? 'border-[#C9E4D8] bg-[#F5FBF8] hover:border-[#9FD0BA]'
                            : isAttention
                              ? 'border-[#E9C2C2] bg-[#FDF5F5] hover:border-[#D99B9B]'
                              : 'border-[var(--line)] bg-[#FCFAFC] hover:bg-[#F7F3F9]'
                      }`}
                    >
                      <div className="flex w-full items-center justify-between gap-1.5">
                        <span
                          className={`inline-flex h-5 w-5 items-center justify-center rounded-full text-[10px] font-bold ${
                            isDone
                              ? 'bg-[#438A6C] text-white'
                              : isCurrent
                                ? 'bg-[#28192F] text-[#F2DFB8]'
                                : isAttention
                                  ? 'bg-[#B34343] text-white'
                                  : 'bg-[#E9E2EE] text-[#66586D]'
                          }`}
                        >
                          {isDone ? (
                            <Check className="h-3 w-3" />
                          ) : isAttention ? (
                            <AlertTriangle className="h-3 w-3" />
                          ) : isCurrent ? (
                            <Clock className="h-3 w-3" />
                          ) : (
                              section.stepNumbers[0]
                          )}
                        </span>
                        <span className="text-[10px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                          {statusLabel}
                        </span>
                      </div>
                      <p className="m-0 text-xs font-semibold text-[var(--ink)]">
                        {section.title}
                      </p>
                      <p className="m-0 text-[11px] leading-snug text-[var(--muted)]">
                        {detail}
                      </p>
                    </button>
                  );
                })}
              </div>
            </PanelCard>
          )}

          {/* Personal Overview + Server-Authoritative Verification Readiness */}
          {tab === 'overview' && (
            <ResponsiveGrid cols={2}>
              <PanelCard
                title="Applicant particulars & eligibility"
                action={
                  !isWithdrawn && (
                    <PermissionGate capability="APPLICATION_DECIDE">
                      <SecondaryButton
                        type="button"
                        onClick={() => openEditModal(app)}
                        className="px-3 py-1.5 text-xs"
                      >
                        <Edit3 className="h-3.5 w-3.5" />
                        Edit Particulars
                      </SecondaryButton>
                    </PermissionGate>
                  )
                }
              >
                <dl className="grid grid-cols-2 gap-4 text-xs">
                  <div>
                    <dt className="text-[var(--muted)]">Full legal name</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {app.fullName || 'Not provided'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Stage / preferred name</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {app.preferredDisplayName || 'Not specified'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Date of birth</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {formatIstDate(app.dateOfBirth)}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Height</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {app.heightCm ? `${app.heightCm} cm` : 'Not provided'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Instagram</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {app.instagramHandle
                        ? `@${app.instagramHandle.replace(/^@/, '')}`
                        : 'Not provided'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Current selection stage</dt>
                    <dd className="m-0 mt-1 font-semibold text-[var(--ink)]">
                      {app.currentStage ? app.currentStage.name : 'Not assigned'}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Eligibility check</dt>
                    <dd className="m-0 mt-1">
                      <StatusBadge status={app.eligibilityState} />
                    </dd>
                  </div>
                  <div>
                    <dt className="text-[var(--muted)]">Final outcome</dt>
                    <dd className="m-0 mt-1">
                      <StatusBadge status={app.finalOutcome || 'NONE'} />
                    </dd>
                  </div>
                  {(() => {
                    const phoneNumber = app.ownerContact?.phoneNumber ?? null;
                    const email = app.ownerContact?.email ?? null;
                    const emergencyName = app.privateDetails?.emergencyContactName ?? null;
                    const emergencyPhone = app.privateDetails?.emergencyContactPhone ?? null;
                    const extraContacts = (app.ownerContact?.contacts ?? []).filter((c) => {
                      if (c.type === 'PHONE' && phoneNumber && c.value === phoneNumber) {
                        return false;
                      }
                      if (
                        c.type === 'EMAIL' &&
                        email &&
                        c.value.toLowerCase() === email.toLowerCase()
                      ) {
                        return false;
                      }
                      return true;
                    });

                    return (
                      <div className="col-span-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-3">
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <dt className="text-[11px] font-semibold uppercase tracking-wider text-[var(--muted)]">
                            Contact details
                          </dt>
                          <PermissionGate capability="NOTIFICATION_SEND">
                            <button
                              type="button"
                              onClick={() => openMessageModal(app)}
                              className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#6E4A97] hover:underline"
                            >
                              <Send className="h-3 w-3" />
                              Send Push / Email
                            </button>
                          </PermissionGate>
                        </div>
                        <dd className="m-0 mt-2.5 grid grid-cols-1 gap-3 sm:grid-cols-2">
                          <div>
                            <span className="flex items-center gap-1.5 text-[11px] text-[var(--muted)]">
                              <Phone className="h-3 w-3 text-[#6E4A97]" />
                              Mobile number
                            </span>
                            <div className="mt-1 flex flex-wrap items-center gap-1.5">
                              {phoneNumber ? (
                                <>
                                  <a
                                    href={`tel:${phoneNumber}`}
                                    className="font-semibold text-[var(--ink)] no-underline hover:text-[#6E4A97] hover:underline"
                                  >
                                    {phoneNumber}
                                  </a>
                                  <span
                                    className={`inline-flex items-center rounded-full px-1.5 py-0.5 text-[10px] font-semibold ${
                                      app.ownerContact?.phoneVerified
                                        ? 'bg-[#E9F3ED] text-[#2E6B4E]'
                                        : 'bg-[#F8EFDF] text-[#7A5923]'
                                    }`}
                                  >
                                    {app.ownerContact?.phoneVerified ? 'Verified' : 'Unverified'}
                                  </span>
                                </>
                              ) : (
                                <span className="font-semibold text-[var(--muted)]">
                                  Not provided
                                </span>
                              )}
                            </div>
                          </div>

                          <div>
                            <span className="flex items-center gap-1.5 text-[11px] text-[var(--muted)]">
                              <Mail className="h-3 w-3 text-[#6E4A97]" />
                              Email address
                            </span>
                            <div className="mt-1 flex flex-wrap items-center gap-1.5">
                              {email ? (
                                <>
                                  <a
                                    href={`mailto:${email}`}
                                    className="break-all font-semibold text-[var(--ink)] no-underline hover:text-[#6E4A97] hover:underline"
                                  >
                                    {email}
                                  </a>
                                  <span
                                    className={`inline-flex items-center rounded-full px-1.5 py-0.5 text-[10px] font-semibold ${
                                      app.ownerContact?.emailVerified
                                        ? 'bg-[#E9F3ED] text-[#2E6B4E]'
                                        : 'bg-[#F8EFDF] text-[#7A5923]'
                                    }`}
                                  >
                                    {app.ownerContact?.emailVerified ? 'Verified' : 'Unverified'}
                                  </span>
                                </>
                              ) : (
                                <span className="font-semibold text-[var(--muted)]">
                                  Not provided
                                </span>
                              )}
                            </div>
                          </div>

                          <div>
                            <span className="block text-[11px] text-[var(--muted)]">
                              Emergency contact name
                            </span>
                            <span className="mt-1 block font-semibold text-[var(--ink)]">
                              {emergencyName || 'Not provided'}
                            </span>
                          </div>

                          <div>
                            <span className="block text-[11px] text-[var(--muted)]">
                              Emergency contact phone
                            </span>
                            {emergencyPhone ? (
                              <a
                                href={`tel:${emergencyPhone}`}
                                className="mt-1 inline-block font-semibold text-[var(--ink)] no-underline hover:text-[#6E4A97] hover:underline"
                              >
                                {emergencyPhone}
                              </a>
                            ) : (
                              <span className="mt-1 block font-semibold text-[var(--muted)]">
                                Not provided
                              </span>
                            )}
                          </div>

                          {extraContacts.length > 0 && (
                            <div className="sm:col-span-2 border-t border-[var(--line)] pt-2">
                              <span className="block text-[11px] text-[var(--muted)]">
                                Additional contacts
                              </span>
                              <div className="mt-1 flex flex-wrap gap-2">
                                {extraContacts.map((contact) => (
                                  <span
                                    key={contact.id}
                                    className="inline-flex items-center gap-1 rounded-full border border-[var(--line)] bg-white px-2.5 py-0.5 text-[11px] font-medium text-[var(--ink)]"
                                  >
                                    <span>{contact.type === 'PHONE' ? 'Phone' : 'Email'}:</span>
                                    <span>{contact.value}</span>
                                    {contact.verified && (
                                      <span className="text-[10px] font-semibold text-[#2E6B4E]">
                                        · Verified
                                      </span>
                                    )}
                                  </span>
                                ))}
                              </div>
                            </div>
                          )}
                        </dd>
                      </div>
                    );
                  })()}
                  {(app.privateDetails?.idDocumentType || app.privateDetails?.maskedIdNumber) && (
                    <div className="col-span-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-3 py-2">
                      <dt className="text-[var(--muted)]">Application KYC Document</dt>
                      <dd className="m-0 mt-1 flex flex-wrap items-center gap-2 font-semibold text-[var(--ink)]">
                        <span>{app.privateDetails.idDocumentType || 'KYC Document'}</span>
                        {app.privateDetails.maskedIdNumber && (
                          <span className="font-mono text-[11px] text-[#5E3E82]">
                            {app.privateDetails.maskedIdNumber}
                          </span>
                        )}
                        {app.privateDetails.idVerifiedAt && (
                          <span className="text-[11px] font-normal text-[#356F52]">
                            · Verified {formatIstDateTime(app.privateDetails.idVerifiedAt)}
                          </span>
                        )}
                      </dd>
                    </div>
                  )}
                </dl>

                {app.eligibilityState === 'MANUAL_REVIEW' && !isWithdrawn && (
                  <PermissionGate capability="APPLICATION_DECIDE">
                    <div className="mt-4 rounded-xl border border-[#ECDABA] bg-[#F8EFDF] p-3 text-xs text-[#7A5923]">
                      <p className="m-0 font-semibold">Manual eligibility review pending</p>
                      <p className="mt-1 mb-2 text-[11px]">
                        Inspect district/domicile or age/height details and resolve eligibility with
                        an audit reason.
                      </p>
                      <SecondaryButton
                        type="button"
                        onClick={() => openEditModal(app)}
                        className="px-3 py-1.5 text-xs"
                      >
                        Resolve Manual Eligibility
                      </SecondaryButton>
                    </div>
                  </PermissionGate>
                )}
              </PanelCard>

              <PanelCard
                title="Verification readiness & final decision"
                subtitle="Preconditions enforced by Miss Karnataka servers before final approval."
                action={
                  <StatusBadge
                    status={readiness?.isReadyForApproval ? 'VERIFIED' : app.reviewState}
                    label={readiness?.isReadyForApproval ? 'Ready to Verify' : undefined}
                  />
                }
              >
                <div className="space-y-4 text-xs">
                  {readiness?.checks && (
                    <div className="space-y-2">
                      {[
                        {
                          label: 'Eligibility passed',
                          passed: readiness.checks.eligibilityPassed,
                          actionLabel: 'Resolve',
                          onAction: () => openEditModal(app),
                        },
                        {
                          label: 'KYC verified',
                          passed: readiness.checks.identityVerified,
                          actionLabel: 'Inspect KYC →',
                          onAction: () => setTab('assignments'),
                        },
                        {
                          label: `Portfolio photos (${readiness.checks.portfolioApprovedCount}/${readiness.checks.portfolioTotalCount} approved)`,
                          passed:
                            readiness.checks.portfolioApprovedCount >=
                            readiness.checks.portfolioTotalCount,
                          actionLabel: 'Review Photos →',
                          onAction: () => setTab('portfolio'),
                        },
                        {
                          label: 'Application submitted (not draft)',
                          passed: readiness.checks.submitted,
                        },
                        {
                          label: 'Personal details & districts complete',
                          passed: readiness.checks.profileComplete,
                          actionLabel: 'Edit',
                          onAction: () => setTab('connections'),
                        },
                      ].map((row) => (
                        <div
                          key={row.label}
                          className="flex items-center justify-between gap-2 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-3 py-2"
                        >
                          <div className="flex items-center gap-2">
                            <span
                              className={`inline-flex h-4 w-4 items-center justify-center rounded-full ${
                                row.passed
                                  ? 'bg-[#438A6C] text-white'
                                  : 'bg-[#E5DCE8] text-[#66586D]'
                              }`}
                            >
                              {row.passed ? (
                                <Check className="h-2.5 w-2.5" />
                              ) : (
                                <Clock className="h-2.5 w-2.5" />
                              )}
                            </span>
                            <span className="font-medium text-[var(--ink)]">{row.label}</span>
                          </div>
                          {!row.passed && row.actionLabel && row.onAction && (
                            <button
                              type="button"
                              onClick={row.onAction}
                              className="text-[11px] font-semibold text-[#6E4A97] hover:underline"
                            >
                              {row.actionLabel}
                            </button>
                          )}
                        </div>
                      ))}
                    </div>
                  )}

                  {readiness && !readiness.isReadyForApproval && readiness.blockers.length > 0 && (
                    <div className="rounded-xl border border-[#ECDABA] bg-[#FFF8EB] p-3 text-[11px] text-[#7A5923]">
                      <strong className="block">Blocking preconditions for Verify:</strong>
                      <ul className="mt-1 mb-0 list-disc pl-4 space-y-0.5">
                        {readiness.blockers.map((b) => (
                          <li key={b}>{b}</li>
                        ))}
                      </ul>
                    </div>
                  )}

                  {!isWithdrawn && (
                    <PermissionGate capability="APPLICATION_DECIDE">
                      {isAppVerified ? (
                        <div className="space-y-2.5 border-t border-[var(--line)] pt-3">
                          <div className="flex items-start gap-2.5 rounded-xl border border-[#BFE0CD] bg-[#E9F3ED] p-3">
                            <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-[#2E6B4E]" />
                            <div>
                              <p className="m-0 text-xs font-semibold text-[#2E6B4E]">
                                Application Verified
                              </p>
                              <p className="m-0 mt-0.5 text-[11px] text-[#356F52]">
                                {latestOverallVerifyReview
                                  ? `Verified on ${formatIstDateTime(latestOverallVerifyReview.createdAt)}.`
                                  : 'All preconditions verified and confirmed.'}
                              </p>
                            </div>
                          </div>
                          <div className="flex flex-wrap items-center gap-2">
                            <SecondaryButton
                              type="button"
                              disabled={decisionMutation.isPending}
                              onClick={() => openDecisionModal('ACTION_REQUIRED')}
                            >
                              <AlertTriangle className="h-3.5 w-3.5" />
                              Request Action
                            </SecondaryButton>
                            <DangerButton
                              type="button"
                              disabled={decisionMutation.isPending}
                              onClick={() => openDecisionModal('NOT_APPROVED')}
                            >
                              <XCircle className="h-3.5 w-3.5" />
                              Not Approve
                            </DangerButton>
                          </div>
                        </div>
                      ) : (
                        <div className="flex flex-wrap items-center gap-2 border-t border-[var(--line)] pt-3">
                          <PrimaryButton
                            type="button"
                            disabled={!readiness?.isReadyForApproval || decisionMutation.isPending}
                            onClick={() => setVerifyConfirmOpen(true)}
                          >
                            <ShieldCheck className="h-4 w-4" />
                            Verify Application
                          </PrimaryButton>
                          <SecondaryButton
                            type="button"
                            disabled={decisionMutation.isPending}
                            onClick={() => openDecisionModal('ACTION_REQUIRED')}
                          >
                            <AlertTriangle className="h-3.5 w-3.5" />
                            Request Action
                          </SecondaryButton>
                          <DangerButton
                            type="button"
                            disabled={decisionMutation.isPending}
                            onClick={() => openDecisionModal('NOT_APPROVED')}
                          >
                            <XCircle className="h-3.5 w-3.5" />
                            Not Approve
                          </DangerButton>
                          {app.applicationState === 'DRAFT' && (
                            <SecondaryButton
                              type="button"
                              onClick={() => setSubmitAssistOpen(true)}
                            >
                              <Send className="h-3.5 w-3.5 text-[#6E4A97]" />
                              Submit Draft (Help Centre)
                            </SecondaryButton>
                          )}
                        </div>
                      )}
                    </PermissionGate>
                  )}

                  <div className="flex flex-wrap items-center gap-3 pt-1 text-[11px]">
                    <Link
                      href={`/portfolio-review?applicationId=${app.id}`}
                      className="font-semibold text-[#6E4A97] no-underline hover:underline"
                    >
                      Open in Portfolio Queue →
                    </Link>
                    <Link
                      href={`/identity-verification?applicationId=${app.id}`}
                      className="font-semibold text-[#356F52] no-underline hover:underline"
                    >
                      Open in Identity Queue →
                    </Link>
                  </div>
                </div>
              </PanelCard>

              <ContestantTelemetryCard
                ownerTelemetry={app.ownerTelemetry}
                applicationOrigin={app.applicationOrigin}
              />
            </ResponsiveGrid>
          )}

          {/* TAB 2: Karnataka Connections */}
          {tab === 'connections' && (
            <PanelCard
              title="Karnataka domicile & district ties"
              action={
                !isWithdrawn && (
                  <PermissionGate capability="APPLICATION_DECIDE">
                    <SecondaryButton
                      type="button"
                      onClick={() => openEditModal(app)}
                      className="px-3 py-1.5 text-xs"
                    >
                      <Edit3 className="h-3.5 w-3.5" />
                      Edit Districts &amp; Note
                    </SecondaryButton>
                  </PermissionGate>
                )
              }
            >
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
                {[
                  { label: 'Birth district', value: app.birthDistrict?.name },
                  { label: 'Native district', value: app.nativeDistrict?.name },
                  { label: 'Current district', value: app.currentDistrict?.name },
                ].map((d) => (
                  <div
                    key={d.label}
                    className="flex items-start gap-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4"
                  >
                    <MapPin className="mt-0.5 h-4 w-4 shrink-0 text-[#7955A5]" />
                    <div>
                      <p className="m-0 text-[11px] text-[var(--muted)]">{d.label}</p>
                      <p className="m-0 mt-1 text-sm font-semibold text-[var(--ink)]">
                        {d.value || 'Not provided'}
                      </p>
                    </div>
                  </div>
                ))}
              </div>
              <div className="mt-4 rounded-xl border border-[var(--line)] bg-white p-4 text-xs">
                <strong className="text-[var(--ink)]">Outside Karnataka note:</strong>
                <p className="mt-1 mb-0 text-[var(--muted)]">
                  {app.outsideKarnatakaNote || 'None recorded.'}
                </p>
              </div>
            </PanelCard>
          )}

          {/* TAB 3: Canonical 4-Slot Portfolio with Inline Approve / Re-upload / Reject */}
          {tab === 'portfolio' && (
            <PanelCard
              title="Portfolio photographs (4 canonical slots)"
              subtitle="Approve, request replacement, or reject individual frames directly here, or inspect upload versions."
              action={
                <Link href={`/portfolio-review?applicationId=${app.id}`} className="no-underline">
                  <SecondaryButton type="button">
                    <Images className="h-3.5 w-3.5" />
                    Open Portfolio Queue →
                  </SecondaryButton>
                </Link>
              }
            >
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
                {PORTFOLIO_SLOTS_ORDER.map((slot) => {
                  const asset = portfolioAssets.find((a) => a.slot === slot);
                  return (
                    <PortfolioSlotCard
                      key={slot}
                      slot={slot}
                      asset={asset}
                      contestantName={app.fullName || 'Contestant'}
                      isMutating={slotDecisionMutation.isPending}
                      onApprove={(target) =>
                        slotDecisionMutation.mutate({
                          assetId: target.id,
                          outcome: 'APPROVED',
                          expectedVersionId: target.currentVersionId ?? undefined,
                        })
                      }
                      onRequestReupload={(target) => {
                        setSlotFeedbackModal({ asset: target, outcome: 'REUPLOAD_REQUESTED' });
                        setSlotFeedbackText(target.reviewFeedback || '');
                        setSlotReasonCode('');
                      }}
                      onReject={(target) => {
                        setSlotFeedbackModal({ asset: target, outcome: 'REJECTED' });
                        setSlotFeedbackText('');
                        setSlotReasonCode('');
                      }}
                      onViewVersions={(target) => setVersionsModalAsset(target)}
                      onAdminUpload={
                        !isWithdrawn ? (targetSlot) => setUploadSlotModal(targetSlot) : undefined
                      }
                    />
                  );
                })}
              </div>
            </PanelCard>
          )}

          {/* TAB 4: Dedicated KYC Inspection, Profile vs App Evidence & Reviewer Assignments */}
          {tab === 'assignments' && (
            <div className="space-y-5">
              {!isWithdrawn && (
                <PermissionGate capability="IDENTITY_VERIFY">
                  <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#E2D6F0] bg-[#FAF6FE] px-4 py-3 text-xs">
                    <div>
                      <p className="m-0 font-semibold text-[#3C2B56]">
                        Help Centre KYC Assist
                      </p>
                      <p className="mt-0.5 mb-0 text-[11px] text-[#6B5B7E]">
                        If the contestant is having trouble uploading their Government ID on mobile,
                        you can upload and encrypt it directly on their behalf.
                      </p>
                    </div>
                    <SecondaryButton type="button" onClick={() => setKycUploadOpen(true)}>
                      <Upload className="h-3.5 w-3.5 text-[#6E4A97]" />
                      Upload / Update KYC
                    </SecondaryButton>
                  </div>
                </PermissionGate>
              )}

              <ResponsiveGrid cols={2}>
                <KycProgressCard
                  title="Contestant Profile KYC (Latest)"
                  status={app.profileKyc?.kycStatus ?? 'NOT_STARTED'}
                  documentType={app.profileKyc?.documentType}
                  maskedIdNumber={app.profileKyc?.maskedIdNumber}
                  versionNumber={app.profileKyc?.currentVersionNumber}
                  timestampLabel={
                    app.profileKyc?.verifiedAt
                      ? `Verified ${formatIstDateTime(app.profileKyc.verifiedAt)}`
                      : app.profileKyc?.updatedAt
                        ? `Updated ${formatIstDateTime(app.profileKyc.updatedAt)}`
                        : undefined
                  }
                  feedback={app.profileKyc?.reviewNotes}
                  note="Profile KYC represents the contestant's newest stored document version and does not retroactively modify submitted editions."
                />
                <KycProgressCard
                  title="Application KYC Evidence"
                  status={
                    app.kycStatus ??
                    toCanonicalKycStatus(app.identityVerificationState, {
                      hasAsset: Boolean(identityAsset),
                      assetState: identityAsset?.state,
                      hasMaskedNumber: Boolean(app.privateDetails?.maskedIdNumber),
                    })
                  }
                  documentType={app.privateDetails?.idDocumentType}
                  maskedIdNumber={app.privateDetails?.maskedIdNumber}
                  versionNumber={identityAsset?.currentVersionNumber}
                  timestampLabel={
                    app.privateDetails?.idVerifiedAt
                      ? `Verified ${formatIstDateTime(app.privateDetails.idVerifiedAt)}`
                      : identityAsset?.updatedAt
                        ? `Submitted ${formatIstDateTime(identityAsset.updatedAt)}`
                        : undefined
                  }
                  feedback={app.privateDetails?.idVerificationNotes}
                  note={
                    identityAsset?.hasBackSide
                      ? 'Front & back KYC sides available.'
                      : identityAsset && identityAsset.state !== 'NOT_UPLOADED'
                        ? 'Front side KYC image attached.'
                        : 'Awaiting contestant KYC attachment.'
                  }
                />
              </ResponsiveGrid>

              <ResponsiveGrid cols={2}>
                <IdentityDecisionPanel
                  editionId={selectedEditionId!}
                  app={app}
                  identityAsset={identityAsset}
                />

                <div className="space-y-5">
                  <PanelCard
                    title="KYC History"
                    subtitle="Version-scoped KYC transitions and organizer verification remarks."
                  >
                    <KycStatusTimeline
                      items={(app.reviews ?? [])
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

                  <PanelCard
                    title="Reviewer & verifier assignments"
                    subtitle="Scoped officers authorized to verify identity or review portfolio frames."
                    action={
                      <PermissionGate capability="REVIEW_ASSIGN">
                        <SecondaryButton
                          type="button"
                          onClick={() => {
                            setShowManualAssigneeId(false);
                            setAssignModalOpen(true);
                          }}
                          className="px-3 py-1.5 text-xs"
                        >
                          <UserPlus className="h-3.5 w-3.5" />
                          Assign Officer
                        </SecondaryButton>
                      </PermissionGate>
                    }
                  >
                    {(app.reviewAssignments ?? []).length === 0 ? (
                      <p className="m-0 text-xs text-[var(--muted)]">
                        No reviewers assigned yet. Platform administrators can inspect directly, or
                        assign a dedicated officer.
                      </p>
                    ) : (
                      <div className="space-y-2.5">
                        {(app.reviewAssignments ?? []).map((a) => {
                          const matchedStaff = staffQuery.data?.find(
                            (s) => s.userId === a.assigneeUserId,
                          );
                          const assigneeDisplay =
                            matchedStaff?.user.displayName ||
                            matchedStaff?.user.adminProfile?.staffEmail ||
                            'Assigned staff officer';
                          return (
                            <div
                              key={a.id}
                              className="flex items-center justify-between rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-4 py-3 text-xs"
                            >
                              <div>
                                <p className="m-0 font-semibold text-[var(--ink)]">
                                  {a.assignmentType === 'IDENTITY_VERIFICATION'
                                    ? 'KYC Verification'
                                    : 'Portfolio Review'}
                                </p>
                                <p className="mt-0.5 text-[11px] text-[var(--muted)]">
                                  Assignee:{' '}
                                  <strong className="text-[var(--ink)]">{assigneeDisplay}</strong>
                                  {matchedStaff ? ` · ${matchedStaff.role.name}` : ''}
                                </p>
                              </div>
                              <span className="text-[11px] text-[var(--muted)]">
                                {formatIstDateTime(a.assignedAt)}
                              </span>
                            </div>
                          );
                        })}
                      </div>
                    )}
                  </PanelCard>
                </div>
              </ResponsiveGrid>
            </div>
          )}

          {/* TAB 5: Unified Humanized Review & Decision History */}
          {tab === 'history' && (
            <PanelCard
              title="Review & decision history"
              subtitle="Unified chronological record of eligibility checks, admin edits, media reviews, and stage decisions."
            >
              {unifiedHistory.length === 0 ? (
                <p className="m-0 text-xs text-[var(--muted)]">
                  No review decisions or lifecycle events recorded yet.
                </p>
              ) : (
                <div className="divide-y divide-[#F0ECF1]">
                  {unifiedHistory.map((item) => (
                    <div
                      key={item.id}
                      className="flex flex-wrap items-start justify-between gap-2 py-3 text-xs"
                    >
                      <div className="space-y-1">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="rounded-md bg-[#F0EAF7] px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide text-[#5E3E82]">
                            {item.category}
                          </span>
                          <p className="m-0 font-semibold text-[var(--ink)]">{item.title}</p>
                        </div>
                        {item.detail && <p className="m-0 text-[var(--muted)]">{item.detail}</p>}
                        {item.reasonCode && (
                          <p className="m-0 font-mono text-[10px] text-[#8A6E3F]">
                            Reason code: {item.reasonCode}
                          </p>
                        )}
                      </div>
                      <span className="tabular-nums text-[11px] text-[var(--muted)]">
                        {formatIstDateTime(item.createdAt)}
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </PanelCard>
          )}
        </div>
      )}

      {/* Verify Application Confirmation Dialog */}
      <ConfirmDialog
        open={verifyConfirmOpen}
        onClose={() => setVerifyConfirmOpen(false)}
        title="Verify Contestant Application?"
        description="This marks the application VERIFIED after confirming KYC verification, all 4 approved portfolio slots, and passed eligibility."
        confirmLabel="Verify Application"
        loading={decisionMutation.isPending}
        onConfirm={() => {
          decisionMutation.mutate({ outcome: 'VERIFIED' });
        }}
      />

      {/* Edit Contestant Particulars & Eligibility Modal */}
      <ModalDialog
        open={editModalOpen}
        onClose={() => setEditModalOpen(false)}
        title="Edit Contestant Particulars & Eligibility"
        eyebrow="ADMIN APPLICATION UPDATE"
        description="Permitted corrections and manual eligibility decisions are recorded atomically in the immutable audit log."
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            editMutation.mutate();
          }}
          className="space-y-3.5"
        >
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Full legal name" htmlFor="edit-fullname">
              <TextInput
                id="edit-fullname"
                minLength={2}
                maxLength={120}
                value={editFullName}
                onChange={(e) => setEditFullName(e.target.value)}
              />
            </FormField>
            <FormField label="Preferred stage name" htmlFor="edit-stage-name">
              <TextInput
                id="edit-stage-name"
                maxLength={80}
                value={editPreferredName}
                onChange={(e) => setEditPreferredName(e.target.value)}
              />
            </FormField>
            <FormField label="Date of birth" htmlFor="edit-dob">
              <DateField
                id="edit-dob"
                type="date"
                value={editDob}
                onChange={(e) => setEditDob(e.target.value)}
              />
            </FormField>
            <FormField label="Height (cm)" htmlFor="edit-height">
              <TextInput
                id="edit-height"
                type="number"
                min={120}
                max={230}
                value={editHeightCm}
                onChange={(e) => setEditHeightCm(e.target.value)}
              />
            </FormField>
          </div>

          <FormField label="Instagram handle" htmlFor="edit-insta">
            <TextInput
              id="edit-insta"
              placeholder="@handle"
              maxLength={64}
              value={editInstagram}
              onChange={(e) => setEditInstagram(e.target.value)}
            />
          </FormField>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <FormField label="Birth district" htmlFor="edit-birth-dist">
              <SelectField
                id="edit-birth-dist"
                value={editBirthDistrictId}
                onChange={(e) => setEditBirthDistrictId(e.target.value)}
              >
                <option value="">Not specified</option>
                {(districtsQuery.data ?? []).map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.name}
                  </option>
                ))}
              </SelectField>
            </FormField>
            <FormField label="Native district" htmlFor="edit-native-dist">
              <SelectField
                id="edit-native-dist"
                value={editNativeDistrictId}
                onChange={(e) => setEditNativeDistrictId(e.target.value)}
              >
                <option value="">Not specified</option>
                {(districtsQuery.data ?? []).map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.name}
                  </option>
                ))}
              </SelectField>
            </FormField>
            <FormField label="Current district" htmlFor="edit-current-dist">
              <SelectField
                id="edit-current-dist"
                value={editCurrentDistrictId}
                onChange={(e) => setEditCurrentDistrictId(e.target.value)}
              >
                <option value="">Not specified</option>
                {(districtsQuery.data ?? []).map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.name}
                  </option>
                ))}
              </SelectField>
            </FormField>
          </div>

          <FormField label="Outside Karnataka note" htmlFor="edit-outside-note">
            <TextInput
              id="edit-outside-note"
              maxLength={200}
              value={editOutsideNote}
              onChange={(e) => setEditOutsideNote(e.target.value)}
            />
          </FormField>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField label="Emergency contact name" htmlFor="edit-emerg-name">
              <TextInput
                id="edit-emerg-name"
                maxLength={120}
                placeholder="Parent / Guardian name"
                value={editEmergencyName}
                onChange={(e) => setEditEmergencyName(e.target.value)}
              />
            </FormField>
            <FormField label="Emergency contact phone" htmlFor="edit-emerg-phone">
              <TextInput
                id="edit-emerg-phone"
                maxLength={32}
                placeholder="+91 98765 43210"
                value={editEmergencyPhone}
                onChange={(e) => setEditEmergencyPhone(e.target.value)}
              />
            </FormField>
          </div>

          {!readiness?.checks.declarationsAccepted &&
            Array.isArray(app?.eligibilityVersion?.requiredDeclarations) &&
            app.eligibilityVersion.requiredDeclarations.length > 0 && (
              <label className="flex cursor-pointer items-center gap-2.5 rounded-xl border border-[#E7DFF0] bg-[#FAF7FD] px-3.5 py-2.5 text-xs">
                <input
                  type="checkbox"
                  checked={editConfirmDeclarations}
                  onChange={(e) => setEditConfirmDeclarations(e.target.checked)}
                  className="h-4 w-4 accent-[#6E4D9C]"
                />
                <span className="text-[#3C2B56]">
                  Accept missing eligibility declarations on contestant&apos;s behalf (Help Centre
                  confirmed)
                </span>
              </label>
            )}

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <FormField
              label="Eligibility override (optional)"
              htmlFor="edit-eligibility"
              hint={app ? `Current: ${humanizeEnum(app.eligibilityState)}` : undefined}
            >
              <SelectField
                id="edit-eligibility"
                value={editEligibilityState}
                onChange={(e) =>
                  setEditEligibilityState(e.target.value as '' | 'PASSED' | 'FAILED')
                }
              >
                <option value="">
                  Keep current ({app ? humanizeEnum(app.eligibilityState) : '—'})
                </option>
                <option value="PASSED">Resolve to Passed</option>
                <option value="FAILED">Resolve to Failed</option>
              </SelectField>
            </FormField>
            <FormField
              label="Audit reason"
              htmlFor="edit-reason"
              required={
                Boolean(editEligibilityState) ||
                editConfirmDeclarations ||
                editEmergencyName.trim() !==
                  (app?.privateDetails?.emergencyContactName ?? '') ||
                editEmergencyPhone.trim() !==
                  (app?.privateDetails?.emergencyContactPhone ?? '')
              }
            >
              <TextInput
                id="edit-reason"
                required={
                  Boolean(editEligibilityState) ||
                  editConfirmDeclarations ||
                  editEmergencyName.trim() !==
                    (app?.privateDetails?.emergencyContactName ?? '') ||
                  editEmergencyPhone.trim() !==
                    (app?.privateDetails?.emergencyContactPhone ?? '')
                }
                minLength={
                  editConfirmDeclarations ||
                  editEmergencyName.trim() !==
                    (app?.privateDetails?.emergencyContactName ?? '') ||
                  editEmergencyPhone.trim() !==
                    (app?.privateDetails?.emergencyContactPhone ?? '')
                    ? 5
                    : 3
                }
                maxLength={300}
                placeholder="Reason for correction or Help Centre assistance"
                value={editReason}
                onChange={(e) => setEditReason(e.target.value)}
              />
            </FormField>
          </div>

          <FormActions>
            <SecondaryButton type="button" onClick={() => setEditModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton type="submit" disabled={editMutation.isPending}>
              {editMutation.isPending ? 'Saving…' : 'Save Changes'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Portfolio Slot Feedback / Rejection Dialog */}
      <ModalDialog
        open={Boolean(slotFeedbackModal)}
        onClose={() => {
          setSlotFeedbackModal(null);
          setSlotFeedbackText('');
          setSlotReasonCode('');
        }}
        title={
          slotFeedbackModal?.outcome === 'REUPLOAD_REQUESTED'
            ? 'Request Photo Re-upload'
            : 'Reject Portfolio Photograph'
        }
        eyebrow={
          slotFeedbackModal ? PORTFOLIO_SLOT_LABELS[slotFeedbackModal.asset.slot] : undefined
        }
        description="Only this photograph slot is updated; payment state and other approved slots remain intact."
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!slotFeedbackModal) return;
            slotDecisionMutation.mutate({
              assetId: slotFeedbackModal.asset.id,
              outcome: slotFeedbackModal.outcome,
              feedback: slotFeedbackText.trim(),
              reasonCode: slotReasonCode.trim() || undefined,
              expectedVersionId: slotFeedbackModal.asset.currentVersionId ?? undefined,
            });
          }}
          className="space-y-4"
        >
          <FormField label="Reason code (optional)" htmlFor="slot-reason-code">
            <TextInput
              id="slot-reason-code"
              placeholder="e.g. BLURRY_LIGHTING"
              value={slotReasonCode}
              onChange={(e) => setSlotReasonCode(e.target.value)}
            />
          </FormField>
          <FormField label="Applicant-facing feedback" htmlFor="slot-feedback-text" required>
            <TextAreaField
              id="slot-feedback-text"
              required
              minLength={3}
              maxLength={500}
              placeholder="Please capture in bright natural daylight without filters."
              value={slotFeedbackText}
              onChange={(e) => setSlotFeedbackText(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setSlotFeedbackModal(null)}>
              Cancel
            </SecondaryButton>
            {slotFeedbackModal?.outcome === 'REJECTED' ? (
              <DangerButton
                type="submit"
                disabled={slotDecisionMutation.isPending || slotFeedbackText.trim().length < 3}
              >
                {slotDecisionMutation.isPending ? 'Submitting…' : 'Confirm Reject Photo'}
              </DangerButton>
            ) : (
              <PrimaryButton
                type="submit"
                disabled={slotDecisionMutation.isPending || slotFeedbackText.trim().length < 3}
              >
                {slotDecisionMutation.isPending ? 'Sending…' : 'Send Re-upload Request'}
              </PrimaryButton>
            )}
          </FormActions>
        </form>
      </ModalDialog>

      {/* Asset Version History Modal */}
      <ModalDialog
        open={Boolean(versionsModalAsset)}
        onClose={() => setVersionsModalAsset(null)}
        title="Upload Version History"
        eyebrow={versionsModalAsset ? PORTFOLIO_SLOT_LABELS[versionsModalAsset.slot] : undefined}
      >
        {versionsQuery.isLoading ? (
          <LoadingSkeleton className="h-32" />
        ) : versionsQuery.error ? (
          <ErrorState error={versionsQuery.error} onRetry={() => void versionsQuery.refetch()} />
        ) : !versionsQuery.data || versionsQuery.data.length === 0 ? (
          <p className="m-0 text-xs text-[var(--muted)]">No uploaded versions found.</p>
        ) : (
          <div className="divide-y divide-[#F0ECF1] text-xs">
            {versionsQuery.data.map((v) => (
              <div key={v.id} className="flex items-center justify-between gap-3 py-2.5">
                <div>
                  <p className="m-0 font-semibold text-[var(--ink)]">
                    Version {v.versionNumber} · {v.detectedMimeType}
                  </p>
                  <p className="m-0 text-[11px] text-[var(--muted)]">
                    {formatBytes(v.sizeBytes)} · Uploaded {formatIstDateTime(v.uploadedAt)}
                  </p>
                  {v.validationState === 'FAILED' && v.validationFailureMessage && (
                    <p className="mt-1 mb-0 text-[11px] text-[#A24B47]">
                      {v.validationFailureCode ? `[${v.validationFailureCode}] ` : ''}
                      {v.validationFailureMessage}
                    </p>
                  )}
                </div>
                <StatusBadge status={v.validationState} />
              </div>
            ))}
          </div>
        )}
      </ModalDialog>

      {/* Assign Reviewer Modal */}
      <ModalDialog
        open={assignModalOpen}
        onClose={() => setAssignModalOpen(false)}
        title="Assign Reviewer or Verifier"
        eyebrow="WORKLOAD ASSIGNMENT"
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            assignMutation.mutate();
          }}
          className="space-y-4"
        >
          <FormField label="Assignment type" htmlFor="assign-type">
            <SelectField
              id="assign-type"
              value={assignmentType}
              onChange={(e) =>
                setAssignmentType(e.target.value as 'PORTFOLIO_REVIEW' | 'IDENTITY_VERIFICATION')
              }
            >
              <option value="PORTFOLIO_REVIEW">Portfolio Review</option>
              <option value="IDENTITY_VERIFICATION">KYC Verification</option>
            </SelectField>
          </FormField>

          {staffQuery.data && staffQuery.data.some((s) => s.active) ? (
            <FormField label="Select staff member" htmlFor="assign-staff-select" required>
              <SelectField
                id="assign-staff-select"
                value={assigneeUserId}
                onChange={(e) => setAssigneeUserId(e.target.value)}
                required={!showManualAssigneeId}
              >
                <option value="">Choose staff member…</option>
                {staffQuery.data
                  .filter((s) => s.active)
                  .map((s) => (
                    <option key={s.id} value={s.userId}>
                      {s.user.displayName ||
                        s.user.adminProfile?.staffEmail ||
                        s.userId.slice(0, 8)}{' '}
                      — {s.role.name}
                    </option>
                  ))}
              </SelectField>
            </FormField>
          ) : (
            <AlertBanner tone="info" title="Staff directory not loaded">
              Enter the staff User ID below or add officers in Team &amp; Roles.
            </AlertBanner>
          )}

          <div>
            <button
              type="button"
              onClick={() => setShowManualAssigneeId((v) => !v)}
              className="text-[11px] font-semibold text-[#7955A5] underline-offset-2 hover:underline"
            >
              {showManualAssigneeId
                ? 'Hide manual staff ID override'
                : 'Or enter staff User ID manually'}
            </button>
            {showManualAssigneeId && (
              <div className="mt-2">
                <FormField label="Staff User ID (advanced)" htmlFor="assign-uuid" required>
                  <TextInput
                    id="assign-uuid"
                    required
                    placeholder="Staff user UUID"
                    value={assigneeUserId}
                    onChange={(e) => setAssigneeUserId(e.target.value)}
                  />
                </FormField>
              </div>
            )}
          </div>

          <FormActions>
            <SecondaryButton type="button" onClick={() => setAssignModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton
              type="submit"
              disabled={assignMutation.isPending || !assigneeUserId.trim()}
            >
              {assignMutation.isPending ? 'Assigning…' : 'Assign Officer'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {/* Selection Stage Update Modal */}
      <ModalDialog
        open={selectionModalOpen}
        onClose={() => setSelectionModalOpen(false)}
        title="Update Contestant Selection Status"
        eyebrow="SELECTION PROGRESSION"
      >
        {!stagesQuery.data || stagesQuery.data.length === 0 ? (
          <AlertBanner tone="info" title="No selection stages configured">
            Create selection stages in{' '}
            <Link href="/selection" className="font-semibold underline">
              Selection &amp; Shortlisting
            </Link>{' '}
            before recording stage results.
          </AlertBanner>
        ) : (
          <form
            onSubmit={(e) => {
              e.preventDefault();
              selectionMutation.mutate();
            }}
            className="space-y-4"
          >
            <FormField label="Selection stage" htmlFor="sel-stage" required>
              <SelectField
                id="sel-stage"
                value={selStageId}
                onChange={(e) => setSelStageId(e.target.value)}
              >
                {stagesQuery.data.map((st) => (
                  <option key={st.id} value={st.id}>
                    {st.name}
                  </option>
                ))}
              </SelectField>
            </FormField>
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <FormField label="Stage result" htmlFor="sel-result" required>
                <SelectField
                  id="sel-result"
                  value={selResult}
                  onChange={(e) => setSelResult(e.target.value as SetStageResultDto['result'])}
                >
                  <option value="PENDING">Pending</option>
                  <option value="INVITED">Invited</option>
                  <option value="ATTENDED">Attended</option>
                  <option value="ADVANCED">Advanced</option>
                  <option value="NOT_ADVANCED">Not Advanced</option>
                  <option value="WITHDRAWN">Withdrawn</option>
                </SelectField>
              </FormField>
              <FormField label="Final outcome" htmlFor="sel-final">
                <SelectField
                  id="sel-final"
                  value={selFinalOutcome}
                  onChange={(e) =>
                    setSelFinalOutcome(
                      e.target.value as NonNullable<SetStageResultDto['finalOutcome']>,
                    )
                  }
                >
                  <option value="NONE">None yet</option>
                  <option value="WINNER">Winner</option>
                  <option value="RUNNER_UP">Runner-Up</option>
                  <option value="TITLE_HOLDER">Title Holder</option>
                  <option value="NOT_SELECTED">Not Selected</option>
                </SelectField>
              </FormField>
            </div>
            <FormField label="Reason code (optional)" htmlFor="sel-reason">
              <TextInput
                id="sel-reason"
                placeholder="e.g. JURY_SHORTLIST"
                value={selReasonCode}
                onChange={(e) => setSelReasonCode(e.target.value)}
              />
            </FormField>
            <FormField label="Notes (optional)" htmlFor="sel-notes">
              <TextAreaField
                id="sel-notes"
                rows={2}
                value={selNotes}
                onChange={(e) => setSelNotes(e.target.value)}
              />
            </FormField>
            <FormActions>
              <SecondaryButton type="button" onClick={() => setSelectionModalOpen(false)}>
                Cancel
              </SecondaryButton>
              <PrimaryButton type="submit" disabled={selectionMutation.isPending || !selStageId}>
                {selectionMutation.isPending ? 'Saving…' : 'Save Stage Decision'}
              </PrimaryButton>
            </FormActions>
          </form>
        )}
      </ModalDialog>

      {/* Overall Application Decision Modal */}
      <ModalDialog
        open={decisionModalOpen}
        onClose={() => setDecisionModalOpen(false)}
        title="Record Application Review Decision"
        eyebrow="OVERALL REVIEW"
        description="Marking VERIFIED requires identity verification, passed eligibility, and all 4 approved portfolio slots."
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            decisionMutation.mutate({
              outcome: decisionOutcome,
              reasonCode: decisionReason.trim() || undefined,
              notes: decisionNotes.trim() || undefined,
            });
          }}
          className="space-y-4"
        >
          <FormField label="Decision outcome" htmlFor="dec-outcome">
            <SelectField
              id="dec-outcome"
              value={decisionOutcome}
              onChange={(e) =>
                setDecisionOutcome(e.target.value as ApplicationDecisionDto['outcome'])
              }
            >
              <option value="IN_REVIEW">In Review</option>
              <option value="ACTION_REQUIRED">Action Required</option>
              {!isAppVerified && (
                <option value="VERIFIED" disabled={!readiness?.isReadyForApproval}>
                  Verified{!readiness?.isReadyForApproval ? ' (Preconditions incomplete)' : ''}
                </option>
              )}
              <option value="NOT_APPROVED">Not Approved</option>
            </SelectField>
          </FormField>
          <FormField
            label="Reason code"
            htmlFor="dec-reason"
            required={decisionOutcome === 'NOT_APPROVED'}
          >
            <TextInput
              id="dec-reason"
              placeholder={
                decisionOutcome === 'NOT_APPROVED'
                  ? 'e.g. ELIGIBILITY_MISMATCH'
                  : 'e.g. ALL_CHECKS_PASSED'
              }
              value={decisionReason}
              onChange={(e) => setDecisionReason(e.target.value)}
            />
          </FormField>
          <FormField
            label="Review notes"
            htmlFor="dec-notes"
            required={decisionOutcome === 'NOT_APPROVED' && !decisionReason.trim()}
          >
            <TextAreaField
              id="dec-notes"
              required={decisionOutcome === 'NOT_APPROVED' && !decisionReason.trim()}
              placeholder="Document review decision details for audit trail…"
              value={decisionNotes}
              onChange={(e) => setDecisionNotes(e.target.value)}
            />
          </FormField>
          <FormActions>
            <SecondaryButton type="button" onClick={() => setDecisionModalOpen(false)}>
              Cancel
            </SecondaryButton>
            {decisionOutcome === 'NOT_APPROVED' ? (
              <DangerButton
                type="submit"
                disabled={
                  decisionMutation.isPending || (!decisionReason.trim() && !decisionNotes.trim())
                }
              >
                {decisionMutation.isPending ? 'Recording…' : 'Confirm Not Approved'}
              </DangerButton>
            ) : (
              <PrimaryButton
                type="submit"
                disabled={
                  decisionMutation.isPending ||
                  (decisionOutcome === 'VERIFIED' && !readiness?.isReadyForApproval)
                }
              >
                {decisionMutation.isPending ? 'Recording…' : 'Submit Decision'}
              </PrimaryButton>
            )}
          </FormActions>
        </form>
      </ModalDialog>

      {/* Direct Contestant Push / Email Modal */}
      <ModalDialog
        open={messageModalOpen}
        onClose={() => setMessageModalOpen(false)}
        title="Send Push Notification / Email"
        eyebrow="DIRECT CONTESTANT MESSAGE"
        description={
          app
            ? `Send a direct update to ${app.fullName || 'this contestant'}${
                app.ownerContact?.email
                  ? ` (${app.ownerContact.email})`
                  : ' (no email on file — push only)'
              }.`
            : undefined
        }
      >
        <form
          onSubmit={(e) => {
            e.preventDefault();
            sendMessageMutation.mutate();
          }}
          className="space-y-4"
        >
          <div className="space-y-2">
            <span className="block text-xs font-semibold text-[var(--ink)]">
              Delivery channels
            </span>
            <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
              <label className="flex cursor-pointer items-center gap-2.5 rounded-xl border border-[var(--line)] bg-[#FAF7F2] px-3 py-2.5 text-xs">
                <input
                  type="checkbox"
                  checked={msgSendPush}
                  onChange={(e) => setMsgSendPush(e.target.checked)}
                  className="h-4 w-4 accent-[#6E4D9C]"
                />
                <span className="font-medium text-[var(--ink)]">
                  Push notification (App &amp; Inbox)
                </span>
              </label>
              <label
                className={`flex items-center gap-2.5 rounded-xl border border-[var(--line)] px-3 py-2.5 text-xs ${
                  app?.ownerContact?.email
                    ? 'cursor-pointer bg-[#FAF7F2]'
                    : 'cursor-not-allowed bg-[#F5F2F7] opacity-70'
                }`}
              >
                <input
                  type="checkbox"
                  checked={msgSendEmail && Boolean(app?.ownerContact?.email)}
                  disabled={!app?.ownerContact?.email}
                  onChange={(e) => setMsgSendEmail(e.target.checked)}
                  className="h-4 w-4 accent-[#6E4D9C]"
                />
                <span className="font-medium text-[var(--ink)]">
                  {app?.ownerContact?.email ? 'Email (SMTP)' : 'Email (No email on file)'}
                </span>
              </label>
            </div>
          </div>

          <FormField label="Subject / Notification Title" htmlFor="direct-msg-title" required>
            <TextInput
              id="direct-msg-title"
              required
              minLength={3}
              maxLength={120}
              placeholder="e.g. Audition Reporting Reminder"
              value={msgTitle}
              onChange={(e) => setMsgTitle(e.target.value)}
            />
          </FormField>

          <FormField label="Message" htmlFor="direct-msg-body" required>
            <TextAreaField
              id="direct-msg-body"
              required
              minLength={5}
              maxLength={1500}
              placeholder="Write the update you want to send to this contestant…"
              value={msgBody}
              onChange={(e) => setMsgBody(e.target.value)}
            />
          </FormField>

          <FormActions>
            <SecondaryButton type="button" onClick={() => setMessageModalOpen(false)}>
              Cancel
            </SecondaryButton>
            <PrimaryButton
              type="submit"
              disabled={
                sendMessageMutation.isPending ||
                (!msgSendPush && !(msgSendEmail && Boolean(app?.ownerContact?.email))) ||
                msgTitle.trim().length < 3 ||
                msgBody.trim().length < 5
              }
            >
              <Send className="h-3.5 w-3.5" />
              {sendMessageMutation.isPending ? 'Sending…' : 'Send Now'}
            </PrimaryButton>
          </FormActions>
        </form>
      </ModalDialog>

      {selectedEditionId && app && (
        <>
          <HelpCentrePortfolioUploadModal
            open={Boolean(uploadSlotModal)}
            onClose={() => setUploadSlotModal(null)}
            editionId={selectedEditionId}
            applicationId={app.id}
            slot={uploadSlotModal}
            onCompleted={invalidateProfileQueries}
          />
          <HelpCentreKycUploadModal
            open={kycUploadOpen}
            onClose={() => setKycUploadOpen(false)}
            editionId={selectedEditionId}
            userId={app.ownerUserId}
            applicationId={app.id}
            onCompleted={invalidateProfileQueries}
          />
          <HelpCentreSubmitModal
            open={submitAssistOpen}
            onClose={() => setSubmitAssistOpen(false)}
            editionId={selectedEditionId}
            applicationId={app.id}
            onCompleted={invalidateProfileQueries}
          />
        </>
      )}
    </OrganizerAppShell>
  );
}
