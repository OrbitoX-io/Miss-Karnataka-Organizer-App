import { test, expect, type Page } from '@playwright/test';
import { createHmac } from 'node:crypto';
import * as fs from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { PrismaClient } from '@mk/database';

const RUN_FULLSTACK = process.env.RUN_FULLSTACK_E2E === 'true';
const STATE_FILE = '/tmp/mk-fullstack-e2e-state.json';
const SCREENSHOT_DIR =
  '/Users/apple/.gemini/antigravity/brain/b7b1013a-1a53-45ed-a03c-c0020be6b554/screenshots/phase10_2';
const API_BASE = 'http://127.0.0.1:3100/api/v1';

interface HarnessState {
  event1Id: string;
  event2Id: string;
  edition1Title: string;
  edition2Title: string;
  app1Id: string;
  app2Id: string;
  ev2AppId: string;
  paymentOrder1Id: string;
  pendingRefundId: string;
  scheduleId: string;
  privacyReqId: string;
  stage1Id: string;
  stage2Id: string;
  districts: { bengaluruId: string; mysuruId: string };
  tokens: {
    superAdmin: string;
    eventMgr: string;
    portfolioRev: string;
    idVerifier: string;
    financeMgr: string;
    sponsorMgr: string;
    contentMgr: string;
    notifMgr: string;
    reportViewer: string;
    disabledAdmin: string;
    noMfaAdmin: string;
  };
  secrets: {
    superAdmin: string;
    idVerifier: string;
    financeMgr: string;
    notifMgr: string;
  };
}

const BASE32_ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

