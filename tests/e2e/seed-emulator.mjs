// Seeds the Firestore emulator with one Regions doc so the onboarding
// wizard's "pick your nearest market" step (see
// lib/app/landing/onboarding/onboarding_controller.dart) has something to
// select. Talks to the *emulator* only - FIRESTORE_EMULATOR_HOST below
// redirects the Admin SDK away from the real project before anything else
// runs, regardless of what real credentials might otherwise be on this
// machine.
import admin from 'firebase-admin';

const PROJECT_ID = 'vaibhav-s-ecommerce-app';
export const E2E_REGION_ID = 'E2E-Test-Market';

process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = 'localhost:9099';

export async function seed() {
  if (!admin.apps.length) {
    admin.initializeApp({ projectId: PROJECT_ID });
  }
  const db = admin.firestore();
  await db.collection('Regions').doc(E2E_REGION_ID).set({
    Country: 'India',
    RegionHeadID: '',
    ShopsList: [],
  });
  console.log(`Seeded Regions/${E2E_REGION_ID} in the Firestore emulator.`);
}

// Only runs the seed when this file is executed directly
// (`npm run e2e:seed`), not when imported by global-setup.mjs.
if (import.meta.url === `file://${process.argv[1]}`) {
  seed().then(() => process.exit(0));
}
