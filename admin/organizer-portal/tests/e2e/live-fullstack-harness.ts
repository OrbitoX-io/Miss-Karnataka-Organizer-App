import 'reflect-metadata';
import { createHash, generateKeyPairSync, randomBytes } from 'node:crypto';
import * as fs from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { Test } from '@nestjs/testing';
import { Worker, Queue } from 'bullmq';
import IORedis from 'ioredis';
import { PrismaClient } from '@mk/database';
import { encryptEnvelope } from '@mk/media-core';

const REPO_ROOT = resolve(__dirname, '../../../../..');

const { AppModule } = require(join(REPO_ROOT, 'services/api/dist/src/app.module'));
const { configureApp } = require(join(REPO_ROOT, 'services/api/dist/src/app.setup'));
const { IDENTITY_VERIFIER } = require(join(
  REPO_ROOT,
  'services/api/dist/src/auth/identity-verifier.port'
));
const {
  encryptTotpSecret,
  generateTotpSecretBase32
} = require(join(REPO_ROOT, 'services/api/dist/src/admin/auth/totp'));
const { getTotpEncryptionKey } = require(join(
  REPO_ROOT,
  'services/api/dist/src/common/config-validation'
));
const { createTestPngBuffer } = require(join(
  REPO_ROOT,
  'services/api/dist/test/test-helpers'
));

const { MediaValidationProcessor } = require(join(
  REPO_ROOT,
  'services/worker/dist/src/jobs/media-validation.processor'
));
const { ExportsProcessor } = require(join(
  REPO_ROOT,
  'services/worker/dist/src/jobs/exports.processor'
));
const { OutboxDispatcherProcessor } = require(join(
  REPO_ROOT,
  'services/worker/dist/src/jobs/outbox-dispatcher.processor'
));
const { NotificationsProcessor } = require(join(
  REPO_ROOT,
  'services/worker/dist/src/jobs/notifications.processor'
));

const STATE_FILE = '/tmp/mk-fullstack-e2e-state.json';

const TOKENS = {
  superAdmin: 'fs-tok-super',
  eventMgr: 'fs-tok-event',
  portfolioRev: 'fs-tok-portfolio',
  idVerifier: 'fs-tok-id',
  financeMgr: 'fs-tok-finance',
  sponsorMgr: 'fs-tok-sponsor',
  contentMgr: 'fs-tok-content',
  notifMgr: 'fs-tok-notif',
  reportViewer: 'fs-tok-report',
  disabledAdmin: 'fs-tok-disabled',
  noMfaAdmin: 'fs-tok-nomfa'
} as const;

class ControlledFirebaseVerifier {
  async verifyBearerToken(token: string) {
    const map: Record<
      string,
      { externalUid: string; email: string; displayName: string }
    > = {
      [TOKENS.superAdmin]: {
        externalUid: 'fs-super-uid',
        email: 'fs-super@misskarnataka.in',
        displayName: 'Priya Nair'
      },
      [TOKENS.eventMgr]: {
        externalUid: 'fs-event-uid',
        email: 'fs-event@misskarnataka.in',
        displayName: 'Rohan Kulkarni'
      },
      [TOKENS.portfolioRev]: {
        externalUid: 'fs-portfolio-uid',
        email: 'fs-portfolio@misskarnataka.in',
        displayName: 'Meera Shetty'
      },
      [TOKENS.idVerifier]: {
        externalUid: 'fs-id-uid',
        email: 'fs-id@misskarnataka.in',
        displayName: 'Vikram Rao'
      },
      [TOKENS.financeMgr]: {
        externalUid: 'fs-finance-uid',
        email: 'fs-finance@misskarnataka.in',
        displayName: 'Anil Deshmukh'
      },
      [TOKENS.sponsorMgr]: {
        externalUid: 'fs-sponsor-uid',
        email: 'fs-sponsor@misskarnataka.in',
        displayName: 'Kavya Gowda'
      },
      [TOKENS.contentMgr]: {
        externalUid: 'fs-content-uid',
        email: 'fs-content@misskarnataka.in',
        displayName: 'Sneha Patil'
      },
      [TOKENS.notifMgr]: {
        externalUid: 'fs-notif-uid',
        email: 'fs-notif@misskarnataka.in',
        displayName: 'Deepak Hegde'
      },
      [TOKENS.reportViewer]: {
        externalUid: 'fs-report-uid',
        email: 'fs-report@misskarnataka.in',
        displayName: 'Nisha Bhat'
      },
      [TOKENS.disabledAdmin]: {
        externalUid: 'fs-disabled-uid',
        email: 'fs-disabled@misskarnataka.in',
        displayName: 'Disabled Officer'
      },
      [TOKENS.noMfaAdmin]: {
        externalUid: 'fs-nomfa-uid',
        email: 'fs-nomfa@misskarnataka.in',
        displayName: 'Pending MFA Officer'
      }
    };
    const found = map[token];
    if (!found) {
      throw new Error('Unauthorized token');
    }
    return {
      provider: 'FIREBASE' as const,
      externalUid: found.externalUid,
      email: found.email,
      emailVerified: true,
      phoneVerified: true
    };
  }
}

