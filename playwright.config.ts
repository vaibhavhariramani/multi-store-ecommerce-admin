import { defineConfig, devices } from '@playwright/test';

/**
 * Runs the sign-up → onboarding → dashboard flow against the Firebase
 * Emulator Suite (Auth + Firestore), never the live project — see
 * lib/main.dart's `USE_EMULATOR` dart-define. `webServer` starts the
 * emulators (which also serve the already-built Flutter web bundle via
 * the hosting emulator, per firebase.json's `emulators.hosting`), and
 * `globalSetup` seeds one Regions doc once the emulators are reachable
 * (see tests/e2e/seed-emulator.mjs) so the onboarding wizard's "pick your
 * market" step has something to select.
 *
 * Prerequisites (see package.json scripts):
 *   npm run e2e:build   # flutter build web --dart-define=USE_EMULATOR=true
 *   npm run e2e         # starts emulators, seeds, runs this config
 */
export default defineConfig({
  testDir: './tests/e2e',
  // Documentation screenshots only make sense against the real deployed
  // site (see playwright.live.config.ts) - the emulator run's known
  // Auth-Emulator-plus-reload race (see signup-onboarding.spec.ts) would
  // put a wrong "Unknown role" dashboard screenshot into the docs.
  testIgnore: 'capture-screenshots.spec.ts',
  timeout: 60_000,
  fullyParallel: false,
  retries: 0,
  globalSetup: './tests/e2e/global-setup.mjs',
  use: {
    baseURL: 'http://localhost:5000',
    trace: 'retain-on-failure',
  },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
  ],
  webServer: {
    // Uses the real project id (from .firebaserc) so firebase.json's
    // target-based hosting config (admin-panel/local-bazaar-admin)
    // resolves correctly - the emulator suite is still entirely local and
    // in-memory regardless of which project id it's told to impersonate;
    // this never touches the actual cloud project. Scoped to the
    // admin-panel target specifically since firebase.json declares two
    // hosting targets and the emulator needs to know which one to serve
    // (both point at the same build/web output, so either would do).
    command: 'firebase emulators:start --only auth,firestore,hosting:admin-panel',
    url: 'http://localhost:5000',
    reuseExistingServer: !process.env.CI,
    timeout: 120_000,
  },
});
