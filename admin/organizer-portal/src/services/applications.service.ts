import { apiFetch } from './api/api-client';
import type {
  AdminApplicationDetail,
  AdminDashboardData,
  ApplicationDecisionDto,
  ApplicationQueryParams,
  AssignReviewerDto,
  PaginatedApplicationsData,
  ReviewAssignmentRecord,
  SendContestantNotificationDto,
  SendContestantNotificationResult,
  UpdateAdminApplicationDto,
} from './api/types';

export type ListApplicationsParams = ApplicationQueryParams;

export const applicationsService = {
  getDashboard: (eventId: string) =>
    apiFetch<AdminDashboardData>(`/admin/events/${eventId}/dashboard`),
  listApplications: (eventId: string, params: ListApplicationsParams = {}) => {
    const qs = new URLSearchParams();
    if (params.applicationState) qs.set('applicationState', params.applicationState);
    if (params.reviewState) qs.set('reviewState', params.reviewState);
    if (params.districtId) qs.set('districtId', params.districtId);
    if (params.paymentState) qs.set('paymentState', params.paymentState);
    if (params.identityVerificationState) {
      qs.set('identityVerificationState', params.identityVerificationState);
    }
    if (params.selectionStageId) qs.set('selectionStageId', params.selectionStageId);
    if (params.createdFrom) qs.set('createdFrom', params.createdFrom);
    if (params.createdTo) qs.set('createdTo', params.createdTo);
    if (params.search?.trim()) qs.set('search', params.search.trim());
    if (params.cursor) qs.set('cursor', params.cursor);
    if (params.limit) qs.set('limit', String(params.limit));
    const query = qs.toString();
    return apiFetch<PaginatedApplicationsData>(
      `/admin/events/${eventId}/applications${query ? `?${query}` : ''}`,
    );
  },
  getApplicationDetail: (eventId: string, applicationId: string) =>
    apiFetch<AdminApplicationDetail>(`/admin/events/${eventId}/applications/${applicationId}`),
  updateApplicationDetails: (
    eventId: string,
    applicationId: string,
    dto: UpdateAdminApplicationDto,
  ) =>
    apiFetch<AdminApplicationDetail>(`/admin/events/${eventId}/applications/${applicationId}`, {
      method: 'PATCH',
      body: dto,
    }),
  assignReviewer: (eventId: string, applicationId: string, dto: AssignReviewerDto) =>
    apiFetch<ReviewAssignmentRecord>(
      `/admin/events/${eventId}/applications/${applicationId}/assignments`,
      { method: 'POST', body: dto },
    ),
  decideApplicationReview: (eventId: string, applicationId: string, dto: ApplicationDecisionDto) =>
    apiFetch<AdminApplicationDetail>(
      `/admin/events/${eventId}/applications/${applicationId}/review-decisions`,
      { method: 'POST', body: dto },
    ),
  sendNotification: (
    eventId: string,
    applicationId: string,
    dto: SendContestantNotificationDto,
  ) =>
    apiFetch<SendContestantNotificationResult>(
      `/admin/events/${eventId}/applications/${applicationId}/notifications`,
      { method: 'POST', body: dto },
    ),
};
