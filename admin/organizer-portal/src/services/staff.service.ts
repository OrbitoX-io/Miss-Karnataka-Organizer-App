import { apiFetch } from './api/api-client';
import type { AssignStaffDto, StaffAssignmentRecord, UpdateStaffDto } from './api/types';

export const staffService = {
  listStaff: (eventId: string) =>
    apiFetch<StaffAssignmentRecord[]>(`/admin/events/${eventId}/staff`),
  assignStaff: (eventId: string, dto: AssignStaffDto, stepUpToken: string) =>
    apiFetch<StaffAssignmentRecord>(`/admin/events/${eventId}/staff`, {
      method: 'POST',
      stepUpToken,
      body: dto
    }),
  updateStaff: (
    eventId: string,
    userId: string,
    dto: UpdateStaffDto,
    stepUpToken: string
  ) =>
    apiFetch<{ updatedCount: number; active: boolean }>(
      `/admin/events/${eventId}/staff/${userId}`,
      { method: 'PATCH', stepUpToken, body: dto }
    ),
  resetStaffMfa: (
    eventId: string,
    userId: string,
    reason: string,
    stepUpToken: string
  ) =>
    apiFetch<{ revokedFactors: number }>(
      `/admin/events/${eventId}/staff/${userId}/mfa-reset`,
      { method: 'POST', stepUpToken, body: { active: true, reason } }
    )
};
