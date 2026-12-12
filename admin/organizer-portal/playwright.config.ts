import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './tests/e2e',
  timeout: 45_000,
  expect: {
    timeout: 10_000,
  },
  use: {
    baseURL: 'http://localhost:3001',
    trace: 'retain-on-failure',
  },
  webServer: {
    command:
      'cp -r .next/static .next/standalone/apps/admin/organizer-portal/.next/static && cp -r public .next/standalone/apps/admin/organizer-portal/public && PORT=3001 HOSTNAME=localhost node .next/standalone/apps/admin/organizer-portal/server.js',
    url: 'http://localhost:3001/login',
    reuseExistingServer: !process.env.CI,
    timeout: 30_000,
  },
});
