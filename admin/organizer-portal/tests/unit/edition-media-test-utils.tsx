import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, render } from '@testing-library/react';
import { vi } from 'vitest';
import { AuthProvider, useAuth } from '../../src/providers/auth-provider';
import { EditionProvider } from '../../src/providers/edition-provider';
import { ToastProvider } from '../../src/providers/toast-provider';
import { authService } from '../../src/services/auth.service';
import { editionsService } from '../../src/services/editions.service';
import { eventsService } from '../../src/services/events.service';
import { selectionService } from '../../src/services/selection.service';
import { systemHealthService } from '../../src/services/system-health.service';
import type { AdminSessionData, MeProfile, PageantEdition } from '../../src/services/api/types';

export const EDITION: PageantEdition = {
  id: 'edition-media-test',
  title: 'Miss Karnataka 2028',
  editionLabel: '2028 Edition',
  publicSlug: 'miss-karnataka-2028',
  logoAssetId: 'existing-logo-id',
  coverAssetId: null,
  heroAssetId: null,
  state: 'DRAFT',
  timezone: 'Asia/Kolkata',
  registrationOpensAt: null,
  registrationClosesAt: null,
  activeEligibilityVersionId: null,
  activeFeeVersionId: null,
  selectionStageCount: 0,
  publishedScheduleCount: 0,
  createdAt: '2027-01-01T00:00:00.000Z',
  updatedAt: '2027-01-01T00:00:00.000Z',
};

function buildSession(): AdminSessionData {
  return {
    user: {
      id: 'media-admin',
      displayName: 'Media Admin',
      email: 'admin@misskarnataka.in',
      phoneNumber: null,
      accountState: 'ACTIVE',
    },
    admin: {
      active: true,
      staffEmail: 'admin@misskarnataka.in',
      mfaEnforced: false,
      hasVerifiedMfa: false,
      lastLoginAt: null,
      stepUpRequiredForSensitiveActions: false,
    },
    platformCapabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'EVENT_CREATE',
      'EVENT_CONFIGURE',
      'SELECTION_READ',
      'SCHEDULE_MANAGE',
    ],
    eventCapabilities: {},
    assignedRoles: [
      {
        assignmentId: 'media-admin-role',
        scopeType: 'PLATFORM',
        eventId: null,
        roleCode: 'SUPER_ADMIN',
        roleName: 'Super Administrator',
      },
    ],
    restrictions: [],
  };
}

function buildMe(): MeProfile {
  return {
    id: 'media-admin',
    externalAuthProvider: 'FIREBASE',
    displayName: 'Media Admin',
    phoneNumber: null,
    phoneVerified: false,
    email: 'admin@misskarnataka.in',
    emailVerified: true,
    accountState: 'ACTIVE',
    createdAt: '2027-01-01T00:00:00.000Z',
    updatedAt: '2027-01-01T00:00:00.000Z',
    consents: [],
  };
}

export function mockEditionServices(edition: PageantEdition = EDITION) {
  vi.spyOn(authService, 'getSession').mockResolvedValue(buildSession());
  vi.spyOn(authService, 'getMe').mockResolvedValue(buildMe());
  vi.spyOn(editionsService, 'listEvents').mockResolvedValue([edition]);
  vi.spyOn(editionsService, 'getPublishedEligibilityRules').mockResolvedValue(null);
  vi.spyOn(editionsService, 'listEligibilityVersions').mockResolvedValue({
    eventId: edition.id,
    activeEligibilityVersionId: null,
    items: [],
  });
  vi.spyOn(editionsService, 'listFeeVersions').mockResolvedValue({
    eventId: edition.id,
    activeFeeVersionId: null,
    items: [],
  });
  vi.spyOn(editionsService, 'getEditionMediaPreview').mockResolvedValue({
    blob: new Blob(['preview'], { type: 'image/png' }),
  });
  vi.spyOn(eventsService, 'listSchedules').mockResolvedValue({
    timezone: 'Asia/Kolkata',
    items: [],
    nextCursor: null,
  });
  vi.spyOn(selectionService, 'listStages').mockResolvedValue([]);
  vi.spyOn(systemHealthService, 'getReadiness').mockResolvedValue({
    status: 'ok',
    service: 'api',
    timestamp: new Date().toISOString(),
    checks: { postgres: 'ok', redis: 'ok', worker: 'ok' },
  });
}

export async function renderWorkspace(view: React.ReactNode) {
  const queryClient = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  let authRef!: ReturnType<typeof useAuth>;
  function AuthBoot() {
    authRef = useAuth();
    return null;
  }

  const result = render(
    <QueryClientProvider client={queryClient}>
      <ToastProvider>
        <AuthProvider>
          <AuthBoot />
          <EditionProvider>{view}</EditionProvider>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>,
  );
  await act(async () => {
    await authRef.signInWithBearerToken('tok-edition-media');
  });
  return result;
}
