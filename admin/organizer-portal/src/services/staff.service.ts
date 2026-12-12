import { apiFetch } from './api/api-client';
import type { AssignStaffDto, StaffAssignmentRecord, UpdateStaffDto } from './api/types';

export const staffService = {
  listStaff: (eventId: string) =>
    apiFetch<StaffAssignmentRecord[]>(`/admin/events/${eventId}/staff`),
  assignStaff: (eventId: string, dto: AssignStaffDto) =>
    apiFetch<StaffAssignmentRecord>(`/admin/events/${eventId}/staff`, {
      method: 'POST',
      body: dto,
    }),
  updateStaff: (eventId: string, userId: string, dto: UpdateStaffDto) =>
    apiFetch<{ updatedCount: number; active: boolean }>(
      `/admin/events/${eventId}/staff/${userId}`,
      { method: 'PATCH', body: dto },
    ),
};
