import { CAPABILITIES, type Capability } from '@mk/shared-types';

export type NavGroupId = 'core' | 'operations' | 'administration';

export type NavIconKey =
  | 'overview'
  | 'editions'
  | 'contestants'
  | 'helpCentre'
  | 'portfolio'
  | 'identity'
  | 'selection'
  | 'payments'
  | 'titleholders'
  | 'sponsors'
  | 'events'
  | 'live'
  | 'videos'
  | 'notifications'
  | 'reports'
  | 'staff'
  | 'privacy'
  | 'audit'
  | 'settings';

export interface AdminNavItem {
  id: string;
  label: string;
  href: string;
  icon: NavIconKey;
  group: NavGroupId;
  requiredCapability: Capability;
  description: string;
}

export const NAV_GROUPS: Array<{ id: NavGroupId; label: string }> = [
  { id: 'core', label: 'PAGEANT MANAGEMENT' },
  { id: 'operations', label: 'OPERATIONS & MEDIA' },
  { id: 'administration', label: 'GOVERNANCE & ADMIN' },
];

export const ADMIN_NAV_ITEMS: AdminNavItem[] = [
  {
    id: 'overview',
    label: 'Overview',
    href: '/overview',
    icon: 'overview',
    group: 'core',
    requiredCapability: 'DASHBOARD_READ',
    description: 'Operational summary, live KPIs, and pending organizer actions.',
  },
  {
    id: 'editions',
    label: 'Pageant Editions',
    href: '/editions',
    icon: 'editions',
    group: 'core',
    requiredCapability: 'EVENT_READ',
    description: 'Manage annual editions, publication lifecycle, eligibility, and fee versions.',
  },
  {
    id: 'contestants',
    label: 'Contestants',
    href: '/contestants',
    icon: 'contestants',
    group: 'core',
    requiredCapability: 'APPLICATION_READ',
    description:
      'Search contestants & applications, review readiness, Karnataka connections, KYC, and assign reviewers.',
  },
  {
    id: 'help-centre',
    label: 'Help Centre',
    href: '/help-centre',
    icon: 'helpCentre',
    group: 'core',
    requiredCapability: 'APPLICATION_READ',
    description:
      'Assist contestants having trouble by starting drafts, filling forms, uploading photos/KYC, and submitting applications.',
  },
  {
    id: 'portfolio-review',
    label: 'Portfolio Review',
    href: '/portfolio-review',
    icon: 'portfolio',
    group: 'core',
    requiredCapability: 'PORTFOLIO_REVIEW',
    description:
      'Photo-first workspace for close-up, mid-length, full-length, and no make-up slots.',
  },
  {
    id: 'identity-verification',
    label: 'KYC Verification',
    href: '/identity-verification',
    icon: 'identity',
    group: 'core',
    requiredCapability: 'IDENTITY_DOCUMENT_READ',
    description: 'Audited workspace for KYC (identity document verification).',
  },
  {
    id: 'selection',
    label: 'Selection & Shortlisting',
    href: '/selection',
    icon: 'selection',
    group: 'core',
    requiredCapability: 'SELECTION_READ',
    description: 'Manage selection stages, audition advancement, bootcamp, and finalist outcomes.',
  },
  {
    id: 'finance',
    label: 'Payments & Refunds',
    href: '/finance',
    icon: 'payments',
    group: 'operations',
    requiredCapability: 'PAYMENT_READ',
    description:
      'Monitor Razorpay captures, receipts, reconciliation exceptions, and dual-control refunds.',
  },
  {
    id: 'titleholders',
    label: 'Titleholders',
    href: '/titleholders',
    icon: 'titleholders',
    group: 'operations',
    requiredCapability: 'EVENT_READ',
    description: 'Manage Reigning Court winners, placements, portraits, and publication state.',
  },
  {
    id: 'sponsors',
    label: 'Sponsors & Partners',
    href: '/sponsors',
    icon: 'sponsors',
    group: 'operations',
    requiredCapability: 'SPONSOR_READ',
    description: 'Manage sponsor tiers, brand profiles, publication state, and partner leads.',
  },
  {
    id: 'events',
    label: 'Events & Schedule',
    href: '/events',
    icon: 'events',
    group: 'operations',
    requiredCapability: 'EVENT_READ',
    description:
      'Schedule auditions, bootcamp milestones, editorial blocks, and finale dates in IST.',
  },
  {
    id: 'live',
    label: 'Live Broadcast',
    href: '/live',
    icon: 'live',
    group: 'operations',
    requiredCapability: 'LIVE_MANAGE',
    description: 'Configure YouTube Live stream state, video validation, and replay availability.',
  },
  {
    id: 'videos',
    label: 'Video Academy',
    href: '/videos',
    icon: 'videos',
    group: 'operations',
    requiredCapability: 'CONTENT_MANAGE',
    description:
      'Curate Stage Academy YouTube links, smart chapters, spotlight videos, and contestant training playlists.',
  },
  {
    id: 'notifications',
    label: 'Notifications',
    href: '/notifications',
    icon: 'notifications',
    group: 'operations',
    requiredCapability: 'NOTIFICATION_READ',
    description: 'Draft, preview audience counts, approve, and dispatch segment notifications.',
  },
  {
    id: 'reports',
    label: 'Reports & Exports',
    href: '/reports',
    icon: 'reports',
    group: 'administration',
    requiredCapability: 'REPORT_READ',
    description: 'Operational insights and authorized CSV export generation.',
  },
  {
    id: 'staff',
    label: 'Staff & Permissions',
    href: '/staff',
    icon: 'staff',
    group: 'administration',
    requiredCapability: 'STAFF_READ',
    description: 'Assign edition-scoped roles, view capability matrix, and reset staff MFA.',
  },
  {
    id: 'privacy',
    label: 'Privacy Requests',
    href: '/privacy',
    icon: 'privacy',
    group: 'administration',
    requiredCapability: 'PRIVACY_REQUEST_MANAGE',
    description:
      'Process DPDP data access, correction, and deletion requests respecting legal holds.',
  },
  {
    id: 'audit',
    label: 'Audit Logs',
    href: '/audit',
    icon: 'audit',
    group: 'administration',
    requiredCapability: 'AUDIT_READ',
    description: 'Read-only immutable trail of security and operational actions.',
  },
  {
    id: 'settings',
    label: 'Settings',
    href: '/settings',
    icon: 'settings',
    group: 'administration',
    requiredCapability: 'DASHBOARD_READ',
    description: 'Organizer profile, active session security, and edition config.',
  },
];

export const ALL_CAPABILITIES = CAPABILITIES;
