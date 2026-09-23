import { defineConfig, devices } from '@playwright/test';

/**
 * Runs the sign-up -> onboarding -> dashboard flow against the real,
 * deployed production site - never the emulator. This creates a real
 * Firebase Auth account and real Firestore documents (Users, Shops,
 * StoreCodes, Storefront, Products) in the live project. See
 * tests/e2e/live-signup-onboarding.spec.ts's own header comment for how
 * cleanup is handled - there is no automated cleanup built into this
 * config/run; it's done manually right after, using the shop/product ids
 * the test itself prints to stdout.
 *
 * No `webServer` here on purpose - this hits the already-deployed
 * https://local-bazaar-admin-panel.web.app directly rather than building
 * and serving anything locally.
 */
export default defineConfig({
  testDir: './tests/e2e',
  testMatch: ['live-signup-onboarding.spec.ts', 'capture-screenshots.spec.ts'],
  timeout: 90_000,
  fullyParallel: false,
  retries: 0,
  use: {
    baseURL: 'https://local-bazaar-admin-panel.web.app',
    trace: 'retain-on-failure',
  },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
  ],
});
