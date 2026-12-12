import { apiFetch } from './api/api-client';
import type { AdminSessionData, MeProfile, UpdateMeDto } from './api/types';

export const authService = {
  getSession: (establish = false) =>
    apiFetch<AdminSessionData>(
      establish ? '/admin/auth/session?establish=true' : '/admin/auth/session',
    ),
  getMe: () => apiFetch<MeProfile>('/me'),
  updateMe: (dto: UpdateMeDto) => apiFetch<MeProfile>('/me', { method: 'PATCH', body: dto }),
  logoutSession: () =>
    apiFetch<{ loggedOut: boolean }>('/admin/auth/session/logout', {
      method: 'POST',
    }),
};
