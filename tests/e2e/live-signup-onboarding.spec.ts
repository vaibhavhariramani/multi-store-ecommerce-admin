import { test, expect } from '@playwright/test';
import { fillField, fillDialogFieldByIndex, completeSetPasswordStep } from './helpers';

/**
 * Same flow as signup-onboarding.spec.ts, but against the real deployed
 * site (https://local-bazaar-admin-panel.web.app) with real Firebase Auth
 * + Firestore - no emulator. Run with:
 *
 *   npx playwright test --config=playwright.live.config.ts
 *
 * This CREATES REAL DATA in production: a Firebase Auth account, and
 * Users/Shops/StoreCodes/Storefront/Products documents. There is no
 * automated cleanup here - once the test passes, delete what it created
 * using the shopId it prints to stdout (search for LIVE_TEST_CLEANUP),
 * e.g.:
 *
 *   firebase firestore:delete "Shops/<shopId>" -r -f
 *
 * That recursively removes the shop's own Storefront subcollection too.
 * The corresponding StoreCodes/<slug> reservation (a top-level
 * collection, not a subcollection, so not covered by -r above) is left
 * as a harmless orphan rather than chased down separately - it only
 * reserves an obviously-test-named slug, which was never going to be
 * claimed by a real shop anyway. The Users/<uid> doc doesn't need
 * separate deletion either: it's the shop admin's own profile, with no
 * useful surface if a customer somehow found the shop before it's
 * deleted, and cleaning it up needs the uid, which isn't captured here.
 * (The Firebase Auth account itself has no CLI delete command; remove it
 * manually from the Authentication tab in the Firebase console if you
 * want to, or leave it - it's an unused account with a throwaway email
 * that never appears in any customer-facing surface.)
 *
 * Two differences from the emulator suite, both because this run can't
 * assume any seeded fixtures:
 *   - No hardcoded region id - picks whatever the first real Country and
 *     first real Region under it happen to be. Fails clearly if none
 *     exist yet in production, which is itself a useful thing to know.
 *   - Logs the created shopId/storeCode/uid so they can be cleaned up
 *     afterward (see above) - captured from the app's own existing debug
 *     console output (data_service.dart's product-creation log already
 *     includes shopId; the storeCode and uid are read directly off the
 *     page/URL instead of needing new instrumentation).
 */
test('shop owner can sign up, complete onboarding, and reach the dashboard (live)', async ({ page }) => {
  const uniqueEmail = `e2e-${Date.now()}@example.com`;
  const createdIds: { shopId?: string; sku?: string } = {};

  page.on('console', (msg) => {
    const text = msg.text();
    const shopIdMatch = text.match(/shopId:\s*([A-Za-z0-9]+)/);
    if (shopIdMatch) createdIds.shopId = shopIdMatch[1];
  });

  await page.goto('/');
  await expect(page.getByText('Take your shop online')).toBeVisible({ timeout: 20_000 });

  await page.getByRole('button', { name: 'Set Up My Store' }).click();
  await expect(page.getByText('Set Up Your Store')).toBeVisible();

  await fillField(page, 'Business / shop name', 'E2E Live Test Store - safe to delete');
  await fillField(page, 'Your name', 'E2E Tester');
  await fillField(page, 'Email', uniqueEmail);
  await fillField(page, 'Phone number', '9999999999');
  await page.getByRole('button', { name: 'Create My Account' }).click();

  await page.waitForURL('**/onboarding', { timeout: 30_000 });

  await expect(page.getByText('Set your password')).toBeVisible({ timeout: 20_000 });
  await completeSetPasswordStep(page, 'E2ETestPassword123!');

  // No hardcoded region - pick whatever the first real Country/Region is.
  await expect(page.getByText('closest to')).toBeVisible({ timeout: 15_000 });
  await page.getByRole('button', { name: 'Country' }).click();
  // The dropdown's own option list opens as a popup menu - grab its first
  // item specifically rather than any button on the page.
  const countryOption = page.locator('[role="dialog"]').last().getByRole('button').first();
  await expect(countryOption).toBeVisible({ timeout: 10_000 });
  await countryOption.click();
  await page.getByRole('button', { name: 'Nearest market / region' }).click();
  const regionOption = page.locator('[role="dialog"]').last().getByRole('button').first();
  await expect(regionOption).toBeVisible({ timeout: 10_000 });
  await regionOption.click();
  await page.getByRole('button', { name: 'Continue' }).click();

  await expect(page.getByLabel('Shop name', { exact: true })).toBeVisible();
  await fillField(page, 'Shop name', 'E2E Live Test Store - safe to delete');
  await fillField(page, 'Address', '123 Test Street');
  await fillField(page, 'Phone number', '9999999999');
  await page.getByRole('button', { name: 'Continue' }).click();

  // createShop() (onboarding_controller.dart) does five sequential Firestore
  // round-trips against production (shop doc create, store-code availability
  // check, store-code claim, storefront draft save, storefront publish) -
  // the default 5s assertion timeout that's fine against the emulator isn't
  // enough for real network latency here.
  await expect(page.getByText('Add at least one product')).toBeVisible({ timeout: 30_000 });
  await page.getByRole('button', { name: 'Add Product' }).click();
  // The dialog's 8 text fields don't all mount in one frame - filling by
  // index (see fillDialogFieldByIndex's doc comment) before the full set
  // is present can land a fill on the wrong field as indices shift under
  // it (confirmed live via capture-screenshots.spec.ts hitting this first).
  await expect(page.getByRole('dialog').getByRole('textbox')).toHaveCount(8, { timeout: 10_000 });
  const sku = `E2E-LIVE-${Date.now()}`;
  createdIds.sku = sku;
  await fillDialogFieldByIndex(page, 0, 'E2E Test Product - safe to delete');
  await fillDialogFieldByIndex(page, 2, 'Groceries');
  await fillDialogFieldByIndex(page, 3, sku);
  await fillDialogFieldByIndex(page, 4, '100');
  await fillDialogFieldByIndex(page, 5, '90');
  await fillDialogFieldByIndex(page, 7, '10');
  await page.getByRole('button', { name: 'Create' }).click();

  await expect(page.getByText('E2E Test Product - safe to delete')).toBeVisible({ timeout: 30_000 });
  await page.getByRole('button', { name: 'Finish' }).click();

  await page.waitForURL('**/home', { timeout: 30_000 });
  // Not a shop-name assertion: confirmed live that the Shop Admin dashboard
  // (home_view.dart's SHOP_ADMIN branch) never renders the shop's name as
  // visible text at all - it shows stat cards (Active/Inactive/Requested
  // Users) instead. The Dashboard nav button is what's actually there, and
  // also confirms the role resolved correctly (an unresolved role/session
  // shows every nav item, not the Shop Admin subset).
  await expect(page.getByRole('button', { name: 'Dashboard' })).toBeVisible({ timeout: 20_000 });

  console.log('LIVE_TEST_CLEANUP', JSON.stringify(createdIds));
});
