import { CAPABILITIES, type Capability } from '@mk/shared-types';

/**
 * Known role templates used for displaying the RBAC matrix and interpreting
 * staff role assignments returned by /admin/events/:eventId/staff.
 * Note: The backend CapabilitiesGuard remains the final authorization authority.
 */
export const ROLE_CAPABILITY_MATRIX: Record<
  string,
  { label: string; description: string; capabilities: readonly Capability[] }
> = {
  SUPER_ADMIN: {
    label: 'Super Administrator',
    description: 'Full platform and edition access across all 38 capabilities.',
    capabilities: CAPABILITIES,
  },
  EDITION_DIRECTOR: {
    label: 'Edition Director',
    description: 'Manages edition setup, applications, selection, sponsors, schedule, and reports.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'EVENT_CONFIGURE',
      'APPLICATION_READ',
      'APPLICATION_DECIDE',
      'REVIEW_QUEUE_READ',
      'REVIEW_ASSIGN',
      'PORTFOLIO_REVIEW',
      'PORTFOLIO_REPLACE_REQUEST',
      'SELECTION_READ',
      'SELECTION_MANAGE',
      'PAYMENT_READ',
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
      'REPORT_READ',
      'REPORT_EXPORT',
      'STAFF_READ',
      'AUDIT_READ',
    ],
  },
  PORTFOLIO_REVIEWER: {
    label: 'Portfolio Reviewer',
    description: 'Reviews contestant portfolio photographs and requests slot-level re-uploads.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'APPLICATION_READ',
      'REVIEW_QUEUE_READ',
      'PORTFOLIO_REVIEW',
      'PORTFOLIO_REPLACE_REQUEST',
    ],
  },
  IDENTITY_VERIFIER: {
    label: 'Identity Verifier',
    description:
      'Step-up authorized officer for encrypted identity document inspection and verification.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'APPLICATION_READ',
      'REVIEW_QUEUE_READ',
      'IDENTITY_DOCUMENT_READ',
      'IDENTITY_VERIFY',
    ],
  },
  FINANCE_OFFICER: {
    label: 'Finance Officer',
    description:
      'Reconciles Razorpay payments, initiates or approves dual-control refunds, exports ledgers.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'PAYMENT_READ',
      'PAYMENT_RECONCILE',
      'REFUND_INITIATE',
      'REFUND_APPROVE',
      'REPORT_READ',
      'REPORT_EXPORT',
    ],
  },
  SPONSOR_OPERATIONS: {
    label: 'Sponsors & Events Manager',
    description: 'Manages sponsors, partner inquiry leads, event schedules, and live broadcasts.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'SPONSOR_READ',
      'SPONSOR_MANAGE',
      'SPONSOR_PUBLISH',
      'PARTNER_LEAD_READ',
      'PARTNER_LEAD_MANAGE',
      'SCHEDULE_MANAGE',
      'CONTENT_MANAGE',
      'LIVE_MANAGE',
    ],
  },
  COMPLIANCE_AUDITOR: {
    label: 'Compliance & Privacy Officer',
    description:
      'Handles DPDP privacy requests, reads audit logs, and reviews operational reports.',
    capabilities: [
      'DASHBOARD_READ',
      'EVENT_READ',
      'AUDIT_READ',
      'REPORT_READ',
      'PRIVACY_REQUEST_MANAGE',
    ],
  },
};

export function hasCapability(
  granted: ReadonlySet<Capability> | null,
  required: Capability,
): boolean {
  if (!granted) {
    // When capability introspection isn't available from /me, allow UI navigation
    // and let the backend CapabilitiesGuard enforce authorization authoritatively.
    return true;
  }
  return granted.has(required);
}

export function getCapabilitiesForRoleCode(roleCode: string): readonly Capability[] {
  return ROLE_CAPABILITY_MATRIX[roleCode]?.capabilities ?? [];
}
