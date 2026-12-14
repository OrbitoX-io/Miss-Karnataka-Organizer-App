export interface PublicRuntimeConfig {
  apiBaseUrl: string;
  firebase: {
    apiKey?: string;
    authDomain?: string;
    projectId?: string;
    appId?: string;
    appCheckSiteKey?: string;
  };
}

const DEFAULT_API_BASE_URL = 'http://localhost:3000/api/v1';

function normalizeApiBaseUrl(raw?: string | null): string {
  const trimmed = raw?.trim();
  if (!trimmed) {
    return DEFAULT_API_BASE_URL;
  }
  return trimmed.replace(/\/$/, '');
}

function cleanOptional(raw?: string | null): string | undefined {
  const trimmed = raw?.trim();
  return trimmed && trimmed.length > 0 ? trimmed : undefined;
}

/**
 * Reads strictly allowlisted public client configuration on the server at request time.
 * Never reads or forwards server-only secrets.
 */
export function getServerRuntimeConfig(env: NodeJS.ProcessEnv = process.env): PublicRuntimeConfig {
  return {
    apiBaseUrl: normalizeApiBaseUrl(env.NEXT_PUBLIC_API_BASE_URL || env.API_BASE_URL),
    firebase: {
      apiKey: cleanOptional(env.NEXT_PUBLIC_FIREBASE_API_KEY),
      authDomain: cleanOptional(env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN),
      projectId: cleanOptional(env.NEXT_PUBLIC_FIREBASE_PROJECT_ID),
      appId: cleanOptional(env.NEXT_PUBLIC_FIREBASE_APP_ID),
      appCheckSiteKey: cleanOptional(env.NEXT_PUBLIC_FIREBASE_APP_CHECK_SITE_KEY),
    },
  };
}

/**
 * Resolves public runtime config in browser or test/SSR contexts.
 * Prefers server-injected <meta name="mk-runtime-config"> when running in the browser.
 */
export function getClientRuntimeConfig(): PublicRuntimeConfig {
  if (typeof document !== 'undefined') {
    const meta = document.querySelector('meta[name="mk-runtime-config"]');
    const raw = meta?.getAttribute('content');
    if (raw) {
      try {
        const parsed = JSON.parse(raw) as Partial<PublicRuntimeConfig>;
        return {
          apiBaseUrl: normalizeApiBaseUrl(parsed.apiBaseUrl),
          firebase: {
            apiKey: cleanOptional(parsed.firebase?.apiKey),
            authDomain: cleanOptional(parsed.firebase?.authDomain),
            projectId: cleanOptional(parsed.firebase?.projectId),
            appId: cleanOptional(parsed.firebase?.appId),
            appCheckSiteKey: cleanOptional(parsed.firebase?.appCheckSiteKey),
          },
        };
      } catch {
        // Fall through to build-time env vars
      }
    }
  }

  return {
    apiBaseUrl: normalizeApiBaseUrl(
      process.env.NEXT_PUBLIC_API_BASE_URL ||
        (typeof document === 'undefined' ? process.env.API_BASE_URL : undefined),
    ),
    firebase: {
      apiKey: cleanOptional(process.env.NEXT_PUBLIC_FIREBASE_API_KEY),
      authDomain: cleanOptional(process.env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN),
      projectId: cleanOptional(process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID),
      appId: cleanOptional(process.env.NEXT_PUBLIC_FIREBASE_APP_ID),
      appCheckSiteKey: cleanOptional(process.env.NEXT_PUBLIC_FIREBASE_APP_CHECK_SITE_KEY),
    },
  };
}
