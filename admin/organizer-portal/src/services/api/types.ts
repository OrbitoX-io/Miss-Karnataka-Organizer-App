import type { components, paths } from '@mk/api-contracts';
import type { Capability } from '@mk/shared-types';

export type ApiSchemas = components['schemas'];
export type ApiPaths = paths;

export type CanonicalKycStatus =
  | 'NOT_STARTED'
  | 'INCOMPLETE'
  | 'PENDING_REVIEW'
  | 'UNDER_REVIEW'
  | 'ACTION_REQUIRED'
  | 'VERIFIED'
  | 'REJECTED';

export interface DashboardKycCounts {
  notStarted: number;
  incomplete: number;
  pendingReview: number;
  underReview: number;
  actionRequired: number;
  verified: number;
  rejected: number;
}

export type AdminDashboardData = ApiSchemas['AdminDashboardData'] & {
  verifiedCount?: number;
  shortlistedCount?: number;
  actionRequiredCount?: number;
  pendingSelectionCount?: number;
  pendingRefundCount?: number;
  kycCounts?: DashboardKycCounts;
};
export interface UserDeviceTelemetry {
  id: string;
  deviceInstallId: string;
  platform: string;
  deviceBrand: string | null;
  deviceModel: string | null;
  osVersion: string | null;
  appVersion: string | null;
  deviceSummary: string | null;
  lastIpAddress: string | null;
  lastLocation: string | null;
  firstSeenAt: string;
  lastSeenAt: string;
}

export interface OwnerTelemetrySummary {
  lastSeenAt: string | null;
  lastIpAddress: string | null;
  lastLocation: string | null;
  lastPlatform: string | null;
  lastDeviceModel?: string | null;
  lastOsVersion?: string | null;
  lastAppVersion?: string | null;
  lastDeviceSummary: string | null;
  devices?: UserDeviceTelemetry[];
}

export interface ApplicationOriginTelemetry {
  appliedIpAddress: string | null;
  appliedLocation: string | null;
  appliedDeviceSummary: string | null;
  appliedDeviceJson?: Record<string, unknown> | null;
  submittedIpAddress: string | null;
  submittedLocation: string | null;
  submittedDeviceSummary: string | null;
  submittedDeviceJson?: Record<string, unknown> | null;
}

export type PaginatedApplicationsBase = ApiSchemas['PaginatedApplicationsData'];
export type ApplicationListItem = PaginatedApplicationsBase['items'][number] & {
  currentSelectionStageId?: string | null;
  currentDistrictId?: string | null;
  currentDistrict?: { id: string; code: string; name: string } | null;
  latestPaymentState?: PaymentState;
  kycStatus?: CanonicalKycStatus;
  kycLabel?: string;
  kycDisplayMessage?: string;
  ownerTelemetry?: OwnerTelemetrySummary;
  applicationOrigin?: ApplicationOriginTelemetry;
};
export type PaginatedApplicationsData = {
  items: ApplicationListItem[];
  nextCursor: string | null;
};
export type ApplicationQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/applications']['get']['parameters']['query']
>;
export type NotificationCampaignQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/notification-campaigns']['get']['parameters']['query']
>;
export type ExportJobQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/exports']['get']['parameters']['query']
>;
export type SponsorQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/sponsors']['get']['parameters']['query']
>;
export type ScheduleQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/schedules']['get']['parameters']['query']
>;
export type ApplicationTrendsQueryParams = NonNullable<
  ApiPaths['/admin/events/{eventId}/analytics/application-trends']['get']['parameters']['query']
>;

export type PaginatedAuditLogsData = ApiSchemas['PaginatedAuditLogsData'];
export type AuditLogItem = PaginatedAuditLogsData['items'][number];

export type CreateEventDto = ApiSchemas['CreateEventDto'];
export type UpdateEventDto = ApiSchemas['UpdateEventDto'];
export type CreateEditionMediaUploadSessionDto =
  ApiSchemas['CreateEditionMediaUploadSessionDto'];
