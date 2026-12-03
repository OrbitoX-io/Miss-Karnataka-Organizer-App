import type { components } from '@mk/api-contracts';

export type ApiSchemas = components['schemas'];

export type AdminDashboardData = ApiSchemas['AdminDashboardData'];
export type PaginatedApplicationsData = ApiSchemas['PaginatedApplicationsData'];
export type ApplicationListItem = PaginatedApplicationsData['items'][number];
export type PaginatedAuditLogsData = ApiSchemas['PaginatedAuditLogsData'];
export type AuditLogItem = PaginatedAuditLogsData['items'][number];
export type AdminMfaEnrollData = ApiSchemas['AdminMfaEnrollData'];
export type AdminStepUpData = ApiSchemas['AdminStepUpData'];

export type CreateEventDto = ApiSchemas['CreateEventDto'];
export type UpdateEventDto = ApiSchemas['UpdateEventDto'];
export type PublicationActionDto = ApiSchemas['PublicationActionDto'];
export type CreateEligibilityVersionDto = ApiSchemas['CreateEligibilityVersionDto'];
export type CreateFeeVersionDto = ApiSchemas['CreateFeeVersionDto'];
export type AssignReviewerDto = ApiSchemas['AssignReviewerDto'];
export type PortfolioDecisionDto = ApiSchemas['PortfolioDecisionDto'];
export type IdentityAccessDto = ApiSchemas['IdentityAccessDto'];
export type IdentityVerificationDto = ApiSchemas['IdentityVerificationDto'];
export type ApplicationDecisionDto = ApiSchemas['ApplicationDecisionDto'];
export type CreateSelectionStageDto = ApiSchemas['CreateSelectionStageDto'];
export type SetStageResultDto = ApiSchemas['SetStageResultDto'];
export type InitiateRefundDto = ApiSchemas['InitiateRefundDto'];
export type CreateSponsorTierDto = ApiSchemas['CreateSponsorTierDto'];
export type CreateSponsorDto = ApiSchemas['CreateSponsorDto'];
export type PublishToggleDto = ApiSchemas['PublishToggleDto'];
export type UpdateLeadDto = ApiSchemas['UpdateLeadDto'];
export type CreateScheduleDto = ApiSchemas['CreateScheduleDto'];
export type UpsertContentDto = ApiSchemas['UpsertContentDto'];
export type UpsertBroadcastDto = ApiSchemas['UpsertBroadcastDto'];
export type CreateCampaignDto = ApiSchemas['CreateCampaignDto'];
export type CreateExportDto = ApiSchemas['CreateExportDto'];
export type AssignStaffDto = ApiSchemas['AssignStaffDto'];
export type UpdateStaffDto = ApiSchemas['UpdateStaffDto'];
export type PrivacyActionDto = ApiSchemas['PrivacyActionDto'];
export type UpdateMeDto = ApiSchemas['UpdateMeDto'];

export type EditionState = PublicationActionDto['targetState'];
export type ApplicationState =
  | 'DRAFT'
  | 'ELIGIBILITY_REVIEW_REQUIRED'
  | 'PAYMENT_REQUIRED'
  | 'SUBMITTED'
  | 'WITHDRAWAL_REQUESTED'
  | 'WITHDRAWN';
export type ApplicationReviewState =
  | 'NOT_STARTED'
  | 'IN_REVIEW'
  | 'ACTION_REQUIRED'
  | 'RESUBMITTED'
  | 'VERIFIED'
  | 'NOT_APPROVED';
export type IdentityVerificationState =
  | 'NOT_STARTED'
  | 'PENDING_REVIEW'
  | 'VERIFIED'
  | 'REUPLOAD_REQUESTED'
  | 'REJECTED';
export type AssetSlot =
  | 'CLOSE_UP'
  | 'MID_LENGTH'
  | 'FULL_LENGTH'
  | 'NO_MAKEUP'
  | 'IDENTITY_DOCUMENT';
