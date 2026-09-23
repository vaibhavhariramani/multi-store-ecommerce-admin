# E2E tests

Runs the sign-up → onboarding → dashboard flow against the Firebase
Emulator Suite — never the live project.

## First-time setup

```bash
npm install
npx playwright install chromium
```

## Running

```bash
npm run e2e:build   # flutter build web --dart-define=USE_EMULATOR=true
npm run e2e         # starts the emulators, seeds test data, runs the suite
```

`npm run e2e` starts `firebase emulators:start` itself (see
`playwright.config.ts`'s `webServer`) and tears it down after. If you want
the emulators running in a separate terminal instead (e.g. to poke around
the Emulator UI at `http://localhost:4000` while debugging), start them
yourself first and Playwright will reuse the already-running instance
locally (`reuseExistingServer` is only disabled in CI).

## Known rough edges

This suite hasn't been run against a real browser yet — see the caveat
comment at the top of `signup-onboarding.spec.ts`. The most likely thing
to need adjustment after a first run is the two required date-picker
fields in the "add a product" step.