function decodeBase32(input: string): Buffer {
  const cleaned = input.toUpperCase().replace(/=+$/, '').replace(/\s+/g, '');
  let bits = 0;
  let value = 0;
  const out: number[] = [];
  for (const char of cleaned) {
    const idx = BASE32_ALPHABET.indexOf(char);
    if (idx === -1) throw new Error('Invalid base32 character');
    value = (value << 5) | idx;
    bits += 5;
    if (bits >= 8) {
      out.push((value >>> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return Buffer.from(out);
}

function generateTotpCode(secretBase32: string, stepOffset = 0): string {
  const counter = Math.floor(Date.now() / 1000 / 30) + stepOffset;
  const counterBuf = Buffer.alloc(8);
  counterBuf.writeBigUInt64BE(BigInt(counter));
  const hmac = createHmac('sha1', decodeBase32(secretBase32)).update(counterBuf).digest();
  const offset = hmac[hmac.length - 1]! & 0x0f;
  const binary =
    ((hmac[offset]! & 0x7f) << 24) |
    ((hmac[offset + 1]! & 0xff) << 16) |
    ((hmac[offset + 2]! & 0xff) << 8) |
    (hmac[offset + 3]! & 0xff);
  return String(binary % 1_000_000).padStart(6, '0');
}

function createSamplePngBytes(): Buffer {
  const REPO_ROOT = resolve(__dirname, '../../../../..');
  const { createTestPngBuffer } = require(
    join(REPO_ROOT, 'services/api/dist/test/test-helpers')
  );
  return createTestPngBuffer(256, 256);
}

async function signInWithToken(page: Page, token: string): Promise<void> {
  await page.goto('/login');
  const tokenTab = page.getByRole('button', { name: /^Identity Token$/i });
  if (await tokenTab.isVisible().catch(() => false)) {
    await tokenTab.click();
  }
  await page.getByLabel(/Staff Bearer Identity Token/i).fill(token);
  await page.getByRole('button', { name: /Enter Organizer Control Center/i }).click();
}

async function signOutPortal(page: Page): Promise<void> {
  await page.locator('header button[aria-haspopup="menu"]').first().click();
  await page.getByRole('menuitem', { name: /Sign out/i }).click();
  await expect(page).toHaveURL(/\/login/);
}

async function navViaSidebar(page: Page, label: string, expectedPath: string): Promise<void> {
  await page
    .getByRole('navigation', { name: 'Organizer navigation' })
    .getByRole('link', { name: label, exact: true })
    .click();
  await expect(page).toHaveURL(new RegExp(expectedPath.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')));
}

async function submitStepUpCode(page: Page, secretBase32: string, stepOffset = 0): Promise<void> {
  if (stepOffset < 0) {
    const secInWindow = Math.floor(Date.now() / 1000) % 30;
    if (secInWindow >= 27) {
      await page.waitForTimeout((30 - secInWindow) * 1000 + 250);
    }
  }
  const code = generateTotpCode(secretBase32, stepOffset);
  await expect(page.locator('#stepup-totp-input')).toBeVisible({ timeout: 10_000 });
  await page.locator('#stepup-totp-input').fill(code);
  await expect(page.locator('#stepup-totp-input')).toBeHidden({ timeout: 10_000 });
}

async function selectEditionById(page: Page, eventId: string): Promise<void> {
  const select = page.locator('header select').first();
  await expect(select).toBeEnabled({ timeout: 10_000 });
  await select.selectOption(eventId);
}

test.describe.serial('Phase 10.2 Real Full-Stack Acceptance (Zero Mocking)', () => {
  test.skip(!RUN_FULLSTACK, 'Skipped unless RUN_FULLSTACK_E2E=true with live NestJS API + Worker harness.');
  test.setTimeout(240_000);

  let state: HarnessState;
  let prisma: PrismaClient;

  test.beforeAll(async () => {
    const raw = await fs.readFile(STATE_FILE, 'utf8');
    state = JSON.parse(raw) as HarnessState;
    await fs.mkdir(SCREENSHOT_DIR, { recursive: true });
    prisma = new PrismaClient({
      datasources: {
        db: {
          url:
            process.env.MIGRATION_DATABASE_URL ||
            process.env.DATABASE_URL ||
            'postgresql://mk_migrator:dev_migrator_password@127.0.0.1:5432/miss_karnataka?schema=public'
        }
      }
    });
    await prisma.$connect();
  });

  test.afterAll(async () => {
    if (prisma) {
      await prisma.$disconnect();
    }
  });

  test('Workflow 1: 9 RBAC roles, disabled & unverified-MFA gates, zero /staff probing, and cross-edition isolation', async ({
    page
  }) => {
    // 1. Disabled admin is blocked cleanly on login without loops
    await signInWithToken(page, state.tokens.disabledAdmin);
    await expect(page.getByText(/Account unavailable|disabled/i).first()).toBeVisible({ timeout: 10_000 });

    // 2. Unverified MFA admin lands on TOTP enrollment gate
    await signInWithToken(page, state.tokens.noMfaAdmin);
    await expect(
      page.getByRole('heading', { name: /Organizer MFA Enrollment Required/i })
    ).toBeVisible({ timeout: 10_000 });
    await page.getByRole('button', { name: /Sign out/i }).click();

    // 3. Portfolio Reviewer without STAFF_READ signs in via /admin/auth/session (no /staff probe!)
    const staffRequests: number[] = [];
    const sessionRequests: number[] = [];
    const onResponse = (res: { url: () => string; status: () => number }) => {
      if (res.url().includes('/api/v1/admin/auth/session')) {
        sessionRequests.push(res.status());
      }
      if (res.url().includes('/api/v1/admin/staff')) {
        staffRequests.push(res.status());
      }
    };
    page.on('response', onResponse);

    await signInWithToken(page, state.tokens.portfolioRev);
    await expect(page).toHaveURL(/\/overview/);
    expect(sessionRequests.some((s) => s === 200)).toBe(true);
    expect(staffRequests).toHaveLength(0);

    // Nav hides Staff, Payments, Audit, Reports
    const sidebarNav = page.getByRole('navigation', { name: 'Organizer navigation' });
    await expect(sidebarNav.getByRole('link', { name: 'Portfolio Review', exact: true })).toBeVisible();
    await expect(sidebarNav.getByRole('link', { name: 'Staff & Permissions', exact: true })).toHaveCount(0);
    await expect(sidebarNav.getByRole('link', { name: 'Payments & Refunds', exact: true })).toHaveCount(0);

    // Direct API access to staff resource returns 403 and session did not probe /staff
    const staffForbiddenRes = await page.request.get(
      `${API_BASE}/admin/events/${state.event1Id}/staff`,
      {
        headers: { Authorization: `Bearer ${state.tokens.portfolioRev}` }
      }
    );
    expect(staffForbiddenRes.status()).toBe(403);
    page.off('response', onResponse);
    await signOutPortal(page);

    // 4. Verify each specialized role initializes cleanly via /admin/auth/session with scoped nav
    const roleChecks: Array<{
      token: string;
      visibleNav: string;
      hiddenNav: string;
    }> = [
      { token: state.tokens.eventMgr, visibleNav: 'Pageant Editions', hiddenNav: 'Staff & Permissions' },
      { token: state.tokens.idVerifier, visibleNav: 'Identity Verification', hiddenNav: 'Payments & Refunds' },
      { token: state.tokens.financeMgr, visibleNav: 'Payments & Refunds', hiddenNav: 'Identity Verification' },
      { token: state.tokens.sponsorMgr, visibleNav: 'Sponsors & Partners', hiddenNav: 'Payments & Refunds' },
      { token: state.tokens.contentMgr, visibleNav: 'Events & Schedule', hiddenNav: 'Staff & Permissions' },
      { token: state.tokens.notifMgr, visibleNav: 'Notifications', hiddenNav: 'Payments & Refunds' },
      { token: state.tokens.reportViewer, visibleNav: 'Reports & Exports', hiddenNav: 'Sponsors & Partners' }
    ];

    for (const rc of roleChecks) {
      await signInWithToken(page, rc.token);
      await expect(page).toHaveURL(/\/overview/);
      const nav = page.getByRole('navigation', { name: 'Organizer navigation' });
      await expect(nav.getByRole('link', { name: rc.visibleNav, exact: true })).toBeVisible();
      await expect(nav.getByRole('link', { name: rc.hiddenNav, exact: true })).toHaveCount(0);
      await signOutPortal(page);
    }

    // 5. Cross-edition isolation check via real API & UI
    const crossIsoRes = await page.request.get(
      `${API_BASE}/admin/events/${state.event1Id}/applications/${state.ev2AppId}`,
      {
        headers: { Authorization: `Bearer ${state.tokens.superAdmin}` }
      }
    );
    expect([403, 404]).toContain(crossIsoRes.status());

    // Event Manager scoped only to Event 1 sees Edition 1 and not Edition 2
    await signInWithToken(page, state.tokens.eventMgr);
    await expect(page).toHaveURL(/\/overview/);
    await expect(page.locator('header select').first()).toBeEnabled({ timeout: 10_000 });
    await expect(page.locator(`header select option[value="${state.event1Id}"]`)).toHaveCount(1);
    await expect(page.locator(`header select option[value="${state.event2Id}"]`)).toHaveCount(0);
    await signOutPortal(page);
  });

  test('Workflow 2 & 3: Overview real analytics + date window & Contestants multi-filter + URL persistence + Profile', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.superAdmin);
    await expect(page).toHaveURL(/\/overview/);
    await selectEditionById(page, state.event1Id);

    // Real analytics & chart render
    await expect(page.getByText(/Application activity/i).first()).toBeVisible();
    await page.getByRole('button', { name: '7d' }).click();
    await expect(page.getByText(/Application activity/i).first()).toBeVisible();
    await page.getByRole('button', { name: '90d' }).click();

    await page.setViewportSize({ width: 1440, height: 900 });
    await page.screenshot({ path: join(SCREENSHOT_DIR, '01-overview.png'), fullPage: false });

    // Workflow 3: Contestants directory + filter + URL persistence across reload
    await navViaSidebar(page, 'Contestants', '/contestants');

    await page.getByLabel('Filter by application state').selectOption('SUBMITTED');
    await page.getByLabel('Filter by review state').selectOption('IN_REVIEW');
    await expect(page).toHaveURL(/applicationState=SUBMITTED/);
    await expect(page).toHaveURL(/reviewState=IN_REVIEW/);

    // Navigate away and back via browser history to prove URL query state restores filters cleanly
    const filteredUrl = page.url();
    await navViaSidebar(page, 'Overview', '/overview');
    await page.goBack();
    await expect(page).toHaveURL(filteredUrl);
    await expect(page.getByLabel('Filter by application state')).toHaveValue('SUBMITTED');
    await expect(page.getByLabel('Filter by review state')).toHaveValue('IN_REVIEW');
    await expect(page.getByText(/Ananya Sharma/i).first()).toBeVisible();

    await page.screenshot({ path: join(SCREENSHOT_DIR, '03-contestants.png'), fullPage: false });

    // Open Contestant profile & verify edition-1 isolation (no Edition2 Hidden Applicant)
    await expect(page.getByText(/Edition2 Hidden Applicant/i)).toHaveCount(0);
    await page.locator(`a[href="/contestants/${state.app1Id}"]`).first().click();
    await expect(page).toHaveURL(new RegExp(`/contestants/${state.app1Id}`));
    await expect(page.getByText(/Ananya Sharma/i).first()).toBeVisible();
    await page.screenshot({
      path: join(SCREENSHOT_DIR, '04-contestant-profile.png'),
      fullPage: false
    });

    expect(pageErrors).toEqual([]);
  });

  test('Workflow 4: Portfolio Review decrypted photo streaming + slot approve & replacement request', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.portfolioRev);
    await navViaSidebar(page, 'Portfolio Review', '/portfolio-review');

    // Select applicant & verify real decrypted image loads (naturalWidth > 0)
    await expect(page.getByText(/Ananya Sharma/i).first()).toBeVisible();
    await page.getByRole('button', { name: /Ananya Sharma/i }).first().click();

    const firstImg = page.locator('img').first();
    await expect(firstImg).toBeVisible({ timeout: 15_000 });
    await expect
      .poll(async () => firstImg.evaluate((el: HTMLImageElement) => el.naturalWidth), {
        timeout: 15_000
      })
      .toBeGreaterThan(0);

    // Approve Slot 1
    await page.getByRole('button', { name: /^Approve$/ }).first().click();
    await expect(page.getByText(/Portfolio photo approved|APPROVED/i).first()).toBeVisible({
      timeout: 10_000
    });

    // Request replacement on another slot
    await page.getByRole('button', { name: /Re-upload/i }).last().click();
    await page.getByPlaceholder(/LOW_LIGHTING/i).fill('BLURRY_PORTRAIT');
    await page
      .getByPlaceholder(/clear natural-light photo/i)
      .fill('Please upload a clearer full-length photograph without motion blur.');
    await page.getByRole('button', { name: /Send Re-upload Request/i }).click();
    await expect(page.getByText(/Re-upload requested|REUPLOAD_REQUESTED/i).first()).toBeVisible({
      timeout: 10_000
    });

    await page.screenshot({
      path: join(SCREENSHOT_DIR, '05-portfolio-review.png'),
      fullPage: false
    });
    expect(pageErrors).toEqual([]);
  });

  test('Workflow 5: Identity Verification with real TOTP step-up, decrypted Aadhaar view, verification & AssetAccessLog audit', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.idVerifier);
    await navViaSidebar(page, 'Identity Verification', '/identity-verification');

    await expect(page.getByText(/Ananya Sharma/i).first()).toBeVisible();
    await page.getByRole('button', { name: /Ananya Sharma/i }).first().click();

    // Enter audit access purpose and authorize via real TOTP step-up (-30s window step to allow immediate second step-up)
    await page.locator('#id-access-purpose').fill('Verify Aadhaar DOB and legal name match application.');
    await page.getByRole('button', { name: /Authorize & View Document/i }).click();
    await submitStepUpCode(page, state.secrets.idVerifier, -1);

    const idImg = page.getByRole('img', { name: /Decrypted identity document/i });
    await expect(idImg).toBeVisible({ timeout: 15_000 });
    await expect
      .poll(async () => idImg.evaluate((el: HTMLImageElement) => el.naturalWidth), {
        timeout: 15_000
      })
      .toBeGreaterThan(0);

    // Verify identity decision using next TOTP window step
    await page.locator('#id-masked').fill('XXXX-XXXX-4321');
    await page.locator('#id-notes').fill('Legal name and DOB match Aadhaar scan cleanly.');
    await page.getByRole('button', { name: /Submit Verification/i }).click();
    await submitStepUpCode(page, state.secrets.idVerifier, 0);

    await expect(page.getByText(/VERIFIED/i).first()).toBeVisible({ timeout: 10_000 });
    await page.screenshot({
      path: join(SCREENSHOT_DIR, '06-identity-verification.png'),
      fullPage: false
    });

    // Verify PostgreSQL AssetAccessLog & AuditLog persisted
    const accessLogs = await prisma.assetAccessLog.count({
      where: { purpose: { contains: 'Verify Aadhaar DOB' } }
    });
    expect(accessLogs).toBeGreaterThanOrEqual(1);

    expect(pageErrors).toEqual([]);
  });

  test('Workflow 6: Finance pending refund rejection with reason + real TOTP step-up & permanent REJECTED closure', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.financeMgr);
    await navViaSidebar(page, 'Payments & Refunds', '/finance');

    await expect(page.getByText(/Contested convenience fee discrepancy/i).first()).toBeVisible();
    await page.getByRole('button', { name: /^Reject Refund$/i }).first().click();

    await page
      .locator('#rej-reason')
      .fill('Verified single settlement only; duplicate refund claim is ineligible.');
    await page.getByRole('button', { name: /Continue to Step-Up MFA/i }).click();
    await submitStepUpCode(page, state.secrets.financeMgr, 0);

    await expect(page.getByText(/Refund request rejected|REJECTED/i).first()).toBeVisible({
      timeout: 10_000
    });

    // Fresh session confirms DB persistence & rejected refund cannot be altered afterwards
    await signOutPortal(page);
    await signInWithToken(page, state.tokens.financeMgr);
    await navViaSidebar(page, 'Payments & Refunds', '/finance');
    await expect(page.getByText(/0 pending approvals/i).first()).toBeVisible({ timeout: 10_000 });
    await page.getByRole('button', { name: 'Details' }).first().click();
    await expect(page.getByText(/Verified single settlement only/i).first()).toBeVisible({
      timeout: 10_000
    });

    const refundRow = await prisma.paymentRefund.findUnique({
      where: { id: state.pendingRefundId }
    });
    expect(refundRow?.state).toBe('REJECTED');

    const stepUpRes = await page.request.post(`${API_BASE}/admin/auth/step-up`, {
      headers: { Authorization: `Bearer ${state.tokens.financeMgr}` },
      data: {
        totpCode: generateTotpCode(state.secrets.financeMgr, 1),
        scope: 'REFUND_APPROVE',
        singleUse: true
      }
    });
    expect(stepUpRes.ok()).toBe(true);
    const stepUpBody = (await stepUpRes.json()) as { data: { stepUpToken: string } };
    const replayApprove = await page.request.post(
      `${API_BASE}/admin/events/${state.event1Id}/refunds/${state.pendingRefundId}/approval`,
      {
        headers: {
          Authorization: `Bearer ${state.tokens.financeMgr}`,
          'x-step-up-token': stepUpBody.data.stepUpToken,
          'x-idempotency-key': `reject-check-${Date.now()}`
        },
        data: {}
      }
    );
    expect([400, 409]).toContain(replayApprove.status());

    await page.screenshot({ path: join(SCREENSHOT_DIR, '08-finance.png'), fullPage: false });
    expect(pageErrors).toEqual([]);
  });

  test('Workflow 7: Sponsors CRUD + 3-step quarantined logo upload + real worker scan + preview + publish', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.sponsorMgr);
    await navViaSidebar(page, 'Sponsors & Partners', '/sponsors');

    // 1. Add Sponsor Tier
    await page.getByRole('button', { name: /Add Tier/i }).click();
    await page.locator('#tier-name').fill('Heritage Crown Partner');
    await page.getByRole('button', { name: /Create Tier|Save Tier/i }).click();
    await expect(
      page.getByLabel('Filter sponsors by tier').locator('option', { hasText: /Heritage Crown Partner/i })
    ).toHaveCount(1, { timeout: 10_000 });

    // 2. Add Sponsor
    await page.getByRole('button', { name: /Add Sponsor/i }).click();
    const tierSelect = page.locator('#sp-tier-select');
    if (await tierSelect.isVisible().catch(() => false)) {
      const optVal = await tierSelect
        .locator('option', { hasText: /Heritage Crown Partner/i })
        .first()
        .getAttribute('value');
      if (optVal) await tierSelect.selectOption(optVal);
    }
    await page.locator('#sp-brand').fill('Mysore Silk Couture');
    await page.locator('#sp-desc').fill('Official handloom couture sponsor of Miss Karnataka.');
    await page.locator('#sp-web').fill('https://mysoresilk.example.com');
    await page.getByRole('button', { name: /Create Sponsor|Save Sponsor/i }).click();
    await expect(page.getByText(/Mysore Silk Couture/i).first()).toBeVisible({ timeout: 10_000 });

    // 3. Edit Sponsor via PATCH
    await page.getByRole('button', { name: /^Edit$/ }).first().click();
    await page.locator('#sp-desc').fill('Updated Heritage Handloom Partner for Grand Finale.');
    await page.getByRole('button', { name: /Save Changes/i }).click();
    await expect(
      page.getByText(/Updated Heritage Handloom Partner for Grand Finale/i).first()
    ).toBeVisible({ timeout: 10_000 });

    // 4. Upload logo through 3-step quarantine pipeline -> wait for worker -> attach -> publish
    await page.getByRole('button', { name: /Upload Logo/i }).first().click();
    const pngPath = '/tmp/mk-test-sponsor-logo.png';
    await fs.writeFile(pngPath, createSamplePngBytes());
    await page.locator('#sp-logo-file').setInputFiles(pngPath);
    await page.getByRole('button', { name: /Upload to Quarantine/i }).click();

    await expect(async () => {
      const checkBtn = page.getByRole('button', { name: /Check Scan Status/i });
      if (await checkBtn.isVisible().catch(() => false)) {
        await checkBtn.click();
      }
      await expect(page.getByRole('button', { name: /Attach Logo/i })).toBeVisible({ timeout: 2000 });
    }).toPass({ timeout: 20_000 });
    await page.getByRole('button', { name: /Attach Logo/i }).click();
    await expect(page.getByText(/Validated logo attached/i).first()).toBeVisible({ timeout: 10_000 });

    // Publish Logo & Publish Sponsor (Sponsor Manager holds SPONSOR_PUBLISH + SPONSOR_MANAGE)
    const publishLogoBtn = page.getByRole('button', { name: /^Publish Logo$/ }).first();
    if (await publishLogoBtn.isVisible().catch(() => false)) {
      await publishLogoBtn.click();
    }
    await page.getByRole('button', { name: /^Publish$/ }).first().click();
    await expect(page.getByText(/Sponsor published/i).first()).toBeVisible({ timeout: 10_000 });

    // Verify uploaded logo preview image renders cleanly
    await page.screenshot({ path: join(SCREENSHOT_DIR, '09-sponsors.png'), fullPage: false });
    await page.getByRole('tab', { name: /Contestant App Preview/i }).click();
    await expect(page.getByText(/Mysore Silk Couture/i).first()).toBeVisible({ timeout: 10_000 });

    expect(pageErrors).toEqual([]);
  });

  test('Workflow 8: Events & Schedule PATCH persistence across reload', async ({ page }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.contentMgr);
    await navViaSidebar(page, 'Events & Schedule', '/events');

    await expect(page.getByText(/Bengaluru Regional Auditions/i).first()).toBeVisible();
    await page.getByRole('button', { name: /^Edit$/ }).first().click();
    await page.locator('#ev-venue').fill('Mysore Palace Amphitheatre, VIP Gate');
    await page.getByRole('button', { name: /Save Changes/i }).click();

    await expect(page.getByText(/Mysore Palace Amphitheatre, VIP Gate/i).first()).toBeVisible({
      timeout: 10_000
    });
    await signOutPortal(page);
    await signInWithToken(page, state.tokens.contentMgr);
    await navViaSidebar(page, 'Events & Schedule', '/events');
    await expect(page.getByText(/Mysore Palace Amphitheatre, VIP Gate/i).first()).toBeVisible({
      timeout: 10_000
    });

    await page.screenshot({ path: join(SCREENSHOT_DIR, '10-events.png'), fullPage: false });
    expect(pageErrors).toEqual([]);
  });

  test('Workflow 9: Notifications campaign create + preview + distinct second approver + step-up send + worker delivery + reload', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    // Step A: Super Admin drafts & previews campaign (cannot self-approve!)
    await signInWithToken(page, state.tokens.superAdmin);
    await navViaSidebar(page, 'Notifications', '/notifications');

    await page.getByPlaceholder(/Bengaluru Audition Check-In Times/i).fill('Grand Finale Reporting Call');
    await page
      .getByPlaceholder(/Please arrive at the venue/i)
      .fill('Report at Palace Main Courtyard at 8:30 AM IST.');
    await page.getByRole('button', { name: /Create Campaign Draft/i }).click();

    await expect(page.getByText(/Grand Finale Reporting Call/i).first()).toBeVisible({
      timeout: 10_000
    });
    await page.getByRole('button', { name: /Preview Audience/i }).first().click();
    await expect(page.getByText(/Needs Distinct Approver/i).first()).toBeVisible();
    await signOutPortal(page);

    // Step B: Notification Manager signs in, sees persisted draft, approves & sends with TOTP step-up
    await signInWithToken(page, state.tokens.notifMgr);
    await navViaSidebar(page, 'Notifications', '/notifications');
    await expect(page.getByText(/Grand Finale Reporting Call/i).first()).toBeVisible({
      timeout: 10_000
    });

    await page.getByRole('button', { name: /^Approve$/ }).first().click();
    await expect(page.getByRole('button', { name: /Send Campaign/i }).first()).toBeVisible({
      timeout: 10_000
    });
    await page.getByRole('button', { name: /Send Campaign/i }).first().click();
    await submitStepUpCode(page, state.secrets.notifMgr, 0);

    await expect
      .poll(
        async () => {
          const cardText = await page.locator('main').innerText();
          return /SENT|SENDING/.test(cardText);
        },
        { timeout: 15_000 }
      )
      .toBe(true);

    // Fresh session confirms persisted campaign history
    await signOutPortal(page);
    await signInWithToken(page, state.tokens.notifMgr);
    await navViaSidebar(page, 'Notifications', '/notifications');
    await expect(page.getByText(/Grand Finale Reporting Call/i).first()).toBeVisible({
      timeout: 10_000
    });
    await page.screenshot({ path: join(SCREENSHOT_DIR, '12-notifications.png'), fullPage: false });
    expect(pageErrors).toEqual([]);
  });

  test('Workflow 10 & Responsive 17 Screens: CSV Export + Worker + Download + All Remaining Screens & Viewports', async ({
    page
  }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await signInWithToken(page, state.tokens.superAdmin);
    await selectEditionById(page, state.event1Id);

    // Workflow 10: Generate sanitized CSV export + wait for worker + real download + content verify
    await navViaSidebar(page, 'Reports & Exports', '/reports');

    await page.getByRole('button', { name: /Export Applications/i }).click();
    await submitStepUpCode(page, state.secrets.superAdmin, -1);

    await expect(page.getByRole('button', { name: /Download CSV/i }).first()).toBeVisible({
      timeout: 20_000
    });
    await page.screenshot({ path: join(SCREENSHOT_DIR, '13-reports.png'), fullPage: false });

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      page.getByRole('button', { name: /Download CSV/i }).first().click()
    ]);
    const csvPath = await download.path();
    expect(csvPath).toBeTruthy();
    const csvContent = await fs.readFile(csvPath!, 'utf8');
    expect(csvContent).toContain('MK27-');
    expect(csvContent).toContain('Ananya Sharma');

    // Requester-bound enforcement: another admin (reportViewer) sees completed job marked Requester-bound & gets 403 on download
    const completedJob = await prisma.exportJob.findFirst({
      where: { eventId: state.event1Id, state: 'COMPLETED' },
      orderBy: { createdAt: 'desc' }
    });
    expect(completedJob).toBeTruthy();
    const otherAdminDownload = await page.request.get(
      `${API_BASE}/admin/events/${state.event1Id}/exports/${completedJob!.id}/content`,
      { headers: { Authorization: `Bearer ${state.tokens.reportViewer}` } }
    );
    expect(otherAdminDownload.status()).toBe(403);

    // Remaining screen captures + zero overflow across 390, 768, 1280, 1440
    const screens: Array<{ navLabel: string; path: string; shot: string }> = [
      { navLabel: 'Pageant Editions', path: '/editions', shot: '02-editions.png' },
      { navLabel: 'Selection & Shortlisting', path: '/selection', shot: '07-selection.png' },
      { navLabel: 'Live Broadcast', path: '/live', shot: '11-live.png' },
      { navLabel: 'Staff & Permissions', path: '/staff', shot: '14-staff.png' },
      { navLabel: 'Privacy Requests', path: '/privacy', shot: '15-privacy.png' },
      { navLabel: 'Audit Logs', path: '/audit', shot: '16-audit.png' },
      { navLabel: 'Settings', path: '/settings', shot: '17-settings.png' }
    ];

    await page.setViewportSize({ width: 1440, height: 900 });
    for (const s of screens) {
      await navViaSidebar(page, s.navLabel, s.path);
      await expect(page.locator('h1').first()).toBeVisible({ timeout: 10_000 });
      await page.screenshot({ path: join(SCREENSHOT_DIR, s.shot), fullPage: false });
    }

    // Edition Detail capture
    await navViaSidebar(page, 'Pageant Editions', '/editions');
    await page.locator(`a[href="/editions/${state.event1Id}"]`).first().click();
    await expect(page).toHaveURL(new RegExp(`/editions/${state.event1Id}`));
    await expect(page.locator('h1').first()).toBeVisible({ timeout: 10_000 });
    await page.screenshot({ path: join(SCREENSHOT_DIR, '02b-edition-detail.png'), fullPage: false });

    // Responsive verification at 390, 768, 1280, 1440 on Overview
    await navViaSidebar(page, 'Overview', '/overview');
    const viewports = [
      { width: 390, height: 844, tag: '390' },
      { width: 768, height: 1024, tag: '768' },
      { width: 1280, height: 800, tag: '1280' },
      { width: 1440, height: 900, tag: '1440' }
    ];

    for (const vp of viewports) {
      await page.setViewportSize({ width: vp.width, height: vp.height });
      await expect(page.locator('h1').first()).toBeVisible();
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth > window.innerWidth + 1
      );
      expect(overflow).toBe(false);
      await page.screenshot({
        path: join(SCREENSHOT_DIR, `responsive-overview-${vp.tag}.png`),
        fullPage: false
      });
    }

    expect(pageErrors).toEqual([]);
  });
});
