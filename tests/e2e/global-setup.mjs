import { seed } from './seed-emulator.mjs';

// Runs once, after Playwright's webServer (the emulator suite) is
// confirmed reachable at http://localhost:5000, but the Firestore/Auth
// emulator ports can take a moment longer to finish initializing than the
// hosting port does - the short delay plus retry below absorbs that
// instead of racing it.
export default async function globalSetup() {
  const attempts = 5;
  for (let i = 1; i <= attempts; i += 1) {
    try {
      await seed();
      return;
    } catch (e) {
      if (i === attempts) throw e;
      await new Promise((resolve) => setTimeout(resolve, 2000));
    }
  }
}
