import { afterEach, describe, expect, it } from 'vitest';
import {
  getClientRuntimeConfig,
  getServerRuntimeConfig
} from '../../src/lib/runtime-config';

describe('Organizer Portal runtime configuration', () => {
  afterEach(() => {
    document.head.innerHTML = '';
  });

  it('reads allowlisted public values on the server and excludes server secrets', () => {
    const cfg = getServerRuntimeConfig({
      NODE_ENV: 'production',
      API_BASE_URL: 'https://api.misskarnataka.in/api/v1/',
      NEXT_PUBLIC_FIREBASE_API_KEY: 'pub-key',
      NEXT_PUBLIC_FIREBASE_PROJECT_ID: 'mk-prod',
      DATABASE_URL: 'postgresql://secret:secret@postgres:5432/mk',
      ADMIN_SESSION_SECRET: 'top-secret'
    });

    expect(cfg.apiBaseUrl).toBe('https://api.misskarnataka.in/api/v1');
    expect(cfg.firebase.apiKey).toBe('pub-key');
    expect(cfg.firebase.projectId).toBe('mk-prod');
    expect(JSON.stringify(cfg)).not.toContain('top-secret');
    expect(JSON.stringify(cfg)).not.toContain('postgresql://');
  });

  it('prefers <meta name="mk-runtime-config"> in browser client calls', () => {
    const meta = document.createElement('meta');
    meta.name = 'mk-runtime-config';
    meta.content = JSON.stringify({
      apiBaseUrl: 'https://staging-api.misskarnataka.in/api/v1',
      firebase: {
        apiKey: 'staging-fb-key',
        authDomain: 'staging.firebaseapp.com',
        projectId: 'mk-staging',
        appId: '1:123:web:abc'
      }
    });
    document.head.appendChild(meta);

    const cfg = getClientRuntimeConfig();
    expect(cfg.apiBaseUrl).toBe('https://staging-api.misskarnataka.in/api/v1');
    expect(cfg.firebase.apiKey).toBe('staging-fb-key');
    expect(cfg.firebase.projectId).toBe('mk-staging');
  });
});