export type PaymentState =
  | 'NOT_STARTED'
  | 'ORDER_CREATED'
  | 'PENDING'
  | 'AUTHORIZED'
  | 'CAPTURED'
  | 'FAILED'
  | 'REFUND_PENDING'
  | 'PARTIALLY_REFUNDED'
  | 'REFUNDED'
  | 'EXCEPTION';

export interface MeProfile {
  id: string;
  externalAuthProvider: 'FIREBASE' | 'CUSTOM';
  displayName: string | null;
  phoneNumber: string | null;
  phoneVerified: boolean;
  email: string | null;
  emailVerified: boolean;
  accountState: 'ACTIVE' | 'DISABLED' | 'DELETION_PENDING';
  createdAt: string;
  updatedAt: string;
  consents: Array<{
    consentType: string;
    policyVersion: string;
    granted: boolean;
    recordedAt: string;
  }>;
}

export interface PageantEdition {
  id: string;
  title: string;
  editionLabel: string;
  publicSlug: string;
  state: EditionState;
  timezone: string;
  registrationOpensAt: string | null;
  registrationClosesAt: string | null;
  activeEligibilityVersionId: string | null;
  activeFeeVersionId: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface EligibilityRulesRecord {
  id: string;
  eventId: string;
  versionNumber: number;
  ageMinYears: number;
  ageMaxYears: number;
  ageCutoffDate: string;
  minHeightCm: number;
  nationalityCategories: string[];
  maritalStatusRule: string;
  karnatakaRule: string;
  requiredDeclarations: string[];
  requiredDocumentTypes: string[];
  rulesTextVersion: string;
  publishedAt: string | null;
}

export interface DistrictItem {
  id: string;
  code: string;
  name: string;
  isKarnataka: boolean;
}

export interface ApplicationAssetSummary {
  id: string;
  slot: AssetSlot;
  state: string;
  reviewState: string;
  reviewFeedback: string | null;
  updatedAt: string;
}

export interface ApplicationReviewRecord {
  id: string;
  applicationId: string;
  reviewerId: string;
  scope: string;
  targetAssetId: string | null;
  outcome: string;
  reasonCode: string | null;
  notes: string | null;
  createdAt: string;
}

export interface ReviewAssignmentRecord {
  id: string;
  eventId: string;
  applicationId: string;
  assigneeUserId: string;
  assignmentType: 'PORTFOLIO_REVIEW' | 'IDENTITY_VERIFICATION';
  assignedById: string;
  assignedAt: string;
  active: boolean;
  application?: {
    id: string;
    contestantCode: string | null;
    fullName: string | null;
    reviewState: string;
    identityVerificationState: string;
    submittedAt: string | null;
  };
}

export interface AdminApplicationDetail {
  id: string;
  eventId: string;
  ownerUserId: string;
  contestantCode: string | null;
  fullName: string | null;
  preferredDisplayName: string | null;
  dateOfBirth: string | null;
  heightCm: number | null;
  instagramHandle: string | null;
  applicationState: ApplicationState;
  eligibilityState: string;
  identityVerificationState: IdentityVerificationState;
  reviewState: ApplicationReviewState;
  currentSelectionStageId: string | null;
  currentSelectionResult: string | null;
  finalOutcome: string | null;
  outsideKarnatakaNote: string | null;
  legalHold: boolean;
  legalHoldReason: string | null;
  submittedAt: string | null;
  createdAt: string;
  updatedAt: string;
  birthDistrict: { id: string; code: string; name: string } | null;
  nativeDistrict: { id: string; code: string; name: string } | null;
  currentDistrict: { id: string; code: string; name: string } | null;
  assets: ApplicationAssetSummary[];
  reviews: ApplicationReviewRecord[];
  reviewAssignments: ReviewAssignmentRecord[];
}

export interface AssetVersionRecord {
  id: string;
  versionNumber: number;
  detectedMimeType: string;
  sizeBytes: number;
  sha256: string;
  validationState: string;
  uploadedAt: string;
  validatedAt: string | null;
}

export interface SelectionStageRecord {
  id: string;
  eventId: string;
  code: string;
  name: string;
  displayOrder: number;
  isFinalStage: boolean;
  createdAt: string;
}

export interface PaymentRefundRecord {
  id: string;
  paymentOrderId: string;
  amountPaise: number;
  reason: string;
  state: 'REQUESTED' | 'APPROVED' | 'REJECTED' | 'PROCESSING' | 'PROCESSED' | 'FAILED';
  providerRefundId: string | null;
  initiatedByUserId: string;
  approvedByUserId: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface PaymentOrderRecord {
  id: string;
  eventId: string;
  applicationId: string;
  ownerUserId: string;
  provider: 'RAZORPAY';
  providerOrderId: string;
  providerPaymentId: string | null;
  amountPaise: number;
  refundedAmountPaise: number;
  currency: string;
  state: PaymentState;
  capturedAt: string | null;
  createdAt: string;
  updatedAt: string;
  receipt: {
    id: string;
    receiptNumber: string;
    storageKey: string;
    generatedAt: string | null;
  } | null;
  refunds?: PaymentRefundRecord[];
}

export interface SponsorRecord {
  id: string;
  eventId: string;
  tierId: string;
  brandName: string;
  description: string | null;
  websiteUrl: string | null;
  instagramUrl: string | null;
  displayOrder: number;
  published: boolean;
  startsAt: string | null;
  endsAt: string | null;
  createdAt: string;
  tier?: {
    id: string;
    name: string;
    displayOrder: number;
  };
}

export interface PartnerInquiryRecord {
  id: string;
  eventId: string | null;
  organizationName: string;
  contactPerson: string;
  email: string;
  phone: string;
  desiredTier: string | null;
  message: string;
  state: 'NEW' | 'CONTACTED' | 'QUALIFIED' | 'PROPOSAL_SENT' | 'WON' | 'LOST' | 'CLOSED';
  internalNotes: string | null;
  ownerStaffUserId: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface EventScheduleRecord {
  id: string;
  eventId: string;
  title: string;
  description: string | null;
  scheduleType: string;
  startsAt: string;
  endsAt: string;
  venueDetails: string | null;
  published: boolean;
  createdAt: string;
}

export interface BroadcastRecord {
  id: string;
  eventId: string;
  title: string;
  youtubeVideoId: string;
  state: 'DRAFT' | 'SCHEDULED' | 'LIVE' | 'ENDED' | 'REPLAY_AVAILABLE';
  plannedStartAt: string | null;
  updatedAt: string;
}

export interface NotificationCampaignRecord {
  id: string;
  eventId: string;
  title: string;
  body: string;
  audienceSpecJson: {
    segment: 'ALL_APPLICANTS' | 'SUBMITTED_APPLICANTS' | 'ACTION_REQUIRED' | 'STAGE_RESULT';
    stageId?: string;
    stageResult?: 'INVITED' | 'ADVANCED';
  };
  state: string;
  resolvedCount: number | null;
  draftedByUserId: string;
  approvedByUserId: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface ExportJobRecord {
  id: string;
  eventId: string;
  requestedById: string;
  exportType: 'APPLICATIONS_CSV' | 'PAYMENTS_CSV';
  state: 'PENDING' | 'PROCESSING' | 'COMPLETED' | 'FAILED' | 'EXPIRED';
  storageKey: string | null;
  expiresAt: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface StaffAssignmentRecord {
  id: string;
  userId: string;
  roleId: string;
  scopeType: 'PLATFORM' | 'EVENT';
  eventId: string | null;
  active: boolean;
  createdAt: string;
  role: {
    code: string;
    name: string;
  };
  user: {
    id: string;
    displayName: string | null;
    email: string | null;
    adminProfile: {
      staffEmail: string;
      active: boolean;
    } | null;
  };
}

export interface PrivacyRequestRecord {
  id: string;
  userId: string;
  requestType: 'ACCESS' | 'CORRECTION' | 'DELETION';
  reason: string | null;
  state: 'SUBMITTED' | 'IN_REVIEW' | 'APPROVED' | 'COMPLETED' | 'REJECTED';
  handledByUserId: string | null;
  resolutionNotes: string | null;
  createdAt: string;
  updatedAt: string;
}