export type EditionMediaSlot = CreateEditionMediaUploadSessionDto['mediaSlot'];
export type PublicationActionDto = ApiSchemas['PublicationActionDto'];
export type CreateEligibilityVersionDto = ApiSchemas['CreateEligibilityVersionDto'];
export type CreateFeeVersionDto = ApiSchemas['CreateFeeVersionDto'];
export type UpdateFeeVersionDto = ApiSchemas['UpdateFeeVersionDto'];
export type AssignReviewerDto = ApiSchemas['AssignReviewerDto'];
export type PortfolioDecisionDto = ApiSchemas['PortfolioDecisionDto'];
export type UpdateAdminApplicationDto = ApiSchemas['UpdateAdminApplicationDto'];
export type IdentityAccessDto = ApiSchemas['IdentityAccessDto'];
export type IdentityVerificationDto = ApiSchemas['IdentityVerificationDto'];
export type ApplicationDecisionDto = ApiSchemas['ApplicationDecisionDto'];
export type SendContestantNotificationDto = ApiSchemas['SendContestantNotificationDto'];
export interface SendContestantNotificationResult {
  applicationId: string;
  channels: Array<'FCM' | 'EMAIL'>;
  pushQueued: boolean;
  emailQueued: boolean;
  emailSkippedReason?: string;
}
export type CreateSelectionStageDto = ApiSchemas['CreateSelectionStageDto'];
export type SetStageResultDto = ApiSchemas['SetStageResultDto'];
export type InitiateRefundDto = ApiSchemas['InitiateRefundDto'];
export type RejectRefundDto = ApiSchemas['RejectRefundDto'];
export type CreateSponsorTierDto = ApiSchemas['CreateSponsorTierDto'];
export type CreateSponsorDto = ApiSchemas['CreateSponsorDto'];
export type UpdateSponsorDto = ApiSchemas['UpdateSponsorDto'];
export type CreateSponsorLogoUploadSessionDto = ApiSchemas['CreateSponsorLogoUploadSessionDto'];
export type PublishToggleDto = ApiSchemas['PublishToggleDto'];
export type UpdateLeadDto = ApiSchemas['UpdateLeadDto'];
export type CreateScheduleDto = ApiSchemas['CreateScheduleDto'];
export type UpdateScheduleDto = ApiSchemas['UpdateScheduleDto'];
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
  'NOT_STARTED' | 'IN_REVIEW' | 'ACTION_REQUIRED' | 'RESUBMITTED' | 'VERIFIED' | 'NOT_APPROVED';
export type IdentityVerificationState =
  | 'NOT_STARTED'
  | 'PENDING_REVIEW'
  | 'UNDER_REVIEW'
  | 'VERIFIED'
  | 'REUPLOAD_REQUESTED'
  | 'REJECTED';
export type IdentityFilterValue = IdentityVerificationState | 'INCOMPLETE';
export type AssetSlot =
  'CLOSE_UP' | 'MID_LENGTH' | 'FULL_LENGTH' | 'NO_MAKEUP' | 'IDENTITY_DOCUMENT';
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
  logoAssetId?: string | null;
  coverAssetId?: string | null;
  heroAssetId?: string | null;
  state: EditionState;
  timezone: string;
  registrationOpensAt: string | null;
  registrationClosesAt: string | null;
  supportConfigJson?: Record<string, unknown> | null;
  activeEligibilityVersionId: string | null;
  activeFeeVersionId: string | null;
  scheduleCount?: number;
  publishedScheduleCount?: number;
  selectionStageCount?: number;
  createdAt: string;
  updatedAt: string;
}

export interface AdminContentRecord {
  id: string;
  eventId: string;
  slug: string;
  contentType: string;
  title: string;
  bodyJson: Record<string, unknown>;
  published: boolean;
  publishedAt: string | null;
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
  currentVersionId?: string | null;
  currentVersionNumber?: number | null;
  hasBackSide?: boolean;
  sourceIdentityVersionId?: string | null;
  validationState?: string | null;
  validationFailureCode?: string | null;
  validationFailureMessage?: string | null;
  failureSource?: 'AUTOMATED_VALIDATION' | 'ORGANIZER_REVIEW' | null;
  updatedAt: string;
}

export interface ApplicationStatusEventRecord {
  id: string;
  dimension: string;
  fromState: string | null;
  toState: string;
  publicMessage: string | null;
  actorUserId: string | null;
  createdAt: string;
}

export interface ApplicationVerificationReadiness {
  isReadyForApproval: boolean;
  blockers: string[];
  checks: {
    notWithdrawn: boolean;
    eligibilityPassed: boolean;
    identityVerified: boolean;
    portfolioApprovedCount: number;
    portfolioTotalCount: number;
    submitted: boolean;
    profileComplete: boolean;
    declarationsAccepted: boolean;
  };
}

