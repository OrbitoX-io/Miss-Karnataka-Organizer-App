import { apiFetch, apiUploadBinary } from './api/api-client';
import type {
  AdminApplicationDetail,
  AssetSlot,
  OwnerTelemetrySummary,
} from './api/types';

export interface HelpCentreContestantItem {
  userId: string;
  displayName: string | null;
  email: string | null;
  phoneNumber: string | null;
  createdAt: string;
  telemetry: OwnerTelemetrySummary;
  profileKyc: {
    kycStatus: string;
    kycLabel: string;
    documentType: string | null;
    maskedIdNumber: string | null;
  };
  application: {
    id: string;
    contestantCode: string | null;
    fullName: string | null;
    applicationState: string;
    eligibilityState: string;
    reviewState: string;
    kycStatus: string;
    kycLabel: string;
    uploadedPortfolioCount: number;
    profileComplete: boolean;
    updatedAt: string;
  } | null;
}

export interface StartHelpCentreApplicationDto {
  dateOfBirth: string;
  heightCm: number;
  nationalityCategory?: string;
  maritalStatus?: string;
  karnatakaConnection?: 'BIRTH' | 'NATIVE' | 'RESIDENCE' | 'DOMICILE_EVIDENCE' | 'NONE';
  declarations: string[];
  reason: string;
}

export interface UpdateHelpCentreProfileDto {
  accountDisplayName?: string;
  fullName?: string;
  preferredDisplayName?: string | null;
  dateOfBirth?: string;
  heightCm?: number | null;
  instagramHandle?: string | null;
  birthDistrictId?: string | null;
  nativeDistrictId?: string | null;
  currentDistrictId?: string | null;
  outsideKarnatakaNote?: string | null;
  eligibilityState?: 'PASSED' | 'FAILED';
  emergencyContactName?: string | null;
  emergencyContactPhone?: string | null;
  acceptedDeclarations?: string[];
  reason: string;
  expectedUpdatedAt?: string;
}

export type HelpCentreIdentityDocType =
  | 'AADHAAR'
  | 'PASSPORT'
  | 'VOTER_ID'
  | 'DRIVING_LICENSE';

export const helpCentreService = {
  searchContestants: (eventId: string, search?: string, limit = 25) => {
    const qs = new URLSearchParams();
    if (search?.trim()) qs.set('search', search.trim());
    if (limit) qs.set('limit', String(limit));
    const query = qs.toString();
    return apiFetch<{ items: HelpCentreContestantItem[] }>(
      `/admin/events/${eventId}/help-centre/contestants${query ? `?${query}` : ''}`,
    );
  },

  startOrResumeApplication: (
    eventId: string,
    userId: string,
    dto: StartHelpCentreApplicationDto,
  ) =>
    apiFetch<AdminApplicationDetail>(
      `/admin/events/${eventId}/help-centre/contestants/${userId}/application`,
      { method: 'POST', body: dto },
    ),

  updateProfileAndDeclarations: (
    eventId: string,
    applicationId: string,
    dto: UpdateHelpCentreProfileDto,
  ) =>
    apiFetch<AdminApplicationDetail>(
      `/admin/events/${eventId}/help-centre/applications/${applicationId}/profile`,
      { method: 'PATCH', body: dto },
    ),

  async uploadPortfolioPhoto(params: {
    eventId: string;
    applicationId: string;
    slot: Exclude<AssetSlot, 'IDENTITY_DOCUMENT'>;
    file: File;
    reason: string;
  }) {
    const declaredMimeType =
      params.file.type === 'image/jpg' ? 'image/jpeg' : params.file.type;
    if (declaredMimeType !== 'image/jpeg' && declaredMimeType !== 'image/png') {
      throw new Error('Portfolio photos must be JPEG or PNG images.');
    }
    if (params.file.size < 1 || params.file.size > 15 * 1024 * 1024) {
      throw new Error('Image must be 15 MB or smaller.');
    }

    const session = await apiFetch<{
      sessionId: string;
      slot: string;
      state: string;
    }>(
      `/admin/events/${params.eventId}/help-centre/applications/${params.applicationId}/assets/upload-sessions`,
      {
        method: 'POST',
        body: {
          slot: params.slot,
          declaredMimeType,
          expectedBytes: params.file.size,
        },
      },
    );

    await apiUploadBinary<{ sessionId: string; state: string }>(
      `/admin/events/${params.eventId}/help-centre/media-upload-sessions/${session.sessionId}/content`,
      params.file,
    );

    return apiFetch<{ assetId: string; state: string }>(
      `/admin/events/${params.eventId}/help-centre/media-upload-sessions/${session.sessionId}/complete`,
      {
        method: 'POST',
        body: { reason: params.reason.trim() },
      },
    );
  },

  async uploadAndSaveIdentityDocument(params: {
    eventId: string;
    userId: string;
    applicationId?: string;
    documentType: HelpCentreIdentityDocType;
    idNumber: string;
    frontFile: File;
    backFile?: File | null;
    reason: string;
  }) {
    const normalizeMime = (file: File): 'image/jpeg' | 'image/png' | 'application/pdf' => {
      const mime = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
      if (mime !== 'image/jpeg' && mime !== 'image/png' && mime !== 'application/pdf') {
        throw new Error('Government ID files must be JPEG, PNG, or PDF.');
      }
      if (file.size < 1 || file.size > 10 * 1024 * 1024) {
        throw new Error('Government ID file must be 10 MB or smaller.');
      }
      return mime;
    };

    const uploadSide = async (side: 'FRONT' | 'BACK', file: File) => {
      const declaredMimeType = normalizeMime(file);
      const session = await apiFetch<{ sessionId: string }>(
        `/admin/events/${params.eventId}/help-centre/contestants/${params.userId}/identity/upload-sessions`,
        {
          method: 'POST',
          body: {
            side,
            declaredMimeType,
            expectedBytes: file.size,
          },
        },
      );
      await apiUploadBinary<{ sessionId: string }>(
        `/admin/events/${params.eventId}/help-centre/identity-upload-sessions/${session.sessionId}/content`,
        file,
      );
      return session.sessionId;
    };

    const frontUploadSessionId = await uploadSide('FRONT', params.frontFile);
    const backUploadSessionId = params.backFile
      ? await uploadSide('BACK', params.backFile)
      : undefined;

    return apiFetch<{ profile: unknown; attachedToApplication: boolean }>(
      `/admin/events/${params.eventId}/help-centre/contestants/${params.userId}/identity/versions`,
      {
        method: 'POST',
        body: {
          documentType: params.documentType,
          idNumber: params.idNumber.trim(),
          frontUploadSessionId,
          ...(backUploadSessionId ? { backUploadSessionId } : {}),
          ...(params.applicationId ? { applicationId: params.applicationId } : {}),
          reason: params.reason.trim(),
        },
      },
    );
  },

  submitApplicationForContestant: (
    eventId: string,
    applicationId: string,
    reason: string,
  ) =>
    apiFetch<AdminApplicationDetail>(
      `/admin/events/${eventId}/help-centre/applications/${applicationId}/submit`,
      {
        method: 'POST',
        body: { reason: reason.trim() },
      },
    ),
};
