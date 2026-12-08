import { defineConfig, devices } from '@playwright/test';

// PORT lets two runs share a machine; PLAYWRIGHT_CHROMIUM_PATH lets a machine with a preinstalled
// Chromium skip `playwright install`.
const port = Number(process.env.PORT ?? 4300);
const chromiumPath = process.env.PLAYWRIGHT_CHROMIUM_PATH;

export default defineConfig({
  testDir: '.',
  // One tsconfig for every spec: its `paths` map the Atlassian-internal imports to shim/. (The
  // vendored upstream/packages/core/tsconfig.json is test data for external-files.spec.ts.)
  tsconfig: './tsconfig.json',
  testMatch: ['upstream/**/*.spec.{ts,tsx}', 'ember/**/*.spec.ts'],
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  workers: process.env.CI ? 2 : undefined,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  outputDir: 'test-results',
  use: {
    baseURL: `http://localhost:${port}`,
    trace: 'off',
  },
  projects: [
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        ...(chromiumPath ? { launchOptions: { executablePath: chromiumPath } } : {}),
      },
    },
    { name: 'firefox', use: { ...devices['Desktop Firefox'] } },
    { name: 'webkit', use: { ...devices['Desktop Safari'] } },
  ],
  webServer: {
    command: `pnpm --filter=ember-examples run dev --port ${port} --strictPort`,
    url: `http://localhost:${port}/`,
    reuseExistingServer: !process.env.CI,
    timeout: 120_000,
  },
});
