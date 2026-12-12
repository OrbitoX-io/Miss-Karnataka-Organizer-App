import { test, expect, type Page } from '@playwright/test';
import * as fs from 'node:fs';
import * as path from 'node:path';

const SCREENSHOT_DIR =
  '/Users/apple/.gemini/antigravity/brain/b7b1013a-1a53-45ed-a03c-c0020be6b554/screenshots';

const EVENT_ID = '11111111-1111-4111-8111-111111111111';
const APP_ID = '22222222-2222-4222-8222-222222222222';
const USER_ID = '33333333-3333-4333-8333-333333333333';
const OTHER_USER_ID = '44444444-4444-4444-8444-444444444444';
const STAGE_ID = '55555555-5555-4555-8555-555555555555';
const PAYMENT_ID = '66666666-6666-4666-8666-666666666666';
const REFUND_OTHER_ID = '77777777-7777-4777-8777-777777777777';
const REFUND_SELF_ID = '88888888-8888-4888-8888-888888888888';

// 1x1 tiny PNG buffer for secure media stream verification
const TINY_PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  'base64',
);

function envelope(data: unknown) {
  return JSON.stringify({
    data,
    meta: { requestId: 'req_test_01', servedAt: '2027-01-10T09:00:00.000Z' },
  });
}

async function setupApiMocks(page: Page) {
  let slotDecisionCalled = false;
  let identityAccessCalled = false;

  await page.route('**/health/ready', async (route) => {
    return route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({
        status: 'ok',
        service: 'mk-api',
        timestamp: '2027-01-10T09:00:00.000Z',
        checks: {
          postgres: 'ok',
          redis: 'ok',
          worker: 'ok',
          workerLastBeatAt: '2027-01-10T09:00:00.000Z',
        },
      }),
    });
  });

  await page.route('**/api/v1/**', async (route) => {
    const req = route.request();
    const url = new URL(req.url());
    const p = url.pathname.replace(/^\/api\/v1/, '');
    const method = req.method();

    if (p === '/admin/auth/session') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          user: {
            id: USER_ID,
            displayName: 'Priya Nair',
            email: 'priya@misskarnataka.in',
            phoneNumber: '+919800000001',
            accountState: 'ACTIVE',
          },
          admin: {
            active: true,
            staffEmail: 'priya@misskarnataka.in',
            mfaEnforced: false,
            hasVerifiedMfa: false,
            lastLoginAt: '2027-01-10T09:00:00.000Z',
            stepUpRequiredForSensitiveActions: false,
          },
          platformCapabilities: [
            'DASHBOARD_READ',
            'EVENT_READ',
            'EVENT_CREATE',
            'EVENT_CONFIGURE',
            'EVENT_PUBLISH',
            'APPLICATION_READ',
            'APPLICATION_DECIDE',
            'REVIEW_QUEUE_READ',
            'REVIEW_ASSIGN',
            'PORTFOLIO_REVIEW',
            'PORTFOLIO_REPLACE_REQUEST',
            'IDENTITY_DOCUMENT_READ',
            'IDENTITY_VERIFY',
            'SELECTION_READ',
            'SELECTION_MANAGE',
            'PAYMENT_READ',
            'PAYMENT_RECONCILE',
            'REFUND_INITIATE',
            'REFUND_APPROVE',
            'SPONSOR_READ',
            'SPONSOR_MANAGE',
            'SPONSOR_PUBLISH',
            'PARTNER_LEAD_READ',
            'PARTNER_LEAD_MANAGE',
            'SCHEDULE_MANAGE',
            'CONTENT_MANAGE',
            'LIVE_MANAGE',
            'NOTIFICATION_READ',
            'NOTIFICATION_DRAFT',
            'NOTIFICATION_APPROVE',
            'NOTIFICATION_SEND',
            'REPORT_READ',
            'REPORT_EXPORT',
            'STAFF_READ',
            'STAFF_MANAGE',
            'MEDIA_MANAGE',
            'PRIVACY_REQUEST_MANAGE',
            'AUDIT_READ',
          ],
          eventCapabilities: {},
          assignedRoles: [
            {
              assignmentId: 'assign-1',
              scopeType: 'PLATFORM',
              eventId: null,
              roleCode: 'SUPER_ADMIN',
              roleName: 'Super Administrator',
            },
          ],
          restrictions: [],
        }),
      });
    }

    if (p === '/me') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          id: USER_ID,
          externalAuthProvider: 'FIREBASE',
          displayName: 'Priya Nair',
          phoneNumber: '+919800000001',
          phoneVerified: true,
          email: 'priya@misskarnataka.in',
          emailVerified: true,
          accountState: 'ACTIVE',
          createdAt: '2027-01-01T00:00:00.000Z',
          updatedAt: '2027-01-10T00:00:00.000Z',
          consents: [],
        }),
      });
    }

    if (p === '/admin/events' && method === 'GET') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope([
          {
            id: EVENT_ID,
            title: 'Miss Karnataka 2027',
            editionLabel: 'Miss Karnataka 2027',
            publicSlug: 'miss-karnataka-2027',
            state: 'REGISTRATION_OPEN',
            timezone: 'Asia/Kolkata',
            registrationOpensAt: '2027-01-01T04:30:00.000Z',
            registrationClosesAt: '2027-03-01T18:29:00.000Z',
            activeEligibilityVersionId: 'elig-v1',
            activeFeeVersionId: 'fee-v1',
            createdAt: '2026-12-01T00:00:00.000Z',
            updatedAt: '2027-01-01T00:00:00.000Z',
          },
        ]),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/dashboard`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          eventId: EVENT_ID,
          totalApplications: 412,
          submittedCount: 318,
          pendingReviewCount: 44,
          pendingIdCount: 19,
          paymentExceptions: 2,
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/applications` && method === 'GET') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          items: [
            {
              id: APP_ID,
              contestantCode: 'MK27-0128',
              fullName: 'Ananya Sharma',
              applicationState: 'SUBMITTED',
              eligibilityState: 'PASSED',
              identityVerificationState: 'PENDING_REVIEW',
              reviewState: 'IN_REVIEW',
              currentSelectionResult: 'INVITED',
              finalOutcome: 'NONE',
              submittedAt: '2027-01-10T07:30:00.000Z',
              createdAt: '2027-01-10T06:15:00.000Z',
            },
            {
              id: '22222222-2222-4222-8222-222222222223',
              contestantCode: 'MK27-0125',
              fullName: 'Diya Rao',
              applicationState: 'SUBMITTED',
              eligibilityState: 'PASSED',
              identityVerificationState: 'VERIFIED',
              reviewState: 'VERIFIED',
              currentSelectionResult: 'ADVANCED',
              finalOutcome: 'NONE',
              submittedAt: '2027-01-09T11:20:00.000Z',
              createdAt: '2027-01-09T10:00:00.000Z',
            },
          ],
          nextCursor: null,
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/applications/${APP_ID}` && method === 'GET') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          id: APP_ID,
          eventId: EVENT_ID,
          ownerUserId: 'owner-1',
          contestantCode: 'MK27-0128',
          fullName: 'Ananya Sharma',
          preferredDisplayName: 'Ananya S.',
          dateOfBirth: '2004-05-14T00:00:00.000Z',
          heightCm: 172,
          instagramHandle: 'ananya.sharma',
          applicationState: 'SUBMITTED',
          eligibilityState: 'PASSED',
          identityVerificationState: 'PENDING_REVIEW',
          reviewState: 'IN_REVIEW',
          currentSelectionStageId: STAGE_ID,
          currentSelectionResult: 'INVITED',
          finalOutcome: 'NONE',
          outsideKarnatakaNote: null,
          legalHold: false,
          legalHoldReason: null,
          submittedAt: '2027-01-10T07:30:00.000Z',
          createdAt: '2027-01-10T06:15:00.000Z',
          updatedAt: '2027-01-10T08:00:00.000Z',
          birthDistrict: { id: 'd1', code: 'BENGALURU_URBAN', name: 'Bengaluru Urban' },
          nativeDistrict: { id: 'd2', code: 'MYSURU', name: 'Mysuru' },
          currentDistrict: { id: 'd1', code: 'BENGALURU_URBAN', name: 'Bengaluru Urban' },
          assets: [
            {
              id: 'asset-cu',
              slot: 'CLOSE_UP',
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: slotDecisionCalled ? 'APPROVED' : 'PENDING_REVIEW',
              reviewFeedback: null,
              updatedAt: '2027-01-10T07:00:00.000Z',
            },
            {
              id: 'asset-ml',
              slot: 'MID_LENGTH',
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: 'APPROVED',
              reviewFeedback: null,
              updatedAt: '2027-01-10T07:00:00.000Z',
            },
            {
              id: 'asset-fl',
              slot: 'FULL_LENGTH',
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: 'PENDING_REVIEW',
              reviewFeedback: null,
              updatedAt: '2027-01-10T07:00:00.000Z',
            },
            {
              id: 'asset-nm',
              slot: 'NO_MAKEUP',
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: 'PENDING_REVIEW',
              reviewFeedback: null,
              updatedAt: '2027-01-10T07:00:00.000Z',
            },
            {
              id: 'asset-id',
              slot: 'IDENTITY_DOCUMENT',
              state: 'AVAILABLE_FOR_REVIEW',
              reviewState: 'PENDING_REVIEW',
              reviewFeedback: null,
              updatedAt: '2027-01-10T07:00:00.000Z',
            },
          ],
          reviews: [],
          reviewAssignments: [],
          statusEvents: [
            {
              id: 'ev-1',
              dimension: 'APPLICATION',
              fromState: 'PAYMENT_REQUIRED',
              toState: 'SUBMITTED',
              publicMessage: 'Application submitted successfully.',
              createdAt: '2027-01-10T07:30:00.000Z',
              actor: null,
            },
          ],
          eligibilityVersion: {
            id: 'elig-1',
            versionNumber: 1,
            ageMinYears: 18,
            ageMaxYears: 27,
            ageCutoffDate: '2027-12-31',
            minHeightCm: 160,
          },
          currentStage: {
            id: STAGE_ID,
            code: 'AUDITION',
            name: 'Bengaluru Auditions',
            isFinalStage: false,
          },
          readiness: {
            isReadyForApproval: false,
            blockers: ['Government ID verification must be VERIFIED.'],
            checks: {
              notWithdrawn: true,
              eligibilityPassed: true,
              identityVerified: false,
              portfolioApprovedCount: slotDecisionCalled ? 2 : 1,
              portfolioTotalCount: 4,
              submitted: true,
              profileComplete: true,
              declarationsAccepted: true,
            },
          },
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/applications/${APP_ID}` && method === 'PATCH') {
      const body = JSON.parse(req.postData() || '{}');
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          id: APP_ID,
          fullName: body.fullName || 'Ananya Sharma',
          preferredDisplayName: body.preferredDisplayName ?? 'Ananya S.',
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/review-queue`) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope([]) });
    }

    if (p.endsWith('/preview-ticket') && method === 'POST') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ ticket: 'ticket_demo_1', expiresInSeconds: 60 }),
      });
    }

    if (p.startsWith('/assets/') && p.endsWith('/content')) {
      return route.fulfill({
        status: 200,
        contentType: 'image/png',
        body: TINY_PNG,
      });
    }

    if (p.includes('/assets/') && p.endsWith('/review-decisions') && method === 'POST') {
      slotDecisionCalled = true;
      const body = JSON.parse(req.postData() || '{}');
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          id: 'asset-cu',
          slot: 'CLOSE_UP',
          state: 'AVAILABLE_FOR_REVIEW',
          reviewState: body.outcome,
          reviewFeedback: body.feedback || null,
          updatedAt: '2027-01-10T09:00:00.000Z',
        }),
      });
    }

    if (
      p === `/admin/events/${EVENT_ID}/applications/${APP_ID}/identity-document-access` &&
      method === 'POST'
    ) {
      identityAccessCalled = true;
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ assetId: 'asset-id', ticket: 'id_ticket_1', expiresInSeconds: 60 }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/selection/stages`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope([
          {
            id: STAGE_ID,
            eventId: EVENT_ID,
            code: 'AUDITION',
            name: 'Bengaluru Auditions',
            displayOrder: 1,
            isFinalStage: false,
            createdAt: '2027-01-01T00:00:00.000Z',
          },
          {
            id: '55555555-5555-4555-8555-555555555556',
            eventId: EVENT_ID,
            code: 'BOOTCAMP',
            name: 'Bootcamp & Grooming',
            displayOrder: 2,
            isFinalStage: false,
            createdAt: '2027-01-01T00:00:00.000Z',
          },
          {
            id: '55555555-5555-4555-8555-555555555557',
            eventId: EVENT_ID,
            code: 'FINALE',
            name: 'Grand State Finale',
            displayOrder: 3,
            isFinalStage: true,
            createdAt: '2027-01-01T00:00:00.000Z',
          },
        ]),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/payments`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope([
          {
            id: PAYMENT_ID,
            eventId: EVENT_ID,
            applicationId: APP_ID,
            ownerUserId: 'owner-1',
            provider: 'RAZORPAY',
            providerOrderId: 'order_MK270128',
            providerPaymentId: 'pay_MK270128',
            amountPaise: 295000,
            refundedAmountPaise: 0,
            currency: 'INR',
            state: 'CAPTURED',
            capturedAt: '2027-01-10T07:25:00.000Z',
            createdAt: '2027-01-10T07:20:00.000Z',
            updatedAt: '2027-01-10T07:25:00.000Z',
            receipt: {
              id: 'rcpt-1',
              receiptNumber: 'RCPT-MK27-0128',
              storageKey: 'receipt.pdf',
              generatedAt: '2027-01-10T07:26:00.000Z',
            },
            refunds: [
              {
                id: REFUND_SELF_ID,
                paymentOrderId: PAYMENT_ID,
                amountPaise: 50000,
                reason: 'Self-initiated adjustment',
                state: 'REQUESTED',
                providerRefundId: null,
                initiatedByUserId: USER_ID,
                approvedByUserId: null,
                createdAt: '2027-01-10T08:00:00.000Z',
                updatedAt: '2027-01-10T08:00:00.000Z',
              },
              {
                id: REFUND_OTHER_ID,
                paymentOrderId: PAYMENT_ID,
                amountPaise: 100000,
                reason: 'Duplicate fee initiated by officer B',
                state: 'REQUESTED',
                providerRefundId: null,
                initiatedByUserId: OTHER_USER_ID,
                approvedByUserId: null,
                createdAt: '2027-01-10T08:10:00.000Z',
                updatedAt: '2027-01-10T08:10:00.000Z',
              },
            ],
          },
        ]),
      });
    }

    if (p === `/public/events/${EVENT_ID}/schedules`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope([
          {
            id: 'sched-1',
            eventId: EVENT_ID,
            title: 'Bengaluru Auditions',
            description: 'Regional walk-in & portfolio check',
            scheduleType: 'AUDITION',
            startsAt: '2027-01-17T04:30:00.000Z',
            endsAt: '2027-01-17T12:30:00.000Z',
            venueDetails: 'Bengaluru Palace Grounds',
            published: true,
            createdAt: '2027-01-01T00:00:00.000Z',
          },
          {
            id: 'sched-2',
            eventId: EVENT_ID,
            title: 'Grand State Finale',
            description: 'Crowning ceremony',
            scheduleType: 'FINALE',
            startsAt: '2027-03-15T12:30:00.000Z',
            endsAt: '2027-03-15T16:30:00.000Z',
            venueDetails: 'Bengaluru',
            published: true,
            createdAt: '2027-01-01T00:00:00.000Z',
          },
        ]),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/schedules` && method === 'GET') {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          timezone: 'Asia/Kolkata',
          items: [
            {
              id: 'sched-1',
              eventId: EVENT_ID,
              title: 'Bengaluru Auditions',
              description: 'Regional walk-in & portfolio check',
              scheduleType: 'AUDITION',
              startsAt: '2027-01-17T04:30:00.000Z',
              endsAt: '2027-01-17T12:30:00.000Z',
              venueDetails: 'Bengaluru Palace Grounds',
              published: true,
              createdAt: '2027-01-01T00:00:00.000Z',
            },
          ],
          nextCursor: null,
        }),
      });
    }

    if (p === `/public/events/${EVENT_ID}/sponsors`) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope([]) });
    }

    if (p === `/admin/events/${EVENT_ID}/sponsor-tiers`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ items: [] }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/sponsors`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ items: [], nextCursor: null }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/notification-campaigns`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ items: [], nextCursor: null }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/exports`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ items: [], nextCursor: null }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/analytics/overview`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          eventId: EVENT_ID,
          timezone: 'Asia/Kolkata',
          totalApplications: 412,
          submittedCount: 318,
          verifiedCount: 204,
          pendingReviewCount: 27,
          pendingIdentityCount: 11,
          shortlistedCount: 40,
          capturedPaymentCount: 318,
          grossCollectedPaise: 295000,
          refundedPaise: 0,
          netCollectedPaise: 295000,
          pendingRefundCount: 2,
          byApplicationState: {},
          byReviewState: {},
          byIdentityState: {},
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/analytics/application-trends`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          eventId: EVENT_ID,
          timezone: 'Asia/Kolkata',
          from: '2027-01-01T00:00:00.000Z',
          to: '2027-01-10T00:00:00.000Z',
          totals: { created: 48, submitted: 36 },
          points: [{ date: '2027-01-10', createdCount: 4, submittedCount: 2 }],
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/analytics/districts`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ eventId: EVENT_ID, totalApplications: 48, districts: [] }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/analytics/payment-summary`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          eventId: EVENT_ID,
          currency: 'INR',
          totalOrders: 36,
          totalRefunds: 2,
          capturedAmountPaise: 295000,
          refundedAmountPaise: 0,
          netCollectedPaise: 295000,
          pendingRefundAmountPaise: 150000,
          ordersByState: { EXCEPTION: { count: 1, amountPaise: 0, refundedAmountPaise: 0 } },
          refundsByState: {},
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/analytics/selection`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          eventId: EVENT_ID,
          unassignedStageCount: 0,
          stages: [],
          finalOutcomes: { NONE: 0, WINNER: 0, RUNNER_UP: 0, TITLE_HOLDER: 0, NOT_SELECTED: 0 },
        }),
      });
    }

    if (
      p === `/admin/events/${EVENT_ID}/eligibility-versions` ||
      p === `/admin/events/${EVENT_ID}/fee-versions`
    ) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({ eventId: EVENT_ID, items: [] }),
      });
    }

    if (p === '/reference/karnataka-districts') {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope([]) });
    }

    if (p === `/admin/events/${EVENT_ID}/partner-inquiries`) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope([]) });
    }

    if (p === `/public/events/${EVENT_ID}/broadcast`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          id: 'live-1',
          eventId: EVENT_ID,
          title: 'Miss Karnataka 2027 Finale Stream',
          youtubeVideoId: 'dQw4w9WgXcQ',
          state: 'SCHEDULED',
          plannedStartAt: '2027-03-15T12:30:00.000Z',
          updatedAt: '2027-01-10T08:00:00.000Z',
        }),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/staff`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope([
          {
            id: 'assign-1',
            userId: USER_ID,
            roleId: 'role-sa',
            scopeType: 'PLATFORM',
            eventId: EVENT_ID,
            active: true,
            createdAt: '2027-01-01T00:00:00.000Z',
            role: { code: 'SUPER_ADMIN', name: 'Super Administrator' },
            user: {
              id: USER_ID,
              displayName: 'Priya Nair',
              email: 'priya@misskarnataka.in',
              adminProfile: { staffEmail: 'priya@misskarnataka.in', active: true },
            },
          },
        ]),
      });
    }

    if (p === `/admin/events/${EVENT_ID}/audit-logs`) {
      return route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: envelope({
          items: [
            {
              id: 'aud-1',
              actorUserId: USER_ID,
              actorType: 'ADMIN',
              action: 'EVENT_STATE_REGISTRATION_OPEN',
              entityType: 'EVENT',
              entityId: EVENT_ID,
              reasonCode: null,
              requestId: 'req_open_2027',
              createdAt: '2027-01-10T08:45:00.000Z',
            },
          ],
          nextCursor: null,
        }),
      });
    }

    if (p === '/admin/privacy-requests') {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope([]) });
    }

    if (p === `/events/${EVENT_ID}/eligibility/rules`) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: envelope(null) });
    }

    return route.fulfill({ status: 200, contentType: 'application/json', body: envelope({}) });
  });

  return {
    wasSlotDecisionCalled: () => slotDecisionCalled,
    wasIdentityAccessCalled: () => identityAccessCalled,
  };
}

test('full organizer portal walkthrough, workflows, responsive breakpoints & SVG assets', async ({
  page,
}) => {
  test.setTimeout(180_000);
  fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });
  const consoleErrors: string[] = [];
  const pageErrors: string[] = [];

  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      consoleErrors.push(msg.text());
    }
  });
  page.on('pageerror', (err) => pageErrors.push(err.message));

  const apiChecks = await setupApiMocks(page);

  // 1. Login screen & brand asset check
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.goto('/login');
  await expect(page.getByRole('heading', { name: /Sign in to Organizer Portal/i })).toBeVisible();

  // Verify brand SVGs loaded cleanly
  const loginImgs = await page.locator('img').evaluateAll((imgs) =>
    imgs.map((img) => ({
      src: (img as HTMLImageElement).getAttribute('src'),
      complete: (img as HTMLImageElement).complete,
      naturalWidth: (img as HTMLImageElement).naturalWidth,
    })),
  );
  for (const img of loginImgs) {
    expect(img.complete, `Asset ${img.src} must finish loading`).toBe(true);
    expect(img.naturalWidth, `Asset ${img.src} must have non-zero width`).toBeGreaterThan(0);
  }
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '01-login-desktop.png'),
    fullPage: false,
  });

  // Authenticate using bearer token input (switch from Firebase tab when configured)
  const tokenTab = page.getByRole('button', { name: /^Identity Token$/i });
  if (await tokenTab.isVisible().catch(() => false)) {
    await tokenTab.click();
  }
  await page.getByLabel(/Staff Bearer Identity Token/i).fill('test-bearer-token-super-admin');
  await page.getByRole('button', { name: /Enter Organizer Control Center/i }).click();

  // 2. Overview Dashboard (Desktop 1280 & Wide 1440)
  await expect(page.getByRole('heading', { name: /Priya Nair/i })).toBeVisible();
  await expect(page.getByText('412')).toBeVisible();
  await expect(page.getByText('Ananya Sharma')).toBeVisible();
  await expect(page.getByText('Bengaluru Auditions')).toBeVisible();
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '02-overview-1280.png'),
    fullPage: false,
  });

  await page.setViewportSize({ width: 1440, height: 900 });
  const overflow1440 = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(overflow1440, 'No horizontal overflow at 1440px').toBe(false);

  // 3. Portfolio Review workflow
  await page.getByRole('link', { name: 'Portfolio Review', exact: true }).click();
  await expect(page.getByRole('heading', { name: /Portfolio Review Workspace/i })).toBeVisible({
    timeout: 25_000,
  });
  await expect(page.getByAltText(/Close-Up/i)).toBeVisible();
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '03-portfolio-review.png'),
    fullPage: false,
  });

  await page.getByRole('button', { name: 'Approve' }).first().click();
  await expect.poll(() => apiChecks.wasSlotDecisionCalled()).toBe(true);

  // 4. KYC Verification workflow (direct authorization via RBAC, no TOTP step-up)
  await page.getByRole('link', { name: 'KYC Verification', exact: true }).click();
  await expect(page.getByRole('heading', { level: 1, name: /KYC Verification/i })).toBeVisible({
    timeout: 25_000,
  });
  await page.getByRole('button', { name: /^View KYC Document$/i }).click();
  await expect.poll(() => apiChecks.wasIdentityAccessCalled()).toBe(true);
  await expect(page.getByAltText(/KYC document.*for/i)).toBeVisible();
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '04-identity-verified.png'),
    fullPage: false,
  });

  // 5. Payments & Two-Person Refund Control
  await page.getByRole('link', { name: 'Payments & Refunds', exact: true }).click();
  await expect(page.getByRole('heading', { name: /Payments & Refunds/i })).toBeVisible({
    timeout: 25_000,
  });
  await expect(page.getByRole('button', { name: /Awaiting Second Approver/i })).toBeDisabled();
  await expect(page.getByRole('button', { name: /Approve & Execute/i })).toBeEnabled();
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '05-finance-refunds.png'),
    fullPage: false,
  });

  // 6. Visit remaining modules & check for zero errors / overflow
  const routes = [
    { link: 'Pageant Editions', heading: /Pageant Editions/i },
    { link: 'Contestants', heading: /Contestants Directory/i },
    { link: 'Selection & Shortlisting', heading: /Selection & Shortlisting/i },
    { link: 'Sponsors & Partners', heading: /Sponsors & Partners/i },
    { link: 'Events & Schedule', heading: /Events & Schedule/i },
    { link: 'Live Broadcast', heading: /Live Broadcast Control/i },
    { link: 'Notifications', heading: /Notification Campaigns/i },
    { link: 'Reports & Exports', heading: /Reports & Controlled Exports/i },
    { link: 'Staff & Permissions', heading: /Staff & Permissions/i },
    { link: 'Privacy Requests', heading: /Privacy & Data Erasure Requests/i },
    { link: 'Audit Logs', heading: /Security & Business Audit Logs/i },
    { link: 'Settings', heading: /Organizer Settings/i },
  ];

  for (const r of routes) {
    await page.getByRole('link', { name: r.link, exact: true }).click();
    await expect(page.getByRole('heading', { level: 1, name: r.heading })).toBeVisible({
      timeout: 25_000,
    });
    const hasOverflow = await page.evaluate(
      () => document.documentElement.scrollWidth > window.innerWidth,
    );
    expect(hasOverflow, `No horizontal overflow on ${r.link} at 1440px`).toBe(false);
  }

  // 6b. Walk through Redesigned Contestants Directory & 5-Tab Profile Workspace
  await page.getByRole('link', { name: 'Contestants', exact: true }).click();
  await expect(
    page.getByRole('heading', { level: 1, name: /Contestants Directory/i }),
  ).toBeVisible();
  await page.getByRole('button', { name: /More Filters/i }).click();
  await page
    .getByRole('link', { name: /Open Profile/i })
    .first()
    .click();
  await expect(page.getByRole('heading', { level: 1, name: /Ananya Sharma/i })).toBeVisible({
    timeout: 25_000,
  });
  await expect(page.getByText(/Verification readiness/i)).toBeVisible();
  await page.getByRole('tab', { name: /Portfolio/i }).click();
  await expect(page.getByText('Close-Up Portrait')).toBeVisible();
  await page.getByRole('tab', { name: /KYC & Assignments/i }).click();
  await expect(page.getByRole('button', { name: /^View KYC Document$/i })).toBeVisible();
  await page.getByRole('tab', { name: /Review & Decision History/i }).click();
  await expect(page.getByText(/Application submitted successfully\./i)).toBeVisible();
  const profileOverflow = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(profileOverflow, 'No horizontal overflow on Contestant Profile at 1440px').toBe(false);
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '05b-contestant-profile.png'),
    fullPage: false,
  });

  // 7. Tablet 768px & Mobile 390px responsiveness + drawer check
  await page.getByRole('link', { name: 'Overview', exact: true }).click();
  await expect(page.getByRole('heading', { name: /Priya Nair/i })).toBeVisible();

  await page.setViewportSize({ width: 768, height: 1024 });
  const overflow768 = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(overflow768, 'No horizontal overflow at 768px tablet').toBe(false);
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '06-overview-tablet-768.png'),
    fullPage: false,
  });

  await page.setViewportSize({ width: 390, height: 844 });
  const overflow390 = await page.evaluate(
    () => document.documentElement.scrollWidth > window.innerWidth,
  );
  expect(overflow390, 'No horizontal overflow at 390px mobile').toBe(false);
  await page.screenshot({
    path: path.join(SCREENSHOT_DIR, '07-overview-mobile-390.png'),
    fullPage: false,
  });

  // Open mobile drawer
  await page.getByRole('button', { name: /Open navigation menu/i }).click();
  await expect(page.getByRole('button', { name: /Close navigation drawer/i })).toBeVisible();

  expect(consoleErrors, `Console errors: ${consoleErrors.join('; ')}`).toEqual([]);
  expect(pageErrors, `Uncaught page errors: ${pageErrors.join('; ')}`).toEqual([]);
});
