/**
 * Adds markets (Firestore `Regions` docs) that shop owners can pick
 * during onboarding.
 *
 * Why this exists: nothing in the admin panel can create a Region yet -
 * `firestore.rules` restricts writes to a platform admin, and no screen
 * offers it - so the only markets available to new shop owners are the
 * ones already in the database. Onboarding reads this collection
 * directly (see OnboardingController._loadRegions).
 *
 * Field shape matches the documents already in the live collection:
 *   Region            the city            e.g. "Galway"
 *   RegionMarketName  the market itself   e.g. "Eyre Square Market"
 *   Country           used to group markets in onboarding's country step
 *   ShopsList         shops in this region (starts empty)
 *   RegionHeadID      uid of the region admin, if one is assigned
 *
 * `Country` is the field the onboarding country dropdown groups by. The
 * documents currently in production don't have it, which is why that
 * dropdown had nothing in it - anything seeded here should include it.
 *
 * Usage:
 *   1. Get a service account key:
 *      Firebase console > Project settings > Service accounts >
 *      "Generate new private key"
 *   2. export GOOGLE_APPLICATION_CREDENTIALS=/path/to/key.json
 *   3. node scripts/seed-regions.mjs            # shows what it would do
 *      node scripts/seed-regions.mjs --write    # actually writes
 *
 * Re-running is safe: a market with the same city + market name is
 * skipped rather than duplicated.
 */
import admin from 'firebase-admin';

const MARKETS = [
  { Country: 'Ireland', Region: 'Galway', RegionMarketName: 'Galway Market' },
  { Country: 'Ireland', Region: 'Dublin', RegionMarketName: 'Dublin Market' },
  { Country: 'Ireland', Region: 'Cork', RegionMarketName: 'Cork Market' },
  { Country: 'Ireland', Region: 'Shannon', RegionMarketName: 'Shannon Market' },
];

const write = process.argv.includes('--write');

admin.initializeApp({ credential: admin.credential.applicationDefault() });
const db = admin.firestore();

const existing = await db.collection('Regions').get();
const seen = new Set(
  existing.docs.map((d) => `${d.data().Region ?? ''}|${d.data().RegionMarketName ?? ''}`),
);

console.log(`${existing.size} region(s) already in the database.`);
if (!write) console.log('Dry run - pass --write to apply.\n');

for (const market of MARKETS) {
  const key = `${market.Region}|${market.RegionMarketName}`;
  if (seen.has(key)) {
    console.log(`skip   ${market.RegionMarketName} (${market.Region}) - already exists`);
    continue;
  }
  if (write) {
    await db.collection('Regions').add({ ...market, ShopsList: [], RegionHeadID: '' });
  }
  console.log(`${write ? 'added ' : 'would add'} ${market.RegionMarketName} (${market.Region})`);
}

// Existing docs predate the Country field; without it they can't be
// grouped under a country, so onboarding shows them ungrouped.
const missingCountry = existing.docs.filter((d) => !d.data().Country);
if (missingCountry.length > 0) {
  console.log(
    `\n${missingCountry.length} existing region(s) have no Country field: ` +
      missingCountry.map((d) => d.data().Region || d.id).join(', ') +
      '\nAdd one to each if you want them grouped by country during onboarding.',
  );
}

console.log('\nDone.');
process.exit(0);
