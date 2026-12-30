import { describe, expect, it } from 'vitest';
import {
  getCapabilitiesForRoleCode,
  hasCapability,
  ROLE_CAPABILITY_MATRIX,
} from '../../src/permissions/capabilities';
import { ADMIN_NAV_ITEMS } from '../../src/permissions/nav';

describe('permissions & navigation', () => {
  it('defines all 19 organizer navigation destinations', () => {
    expect(ADMIN_NAV_ITEMS).toHaveLength(19);
    const hrefs = new Set(ADMIN_NAV_ITEMS.map((item) => item.href));
    expect(hrefs.size).toBe(19);
    expect(hrefs.has('/overview')).toBe(true);
    expect(hrefs.has('/contestants')).toBe(true);
    expect(hrefs.has('/help-centre')).toBe(true);
    expect(hrefs.has('/titleholders')).toBe(true);
    expect(hrefs.has('/videos')).toBe(true);
    expect(hrefs.has('/applications')).toBe(false);
    expect(hrefs.has('/portfolio-review')).toBe(true);
    expect(hrefs.has('/identity-verification')).toBe(true);
    expect(hrefs.has('/finance')).toBe(true);
    expect(hrefs.has('/privacy')).toBe(true);
  });

  it('filters navigation strictly by capability when granted set is known', () => {
    const portfolioReviewerCaps = new Set(getCapabilitiesForRoleCode('PORTFOLIO_REVIEWER'));
    const allowedNav = ADMIN_NAV_ITEMS.filter((item) =>
      hasCapability(portfolioReviewerCaps, item.requiredCapability),
    ).map((i) => i.id);

    expect(allowedNav).toContain('overview');
    expect(allowedNav).toContain('portfolio-review');
    expect(allowedNav).not.toContain('identity-verification');
    expect(allowedNav).not.toContain('finance');
    expect(allowedNav).not.toContain('privacy');
    expect(allowedNav).not.toContain('staff');
  });

  it('separates portfolio reviewer and identity verifier capabilities', () => {
    const portfolio = new Set(ROLE_CAPABILITY_MATRIX.PORTFOLIO_REVIEWER.capabilities);
    const identity = new Set(ROLE_CAPABILITY_MATRIX.IDENTITY_VERIFIER.capabilities);

    expect(portfolio.has('PORTFOLIO_REVIEW')).toBe(true);
    expect(portfolio.has('IDENTITY_DOCUMENT_READ')).toBe(false);
    expect(identity.has('IDENTITY_DOCUMENT_READ')).toBe(true);
    expect(identity.has('PORTFOLIO_REVIEW')).toBe(false);
  });
});