async function main() {
  const tempRoot = await fs.mkdtemp(join(tmpdir(), 'mk-fullstack-e2e-'));
  const mediaRoot = join(tempRoot, 'media');
  const publicMediaRoot = join(tempRoot, 'public-media');
  const quarantineRoot = join(tempRoot, 'quarantine');
  const exportsRoot = join(tempRoot, 'exports');
  const receiptsRoot = join(tempRoot, 'receipts');
  await Promise.all([
    fs.mkdir(mediaRoot, { recursive: true }),
    fs.mkdir(publicMediaRoot, { recursive: true }),
    fs.mkdir(quarantineRoot, { recursive: true }),
    fs.mkdir(exportsRoot, { recursive: true }),
    fs.mkdir(receiptsRoot, { recursive: true })
  ]);

  const { publicKey, privateKey } = generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' }
  });

  process.env.DATABASE_URL =
    process.env.DATABASE_URL ||
    'postgresql://mk_api:dev_api_password@127.0.0.1:5432/miss_karnataka?schema=public';
  process.env.WORKER_DATABASE_URL =
    process.env.WORKER_DATABASE_URL ||
    'postgresql://mk_worker:dev_worker_password@127.0.0.1:5432/miss_karnataka?schema=public';
  process.env.MIGRATION_DATABASE_URL =
    process.env.MIGRATION_DATABASE_URL ||
    'postgresql://mk_migrator:dev_migrator_password@127.0.0.1:5432/miss_karnataka?schema=public';
  process.env.REDIS_HOST = process.env.REDIS_HOST || '127.0.0.1';
  process.env.REDIS_PORT = process.env.REDIS_PORT || '6379';
  process.env.CORS_ALLOWED_ORIGINS =
    'http://localhost:3001,http://127.0.0.1:3001';
  process.env.APP_CHECK_MODE = 'off';
  process.env.ADMIN_SESSION_SECRET =
    process.env.ADMIN_SESSION_SECRET || randomBytes(32).toString('hex');
  process.env.MEDIA_TICKET_SECRET =
    process.env.MEDIA_TICKET_SECRET || randomBytes(32).toString('hex');
  process.env.ADMIN_TOTP_ENCRYPTION_KEY =
    process.env.ADMIN_TOTP_ENCRYPTION_KEY || randomBytes(32).toString('hex');
  process.env.MEDIA_ROOT = mediaRoot;
  process.env.PUBLIC_MEDIA_ROOT = publicMediaRoot;
  process.env.QUARANTINE_ROOT = quarantineRoot;
  process.env.EXPORTS_ROOT = exportsRoot;
  process.env.RECEIPTS_ROOT = receiptsRoot;
  delete process.env.ID_DOC_WRAPPING_PUBLIC_KEY_FILE;
  delete process.env.ID_DOC_UNWRAPPING_PRIVATE_KEY_FILE;
  delete process.env.ID_DOC_UNWRAPPING_KEYS_DIR;
  delete process.env.ID_DOC_UNWRAPPING_KEYS_JSON;
  process.env.ID_DOC_WRAPPING_PUBLIC_KEY = publicKey;
  process.env.ID_DOC_UNWRAPPING_PRIVATE_KEY = privateKey;
  process.env.DISK_CIRCUIT_BREAKER_PERCENT = '100';

  const migratorPrisma = new PrismaClient({
    datasources: { db: { url: process.env.MIGRATION_DATABASE_URL } }
  });
  const workerPrisma = new PrismaClient({
    datasources: { db: { url: process.env.WORKER_DATABASE_URL } }
  });

  const runSuffix = Date.now().toString(36);

  const ensureRole = async (code: string, name: string, caps: string[]) => {
    const role = await migratorPrisma.role.upsert({
      where: { code },
      update: { name },
      create: { code, name }
    });
    const perms = await migratorPrisma.permission.findMany({
      where: { code: { in: caps } }
    });
    for (const p of perms) {
      await migratorPrisma.rolePermission.upsert({
        where: { roleId_permissionId: { roleId: role.id, permissionId: p.id } },
        update: {},
        create: { roleId: role.id, permissionId: p.id }
      });
    }
    return role;
  };

  const upsertStaff = async (opts: {
    uid: string;
    email: string;
    displayName: string;
    roleId: string;
    scopeType: 'PLATFORM' | 'EVENT';
    eventId: string | null;
    active?: boolean;
    mfa?: boolean;
  }) => {
    const user = await migratorPrisma.user.upsert({
      where: {
        externalAuthProvider_externalAuthUid: {
          externalAuthProvider: 'FIREBASE',
          externalAuthUid: opts.uid
        }
      },
      update: {
        email: opts.email,
        displayName: opts.displayName,
        accountState: 'ACTIVE'
      },
      create: {
        externalAuthProvider: 'FIREBASE',
        externalAuthUid: opts.uid,
        email: opts.email,
        displayName: opts.displayName,
        emailVerified: true,
        phoneVerified: true
      }
    });

    await migratorPrisma.adminUser.upsert({
      where: { userId: user.id },
      update: {
        staffEmail: opts.email,
        active: opts.active ?? true,
        mfaEnforced: true
      },
      create: {
        userId: user.id,
        staffEmail: opts.email,
        active: opts.active ?? true,
        mfaEnforced: true
      }
    });

    await migratorPrisma.adminRoleAssignment.updateMany({
      where: { userId: user.id },
      data: { active: false }
    });
    const existing = await migratorPrisma.adminRoleAssignment.findFirst({
      where: {
        userId: user.id,
        roleId: opts.roleId,
        scopeType: opts.scopeType,
        eventId: opts.eventId
      }
    });
    if (existing) {
      await migratorPrisma.adminRoleAssignment.update({
        where: { id: existing.id },
        data: { active: true }
      });
    } else {
      await migratorPrisma.adminRoleAssignment.create({
        data: {
          userId: user.id,
          roleId: opts.roleId,
          scopeType: opts.scopeType,
          eventId: opts.eventId,
          active: true
        }
      });
    }

    await migratorPrisma.adminMfaFactor.updateMany({
      where: { adminUserId: user.id, revokedAt: null },
      data: { revokedAt: new Date() }
    });

    let totpSecret: string | null = null;
    if (opts.mfa !== false) {
      totpSecret = generateTotpSecretBase32();
      await migratorPrisma.adminMfaFactor.create({
        data: {
          adminUserId: user.id,
          factorType: 'TOTP',
          encryptedSecret: encryptTotpSecret(
            totpSecret,
            getTotpEncryptionKey(),
            user.id
          ),
          keyVersion: 'v1',
          verified: true,
          lastUsedAt: new Date()
        }
      });
    }

    return { userId: user.id, totpSecret };
  };

  // Seed editions
  const ev1 = await migratorPrisma.event.create({
    data: {
      title: `Miss Karnataka 2027 (${runSuffix})`,
      editionLabel: `2027 Edition`,
      publicSlug: `mk-fs-2027-${runSuffix}`,
      state: 'REGISTRATION_OPEN',
      registrationOpensAt: new Date('2026-10-01T00:00:00Z'),
      registrationClosesAt: new Date('2027-03-01T00:00:00Z')
    }
  });
  const ev2 = await migratorPrisma.event.create({
    data: {
      title: `Miss Karnataka Isolated (${runSuffix})`,
      editionLabel: `2028 Draft`,
      publicSlug: `mk-fs-2028-${runSuffix}`,
      state: 'DRAFT'
    }
  });

  const elig1 = await migratorPrisma.eventEligibilityVersion.create({
    data: {
      eventId: ev1.id,
      versionNumber: 1,
      effectiveFrom: new Date('2026-10-01T00:00:00Z'),
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: new Date('2027-01-01'),
      minHeightCm: 162,
      nationalityCategories: ['INDIAN_CITIZEN'],
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'BORN_OR_RESIDING_IN_KARNATAKA',
      requiredDeclarations: ['ELIGIBILITY_TRUE', 'TERMS_AND_PRIVACY'],
      requiredDocumentTypes: ['AADHAAR', 'PASSPORT'],
      rulesTextVersion: 'v2027.1',
      publishedAt: new Date('2026-10-01T00:00:00Z')
    }
  });
  const fee1 = await migratorPrisma.eventFeeVersion.create({
    data: {
      eventId: ev1.id,
      versionNumber: 1,
      baseAmountPaise: 250000,
      taxAmountPaise: 45000,
      totalAmountPaise: 295000,
      taxTreatment: 'GST_18_EXCLUSIVE',
      legalIssuerName: 'Miss Karnataka Operations',
      publishedAt: new Date('2026-10-01T00:00:00Z')
    }
  });
  await migratorPrisma.event.update({
    where: { id: ev1.id },
    data: { activeEligibilityVersionId: elig1.id, activeFeeVersionId: fee1.id }
  });
  const elig2 = await migratorPrisma.eventEligibilityVersion.create({
    data: {
      eventId: ev2.id,
      versionNumber: 1,
      effectiveFrom: new Date('2026-10-01T00:00:00Z'),
      ageMinYears: 18,
      ageMaxYears: 27,
      ageCutoffDate: new Date('2028-01-01'),
      minHeightCm: 162,
      nationalityCategories: ['INDIAN_CITIZEN'],
      maritalStatusRule: 'UNMARRIED',
      karnatakaRule: 'BORN_OR_RESIDING_IN_KARNATAKA',
      requiredDeclarations: ['TERMS'],
      requiredDocumentTypes: ['PASSPORT'],
      rulesTextVersion: 'v2028.1'
    }
  });

  // Seed 9 roles & 11 users
  const superRole = await migratorPrisma.role.findUniqueOrThrow({
    where: { code: 'SUPER_ADMIN' }
  });
  const eventMgrRole = await ensureRole('FS_EVENT_MANAGER', 'Event Manager', [
    'DASHBOARD_READ', 'EVENT_READ', 'EVENT_CONFIGURE', 'APPLICATION_READ',
    'APPLICATION_DECIDE', 'SELECTION_READ', 'SELECTION_MANAGE',
    'SCHEDULE_MANAGE', 'CONTENT_MANAGE', 'NOTIFICATION_READ', 'NOTIFICATION_DRAFT', 'REPORT_READ'
  ]);
  const portfolioRole = await ensureRole('FS_PORTFOLIO_REVIEWER', 'Portfolio Reviewer', [
    'DASHBOARD_READ', 'EVENT_READ', 'APPLICATION_READ', 'REVIEW_QUEUE_READ',
    'PORTFOLIO_REVIEW', 'PORTFOLIO_REPLACE_REQUEST'
  ]);
  const idVerifierRole = await ensureRole('FS_IDENTITY_VERIFIER', 'Identity Verifier', [
    'DASHBOARD_READ', 'EVENT_READ', 'APPLICATION_READ', 'REVIEW_QUEUE_READ',
    'IDENTITY_DOCUMENT_READ', 'IDENTITY_VERIFY'
  ]);
  const financeRole = await ensureRole('FS_FINANCE_MANAGER', 'Finance Manager', [
    'DASHBOARD_READ', 'EVENT_READ', 'PAYMENT_READ', 'PAYMENT_RECONCILE',
    'REFUND_INITIATE', 'REFUND_APPROVE', 'REPORT_READ', 'REPORT_EXPORT'
  ]);
  const sponsorRole = await ensureRole('FS_SPONSOR_MANAGER', 'Sponsor Manager', [
    'DASHBOARD_READ', 'EVENT_READ', 'SPONSOR_READ', 'SPONSOR_MANAGE',
    'SPONSOR_PUBLISH', 'PARTNER_LEAD_READ', 'PARTNER_LEAD_MANAGE'
  ]);
  const contentRole = await ensureRole('FS_CONTENT_MANAGER', 'Content Manager', [
    'DASHBOARD_READ', 'EVENT_READ', 'CONTENT_MANAGE', 'SCHEDULE_MANAGE', 'LIVE_MANAGE'
  ]);
  const notifRole = await ensureRole('FS_NOTIFICATION_MANAGER', 'Notification Manager', [
    'DASHBOARD_READ', 'EVENT_READ', 'NOTIFICATION_READ', 'NOTIFICATION_APPROVE', 'NOTIFICATION_SEND', 'SELECTION_READ'
  ]);
  const reportRole = await ensureRole('FS_REPORT_VIEWER', 'Report Viewer', [
    'DASHBOARD_READ', 'EVENT_READ', 'REPORT_READ'
  ]);

  const superInfo = await upsertStaff({
    uid: 'fs-super-uid',
    email: 'fs-super@misskarnataka.in',
    displayName: 'Priya Nair',
    roleId: superRole.id,
    scopeType: 'PLATFORM',
    eventId: null
  });
  await upsertStaff({
    uid: 'fs-event-uid',
    email: 'fs-event@misskarnataka.in',
    displayName: 'Rohan Kulkarni',
    roleId: eventMgrRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  const portfolioInfo = await upsertStaff({
    uid: 'fs-portfolio-uid',
    email: 'fs-portfolio@misskarnataka.in',
    displayName: 'Meera Shetty',
    roleId: portfolioRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  const idInfo = await upsertStaff({
    uid: 'fs-id-uid',
    email: 'fs-id@misskarnataka.in',
    displayName: 'Vikram Rao',
    roleId: idVerifierRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  const financeInfo = await upsertStaff({
    uid: 'fs-finance-uid',
    email: 'fs-finance@misskarnataka.in',
    displayName: 'Anil Deshmukh',
    roleId: financeRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  await upsertStaff({
    uid: 'fs-sponsor-uid',
    email: 'fs-sponsor@misskarnataka.in',
    displayName: 'Kavya Gowda',
    roleId: sponsorRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  await upsertStaff({
    uid: 'fs-content-uid',
    email: 'fs-content@misskarnataka.in',
    displayName: 'Sneha Patil',
    roleId: contentRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  const notifInfo = await upsertStaff({
    uid: 'fs-notif-uid',
    email: 'fs-notif@misskarnataka.in',
    displayName: 'Deepak Hegde',
    roleId: notifRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  await upsertStaff({
    uid: 'fs-report-uid',
    email: 'fs-report@misskarnataka.in',
    displayName: 'Nisha Bhat',
    roleId: reportRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id
  });
  await upsertStaff({
    uid: 'fs-disabled-uid',
    email: 'fs-disabled@misskarnataka.in',
    displayName: 'Disabled Officer',
    roleId: eventMgrRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id,
    active: false
  });
  await upsertStaff({
    uid: 'fs-nomfa-uid',
    email: 'fs-nomfa@misskarnataka.in',
    displayName: 'Pending MFA Officer',
    roleId: eventMgrRole.id,
    scopeType: 'EVENT',
    eventId: ev1.id,
    mfa: false
  });

  // Districts & Stages
  const bengaluru = await migratorPrisma.district.findUniqueOrThrow({
    where: { code: 'BENGALURU_URBAN' }
  });
  const mysuru = await migratorPrisma.district.findUniqueOrThrow({
    where: { code: 'MYSURU' }
  });

  const stage1 = await migratorPrisma.selectionStage.create({
    data: {
      eventId: ev1.id,
      code: 'AUDITION_R1',
      name: 'Bengaluru Auditions',
      displayOrder: 1
    }
  });
  const stage2 = await migratorPrisma.selectionStage.create({
    data: {
      eventId: ev1.id,
      code: 'FINALE',
      name: 'Grand State Finale',
      displayOrder: 2,
      isFinalStage: true
    }
  });

  // Contestants + Encrypted Real PNG Portfolio & Identity Doc Assets
  const c1 = await migratorPrisma.user.create({
    data: {
      externalAuthProvider: 'FIREBASE',
      externalAuthUid: `fs-c1-${runSuffix}`,
      displayName: 'Ananya Sharma',
      phoneNumber: '+919900110001',
      phoneVerified: true
    }
  });
  const c2 = await migratorPrisma.user.create({
    data: {
      externalAuthProvider: 'FIREBASE',
      externalAuthUid: `fs-c2-${runSuffix}`,
      displayName: 'Diya Deshpande',
      phoneNumber: '+919900110002',
      phoneVerified: true
    }
  });

  const app1 = await migratorPrisma.application.create({
    data: {
      eventId: ev1.id,
      ownerUserId: c1.id,
      contestantCode: `MK27-${runSuffix}-01`,
      fullName: 'Ananya Sharma',
      applicationState: 'SUBMITTED',
      eligibilityState: 'PASSED',
      eligibilityVersionId: elig1.id,
      identityVerificationState: 'PENDING_REVIEW',
      reviewState: 'IN_REVIEW',
      currentSelectionStageId: stage1.id,
      currentSelectionResult: 'ADVANCED',
      currentDistrictId: bengaluru.id,
      nativeDistrictId: bengaluru.id,
      submittedAt: new Date(),
      createdAt: new Date(Date.now() - 2 * 24 * 60 * 60 * 1000)
    }
  });
  await migratorPrisma.applicationPrivateDetails.create({
    data: {
      applicationId: app1.id,
      idDocumentType: 'AADHAAR',
      maskedIdNumber: 'XXXX-XXXX-4321'
    }
  });

  const app2 = await migratorPrisma.application.create({
    data: {
      eventId: ev1.id,
      ownerUserId: c2.id,
      contestantCode: `MK27-${runSuffix}-02`,
      fullName: 'Diya Deshpande',
      applicationState: 'SUBMITTED',
      eligibilityState: 'PASSED',
      eligibilityVersionId: elig1.id,
      identityVerificationState: 'VERIFIED',
      reviewState: 'VERIFIED',
      currentSelectionStageId: stage2.id,
      currentSelectionResult: 'INVITED',
      currentDistrictId: mysuru.id,
      submittedAt: new Date(Date.now() - 10 * 24 * 60 * 60 * 1000),
      createdAt: new Date(Date.now() - 10 * 24 * 60 * 60 * 1000)
    }
  });
  // Isolated application in Edition 2
  const ev2App = await migratorPrisma.application.create({
    data: {
      eventId: ev2.id,
      ownerUserId: c1.id,
      contestantCode: `MK28-SEC-${runSuffix}`,
      fullName: 'Edition2 Hidden Applicant',
      applicationState: 'SUBMITTED',
      eligibilityState: 'PASSED',
      eligibilityVersionId: elig2.id,
      identityVerificationState: 'VERIFIED',
      reviewState: 'VERIFIED',
      currentDistrictId: bengaluru.id
    }
  });

  // Create encrypted assets for app1 (all 5 slots)
  const samplePng = createTestPngBuffer(240, 240);
  const pngSha = createHash('sha256').update(samplePng).digest('hex');
  const slots = ['CLOSE_UP', 'MID_LENGTH', 'FULL_LENGTH', 'NO_MAKEUP', 'IDENTITY_DOCUMENT'] as const;
  for (const slot of slots) {
    const asset = await migratorPrisma.applicationAsset.create({
      data: {
        applicationId: app1.id,
        eventId: ev1.id,
        slot,
        state: 'AVAILABLE_FOR_REVIEW',
        reviewState: 'PENDING_REVIEW'
      }
    });
    const relKey = `fs/${ev1.id}/${app1.id}/${asset.id}/v1.enc`;
    const sealed = encryptEnvelope(samplePng, publicKey, 'v1');
    const absPath = join(mediaRoot, relKey);
    await fs.mkdir(join(mediaRoot, `fs/${ev1.id}/${app1.id}/${asset.id}`), {
      recursive: true
    });
    await fs.writeFile(absPath, sealed.encryptedBuffer);
    const ver = await migratorPrisma.applicationAssetVersion.create({
      data: {
        assetId: asset.id,
        versionNumber: 1,
        storageKey: relKey,
        previewStorageKey: relKey,
        thumbnailStorageKey: relKey,
        detectedMimeType: 'image/png',
        sizeBytes: sealed.encryptedBuffer.length,
        sha256: pngSha,
        isEncrypted: true,
        wrappedDekBase64: sealed.wrappedDekBase64,
        previewWrappedDekBase64: sealed.wrappedDekBase64,
        thumbnailWrappedDekBase64: sealed.wrappedDekBase64,
        encryptionKeyVersion: 'v1',
        validationState: 'PASSED',
        scannerResult: 'CLAMAV_CLEAN',
        validatedAt: new Date()
      }
    });
    await migratorPrisma.applicationAsset.update({
      where: { id: asset.id },
      data: { currentVersionId: ver.id }
    });
  }

  // Assign portfolio & identity queues on app1
  await migratorPrisma.reviewAssignment.create({
    data: {
      eventId: ev1.id,
      applicationId: app1.id,
      assigneeUserId: portfolioInfo.userId,
      assignmentType: 'PORTFOLIO_REVIEW',
      assignedById: superInfo.userId,
      active: true
    }
  });
  await migratorPrisma.reviewAssignment.create({
    data: {
      eventId: ev1.id,
      applicationId: app1.id,
      assigneeUserId: idInfo.userId,
      assignmentType: 'IDENTITY_VERIFICATION',
      assignedById: superInfo.userId,
      active: true
    }
  });

  // Payment order & REQUESTED refund initiated by Super Admin (so Finance Manager can reject it)
  const po1 = await migratorPrisma.paymentOrder.create({
    data: {
      eventId: ev1.id,
      applicationId: app1.id,
      ownerUserId: c1.id,
      providerOrderId: `order_fs_${runSuffix}`,
      providerPaymentId: `pay_fs_${runSuffix}`,
      amountPaise: 295000,
      state: 'CAPTURED',
      feeVersionId: fee1.id,
      idempotencyKey: `idem_fs_${runSuffix}`,
      capturedAt: new Date()
    }
  });
  const pendingRefund = await migratorPrisma.paymentRefund.create({
    data: {
      paymentOrderId: po1.id,
      amountPaise: 50000,
      reason: 'Contested convenience fee discrepancy',
      state: 'REQUESTED',
      initiatedByUserId: superInfo.userId
    }
  });

  // Initial schedule milestone, privacy request & audit log
  const sched = await migratorPrisma.eventSchedule.create({
    data: {
      eventId: ev1.id,
      title: 'Bengaluru Regional Auditions',
      scheduleType: 'AUDITION',
      startsAt: new Date('2027-01-17T04:30:00.000Z'),
      endsAt: new Date('2027-01-17T12:30:00.000Z'),
      venueDetails: 'Bengaluru Palace Grounds',
      published: true
    }
  });
  const privReq = await migratorPrisma.privacyRequest.create({
    data: {
      userId: c2.id,
      requestType: 'CORRECTION',
      reason: 'Update district residence spelling',
      state: 'SUBMITTED'
    }
  });
  await migratorPrisma.auditLog.create({
    data: {
      actorUserId: superInfo.userId,
      actorType: 'ADMIN',
      eventId: ev1.id,
      action: 'EDITION_OPENED_FOR_ACCEPTANCE',
      entityType: 'EVENT',
      entityId: ev1.id,
      requestId: `req_seed_${runSuffix}`,
      source: 'REST_API'
    }
  });

  // Boot real NestJS API server
  const mod = await Test.createTestingModule({
    imports: [AppModule]
  })
    .overrideProvider(IDENTITY_VERIFIER)
    .useValue(new ControlledFirebaseVerifier())
    .compile();

  const app = mod.createNestApplication();
  configureApp(app);
  await app.listen(3100, '127.0.0.1');

  // Boot real Redis + BullMQ Workers (MediaValidation, Exports, Notifications, OutboxDispatcher)
  const bullPrefix = process.env.BULLMQ_PREFIX?.trim() || 'mk';
  const redisConn = new IORedis({
    host: process.env.REDIS_HOST,
    port: Number(process.env.REDIS_PORT),
    username: process.env.REDIS_USERNAME || undefined,
    password: process.env.REDIS_PASSWORD || undefined,
    maxRetriesPerRequest: null
  });

  const queues = new Map<string, Queue>([
    ['media-validation', new Queue('media-validation', { connection: redisConn, prefix: bullPrefix })],
    ['exports', new Queue('exports', { connection: redisConn, prefix: bullPrefix })],
    ['notifications', new Queue('notifications', { connection: redisConn, prefix: bullPrefix })]
  ]);
  const outbox = new OutboxDispatcherProcessor(workerPrisma, queues);
  const outboxTimer = setInterval(() => {
    void outbox.dispatchPending().catch(() => undefined);
  }, 250);

  const mediaProcessor = new MediaValidationProcessor(workerPrisma, {
    mediaRoot,
    publicMediaRoot,
    quarantineRoot,
    wrappingPublicKeyPem: publicKey,
    keyVersion: 'v1'
  });
  const exportsProcessor = new ExportsProcessor(workerPrisma, exportsRoot);
  const notificationsProcessor = new NotificationsProcessor(
    workerPrisma,
    {
      sendMulticast: async (tokens: string[]) => ({
        successCount: tokens.length,
        failureCount: 0,
        results: tokens.map((token) => ({ token, ok: true }))
      })
    },
    () => true
  );

  const mediaWorker = new Worker(
    'media-validation',
    async (job) => mediaProcessor.process(job.data),
    { connection: redisConn, prefix: bullPrefix }
  );
  const exportsWorker = new Worker(
    'exports',
    async (job) => exportsProcessor.process(job.data),
    { connection: redisConn, prefix: bullPrefix }
  );
  const notificationsWorker = new Worker(
    'notifications',
    async (job) => notificationsProcessor.process(job.data),
    { connection: redisConn, prefix: bullPrefix }
  );

  await fs.writeFile(
    STATE_FILE,
    JSON.stringify(
      {
        event1Id: ev1.id,
        event2Id: ev2.id,
        edition1Title: ev1.title,
        edition2Title: ev2.title,
        app1Id: app1.id,
        app2Id: app2.id,
        ev2AppId: ev2App.id,
        paymentOrder1Id: po1.id,
        pendingRefundId: pendingRefund.id,
        scheduleId: sched.id,
        privacyReqId: privReq.id,
        stage1Id: stage1.id,
        stage2Id: stage2.id,
        districts: { bengaluruId: bengaluru.id, mysuruId: mysuru.id },
        tokens: TOKENS,
        secrets: {
          superAdmin: superInfo.totpSecret,
          idVerifier: idInfo.totpSecret,
          financeMgr: financeInfo.totpSecret,
          notifMgr: notifInfo.totpSecret
        }
      },
      null,
      2
    )
  );

  console.log('MK_FULLSTACK_READY');

  const shutdown = async () => {
    clearInterval(outboxTimer);
    await Promise.all([
      mediaWorker.close(),
      exportsWorker.close(),
      notificationsWorker.close()
    ]).catch(() => undefined);
    for (const q of queues.values()) {
      await q.close().catch(() => undefined);
    }
    await redisConn.quit().catch(() => undefined);
    await app.close().catch(() => undefined);
    await migratorPrisma.$disconnect().catch(() => undefined);
    await workerPrisma.$disconnect().catch(() => undefined);
    await fs.rm(tempRoot, { recursive: true, force: true }).catch(() => undefined);
    process.exit(0);
  };

  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
