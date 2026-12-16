import { initializeApp, getApps, type FirebaseApp } from 'firebase/app';
import { getAuth, type Auth } from 'firebase/auth';
import {
  initializeAppCheck,
  getToken,
  ReCaptchaV3Provider,
  type AppCheck,
} from 'firebase/app-check';
import { getClientRuntimeConfig } from './runtime-config';

function getFirebaseConfig() {
  return getClientRuntimeConfig().firebase;
}

export function isFirebaseClientConfigured(): boolean {
  const cfg = getFirebaseConfig();
  return Boolean(cfg.apiKey && cfg.projectId);
}

let cachedApp: FirebaseApp | null = null;
let cachedAuth: Auth | null = null;
let cachedAppCheck: AppCheck | null = null;

function ensureFirebaseApp(): FirebaseApp | null {
  const cfg = getFirebaseConfig();
  if (typeof window === 'undefined' || !cfg.apiKey || !cfg.projectId) {
    return null;
  }
  if (!cachedApp) {
    cachedApp = getApps().length > 0 ? getApps()[0] : initializeApp(cfg);
  }
  return cachedApp;
}

export function getFirebaseAuth(): Auth | null {
  const app = ensureFirebaseApp();
  if (!app) {
    return null;
  }
  if (!cachedAuth) {
    cachedAuth = getAuth(app);
  }
  return cachedAuth;
}

export async function getFirebaseAppCheckToken(): Promise<string | null> {
  const cfg = getFirebaseConfig();
  if (!cfg.appCheckSiteKey) {
    return null;
  }
  const app = ensureFirebaseApp();
  if (!app) {
    return null;
  }
  if (!cachedAppCheck) {
    cachedAppCheck = initializeAppCheck(app, {
      provider: new ReCaptchaV3Provider(cfg.appCheckSiteKey),
      isTokenAutoRefreshEnabled: true,
    });
  }
  try {
    const result = await getToken(cachedAppCheck, false);
    return result.token || null;
  } catch {
    return null;
  }
}
