import { apiFetch } from './api/api-client';
import type {
  AdminMfaEnrollData,
  AdminSessionData,
  AdminStepUpData,
  MeProfile,
  UpdateMeDto
} from './api/types';

export const authService = {
  getSession: (establish = false) =>
    apiFetch<AdminSessionData>(establish ? '/admin/auth/session?establish=true' : '/admin/auth/session'),
  getMe: () => apiFetch<MeProfile>('/me'),
  updateMe: (dto: UpdateMeDto) =>
    apiFetch<MeProfile>('/me', { method: 'PATCH', body: dto }),
  enrollMfa: (stepUpToken?: string) =>
    apiFetch<AdminMfaEnrollData>('/admin/auth/mfa/enroll', {
      method: 'POST',
      stepUpToken
    }),
  verifyMfaEnrollment: (totpCode: string) =>
    apiFetch<{ verified: boolean; factorId: string }>('/admin/auth/mfa/verify', {
      method: 'POST',
      body: { totpCode }
    }),
  issueStepUp: (input: { totpCode: string; scope?: string; singleUse?: boolean }) =>
    apiFetch<AdminStepUpData>('/admin/auth/step-up', {
      method: 'POST',
      body: input
    }),
  revokeStepUp: (input: { jti?: string; stepUpToken?: string }) =>
    apiFetch<{ revoked: boolean; jti: string }>('/admin/auth/step-up/revoke', {
      method: 'POST',
      stepUpToken: input.stepUpToken,
      body: input.jti ? { jti: input.jti } : {}
    }),
  logoutSession: () =>
    apiFetch<{ loggedOut: boolean }>('/admin/auth/session/logout', {
      method: 'POST'
    })
};
