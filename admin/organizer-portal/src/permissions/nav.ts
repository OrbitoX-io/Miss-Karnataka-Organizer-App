import type { Capability } from '@mk/shared-types';

export interface AdminNavItem {
  label: string;
  href: string;
  requiredCapability: Capability;
}

export const ADMIN_NAV_ITEMS: AdminNavItem[] = [
  { label: 'Overview', href: '/overview', requiredCapability: 'DASHBOARD_READ' },
  { label: 'Editions', href: '/editions', requiredCapability: 'EVENT_READ' },
  { label: 'Contestants', href: '/contestants', requiredCapability: 'APPLICATION_READ' },
  { label: 'Review Queue', href: '/review-queue', requiredCapability: 'REVIEW_QUEUE_READ' },
  { label: 'Selection', href: '/selection', requiredCapability: 'SELECTION_READ' },
  { label: 'Payments', href: '/payments', requiredCapability: 'PAYMENT_READ' },
  { label: 'Sponsors', href: '/sponsors', requiredCapability: 'SPONSOR_READ' },
  { label: 'Audit Log', href: '/audit', requiredCapability: 'AUDIT_READ' }
];