export interface ApplicationReviewRecord {
  id: string;
  applicationId: string;
  reviewerId: string;
  scope: string;
  targetAssetId: string | null;
  targetVersionId?: string | null;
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

export interface OwnerContactItem {
  id: string;
  type: 'PHONE' | 'EMAIL';
  value: string;
  verified: boolean;
  isPrimary: boolean;
}

export interface OwnerContactSummary {
  phoneNumber: string | null;
  phoneVerified: boolean;
  email: string | null;
  emailVerified: boolean;
  contacts?: OwnerContactItem[];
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
  statusEvents?: ApplicationStatusEventRecord[];
  currentStage?: {
    id: string;
    code: string;
    name: string;
    isFinalStage: boolean;
  } | null;
  eligibilityVersion?: {
    id: string;
    versionNumber: number;
    ageMinYears: number;
    ageMaxYears: number;
    ageCutoffDate: string;
    minHeightCm: number;
    requiredDeclarations?: string[];
  } | null;
  readiness?: ApplicationVerificationReadiness;
  kycStatus?: CanonicalKycStatus;
  kycLabel?: string;
  kycDisplayMessage?: string;
  ownerContact?: OwnerContactSummary | null;
  ownerTelemetry?: OwnerTelemetrySummary;
  applicationOrigin?: ApplicationOriginTelemetry;
  profileKyc?: {
    exists: boolean;
    verificationState: string;
    kycStatus: CanonicalKycStatus;
    kycLabel: string;
    kycDisplayMessage: string;
    currentVersionId?: string | null;
    currentVersionNumber?: number | null;
    documentType?: string | null;
    maskedIdNumber?: string | null;
    verifiedAt?: string | null;
    reviewNotes?: string | null;
    updatedAt?: string | null;
  } | null;
  privateDetails?: {
    identityProfileVersionId?: string | null;
    idDocumentType?: string | null;
    maskedIdNumber?: string | null;
    idVerifiedByUserId?: string | null;
    idVerifiedAt?: string | null;
    idVerificationNotes?: string | null;
    identityReuseConfirmedAt?: string | null;
    identityReusePolicyVersion?: string | null;
    emergencyContactName?: string | null;
    emergencyContactPhone?: string | null;
  } | null;
}

export interface AssetVersionRecord {
  id: string;
  versionNumber: number;
  detectedMimeType: string;
  sizeBytes: number;
  sha256: string;
  validationState: string;
  validationFailureCode?: string | null;
  validationFailureMessage?: string | null;
  failureSource?: 'AUTOMATED_VALIDATION' | null;
  sourceIdentityVersionId?: string | null;
  hasBackSide?: boolean;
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
  rejectedByUserId?: string | null;
  rejectedAt?: string | null;
  rejectionReason?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface AdminSessionData {
  user: {
    id: string;
    displayName: string | null;
    email: string | null;
    phoneNumber: string | null;
    accountState: string;
  };
  admin: {
    active: boolean;
    staffEmail: string | null;
    mfaEnforced: boolean;
    hasVerifiedMfa: boolean;
    lastLoginAt: string | null;
    stepUpRequiredForSensitiveActions: boolean;
    appSessionToken?: string;
  };
  platformCapabilities: Capability[];
  eventCapabilities: Record<string, Capability[]>;
  assignedRoles: Array<{
    assignmentId: string;
    scopeType: 'PLATFORM' | 'EVENT';
    eventId: string | null;
    roleCode: string;
    roleName: string;
  }>;
  restrictions: string[];
}

export interface AnalyticsOverviewData {
  eventId: string;
  timezone: string;
  totalApplications: number;
  submittedCount: number;
  verifiedCount: number;
  pendingReviewCount: number;
  pendingIdentityCount: number;
  shortlistedCount: number;
  capturedPaymentCount: number;
  grossCollectedPaise: number;
  refundedPaise: number;
  netCollectedPaise: number;
  pendingRefundCount: number;
  byApplicationState: Record<ApplicationState, number>;
  byReviewState: Record<ApplicationReviewState, number>;
  byIdentityState: Record<IdentityVerificationState, number>;
}

export interface AnalyticsTrendsData {
  eventId: string;
  timezone: string;
  from: string;
  to: string;
  totals: {
    created: number;
    submitted: number;
    verified?: number;
  };
  points: Array<{
    date: string;
    createdCount: number;
    submittedCount: number;
    verifiedCount?: number;
  }>;
}

export interface AnalyticsDistrictsData {
  eventId: string;
  totalApplications: number;
  districts: Array<{
    districtId: string | null;
    districtCode: string;
    districtName: string;
    applicationCount: number;
    submittedCount: number;
    verifiedCount: number;
  }>;
}

export interface AnalyticsPaymentSummaryData {
  eventId: string;
  currency: string;
  totalOrders: number;
  totalRefunds: number;
  capturedAmountPaise: number;
  refundedAmountPaise: number;
  netCollectedPaise: number;
  pendingRefundAmountPaise: number;
  ordersByState: Record<
    PaymentState,
    { count: number; amountPaise: number; refundedAmountPaise: number }
  >;
  refundsByState: Record<
    'REQUESTED' | 'APPROVED' | 'REJECTED' | 'PROCESSING' | 'PROCESSED' | 'FAILED',
    { count: number; amountPaise: number }
  >;
}

export interface AnalyticsSelectionData {
  eventId: string;
  unassignedStageCount: number;
  stages: Array<{
    id: string;
    code: string;
    name: string;
    displayOrder: number;
    isFinalStage: boolean;
    currentApplicationCount: number;
    totalDecisions: number;
    countsByResult: Record<
      'PENDING' | 'INVITED' | 'ATTENDED' | 'ADVANCED' | 'NOT_ADVANCED' | 'WITHDRAWN',
      number
    >;
  }>;
  finalOutcomes: Record<'NONE' | 'WINNER' | 'RUNNER_UP' | 'TITLE_HOLDER' | 'NOT_SELECTED', number>;
}

export interface EligibilityVersionItem extends EligibilityRulesRecord {
  createdAt?: string;
  publishedByUserId?: string | null;
  isActive: boolean;
}

export interface FeeVersionItem {
  id: string;
  eventId: string;
  versionNumber: number;
  baseAmountPaise: number;
  taxAmountPaise: number;
  totalAmountPaise: number;
  currency: string;
  taxTreatment: string;
  legalIssuerName: string;
  gstNumber: string | null;
  publishedAt: string | null;
  createdAt: string;
  isActive: boolean;
  paymentOrdersCount?: number;
  isEditable?: boolean;
}

export interface SponsorTierRecord {
  id: string;
  eventId: string;
  name: string;
  displayOrder: number;
  sponsorCount?: number;
}

export interface SponsorLogoAssetSummary {
  id: string;
  kind: string;
  validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  published: boolean;
  detectedMimeType: string;
  sizeBytes: number;
}

export interface SponsorLogoUploadSessionRecord {
  sessionId: string;
  state: string;
  publicKind: string;
  expectedBytes: number;
  expiresAt: string;
}

export interface PublicMediaAssetRecord {
  id: string;
  eventId: string;
  kind: string;
  validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  published: boolean;
  detectedMimeType: string;
  sizeBytes: number;
  createdAt: string;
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
  application?: {
    id: string;
    contestantCode: string | null;
    fullName: string | null;
  } | null;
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
  logoAssetId?: string | null;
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
  logoAsset?: SponsorLogoAssetSummary | null;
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
  subtitle: string | null;
  description: string | null;
  category: string | null;
  scheduleType: string;
  startsAt: string;
  endsAt: string;
  venueName: string | null;
  venueDetails: string | null;
  venueAddress: string | null;
  instructions: string | null;
  additionalDetails: string | null;
  registrationInfo: string | null;
  relevantLinks: Record<string, string> | null;
  bannerAssetId: string | null;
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
  channels?: Array<'FCM' | 'EMAIL'>;
  imageUrl?: string | null;
  imageAssetId?: string | null;
  audienceSpecJson: {
    segment: 'ALL_APPLICANTS' | 'SUBMITTED_APPLICANTS' | 'ACTION_REQUIRED' | 'STAGE_RESULT';
    stageId?: string;
    stageResult?: 'INVITED' | 'ADVANCED';
  };
  state: string;
  resolvedCount: number | null;
  draftedByUserId: string;
  approvedByUserId: string | null;
  scheduledFor?: string | null;
  createdAt: string;
  updatedAt: string;
  owner?: {
    id: string;
    displayName: string | null;
    staffEmail: string | null;
  } | null;
  approver?: {
    id: string;
    displayName: string | null;
    staffEmail: string | null;
  } | null;
  deliverySummary?: {
    total: number;
    pending: number;
    sent: number;
    failed: number;
  };
}

export interface QueueCountsSnapshot {
  waiting: number;
  active: number;
  delayed: number;
  completed: number;
  failed: number;
  paused: number;
}

export interface QueuedJobSummary {
  id: string;
  name: string;
  state: 'delayed' | 'failed' | 'waiting' | 'active';
  timestamp: number;
  delayMs?: number;
  processAt?: string;
  attemptsMade: number;
  failedReason?: string;
  campaignId?: string;
  eventId?: string;
  title?: string;
  to?: string;
  templateKey?: string;
}

export interface SingleQueueInspectorSnapshot {
  counts: QueueCountsSnapshot;
  delayedJobs: QueuedJobSummary[];
  failedJobs: QueuedJobSummary[];
  activeJobs: QueuedJobSummary[];
}

export interface NotificationQueuesOverview {
  redisAvailable: boolean;
  notifications: SingleQueueInspectorSnapshot;
  emailDelivery: SingleQueueInspectorSnapshot;
  outboxPending: {
    notifications: number;
    emailDelivery: number;
  };
  scheduledCampaigns: Array<{
    id: string;
    title: string;
    channels?: Array<'FCM' | 'EMAIL'>;
    imageUrl?: string | null;
    state: string;
    scheduledFor?: string | null;
    resolvedCount: number | null;
    createdAt: string;
  }>;
}

export interface ExportJobRecord {
  id: string;
  eventId: string;
  requestedById: string;
  exportType: 'APPLICATIONS_CSV' | 'PAYMENTS_CSV';
  state: 'PENDING' | 'PROCESSING' | 'COMPLETED' | 'FAILED' | 'EXPIRED';
  failureReason?: string | null;
  completedAt?: string | null;
  expiresAt: string | null;
  createdAt: string;
  authorizedForDownload?: boolean;
  requester?: {
    id: string;
    displayName: string | null;
    staffEmail: string | null;
  } | null;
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
  user?: {
    id: string;
    displayName: string | null;
    email: string | null;
  } | null;
}

export interface StageVideoChapter {
  title: string;
  startSeconds: number;
  endSeconds: number;
}

export interface StageVideoRecord {
  id: string;
  eventId: string | null;
  slug: string;
  title: string;
  published: boolean;
  sortOrder: number;
  youtubeVideoId: string;
  sourceUrl: string;
  category: string;
  instructor: string;
  durationLabel: string;
  totalSeconds: number;
  viewsLabel: string;
  description: string;
  isFeatured: boolean;
  isLiveStream: boolean;
  startAtSeconds: number;
  tags: string[];
  chapters: StageVideoChapter[];
  watchUrl: string;
  embedUrl: string;
  thumbnailUrl: string;
  updatedAt: string;
}

export interface StageVideoSummary {
  totalCount: number;
  publishedCount: number;
  draftCount: number;
  featuredVideoId: string | null;
  totalChapters: number;
  categories: string[];
}

export interface StageVideoListResponse {
  items: StageVideoRecord[];
  summary: StageVideoSummary;
}

export interface ResolvedYouTubePreview {
  youtubeVideoId: string;
  startAtSeconds: number;
  watchUrl: string;
  embedUrl: string;
  thumbnailUrl: string;
  isShortsHint: boolean;
  isLiveHint: boolean;
  resolvedFromOembed: boolean;
  suggestedTitle: string | null;
  suggestedInstructor: string | null;
  oembedThumbnailUrl: string;
}

export type CreateStageVideoDto = ApiSchemas['CreateStageVideoDto'];
export type UpdateStageVideoDto = ApiSchemas['UpdateStageVideoDto'];

export interface WinnerPhotoAsset {
  id: string;
  validationState: 'QUARANTINED' | 'VALIDATING' | 'PASSED' | 'FAILED';
  published: boolean;
  detectedMimeType: string;
  sizeBytes: number;
}

export interface WinnerRecord {
  id: string;
  eventId: string;
  title: string;
  fullName: string;
  placement: number;
  photoAssetId: string | null;
  photoAsset?: WinnerPhotoAsset | null;
  bio: string | null;
  published: boolean;
  createdAt: string;
}

export interface WinnerListResponse {
  items: WinnerRecord[];
  total: number;
  publishedCount: number;
}

export interface CreateWinnerDto {
  title: string;
  fullName: string;
  placement: number;
  bio?: string;
  photoAssetId?: string;
  published?: boolean;
}

export interface UpdateWinnerDto {
  title?: string;
  fullName?: string;
  placement?: number;
  bio?: string | null;
  photoAssetId?: string | null;
  published?: boolean;
}
