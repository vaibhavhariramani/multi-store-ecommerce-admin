import { test, expect } from '@playwright/test';
import { fillField, fillDialogFieldByIndex, clickFirstNewButton } from './helpers';

/**
 * Not a pass/fail test - walks the same sign-up -> onboarding -> dashboard
 * flow as live-signup-onboarding.spec.ts against the real deployed site,
 * screenshotting each step for the README and the landing page's own "how
 * it works" section (docs/screenshots/onboarding/*.png, referenced
 * directly by both - see pubspec.yaml's asset declaration).
 *
 * Run with:
 *   npx playwright test capture-screenshots --config=playwright.live.config.ts
 *
 * Like the live E2E test, this creates one real (harmless, clearly-named)
 * shop in production - clean it up afterward the same way, using the
 * shopId logged as SCREENSHOT_CLEANUP.
 */
test('capture onboarding screenshots (live)', async ({ page }) => {
  const uniqueEmail = `screenshots-${Date.now()}@example.com`;
  const createdIds: { shopId?: string } = {};

  page.on('console', (msg) => {
    const shopIdMatch = msg.text().match(/shopId:\s*([A-Za-z0-9]+)/);
    if (shopIdMatch) createdIds.shopId = shopIdMatch[1];
  });

  await page.goto('/');
  await expect(page.getByText('Take your shop online')).toBeVisible({ timeout: 20_000 });
  await page.screenshot({ path: 'docs/screenshots/onboarding/01-landing-page.png' });

  await page.getByRole('button', { name: 'Set Up My Store' }).click();
  await expect(page.getByText('Set Up Your Store')).toBeVisible();

  await fillField(page, 'Business / shop name', 'Rina\'s Fresh Grocers');
  await fillField(page, 'Your name', 'Rina Kapoor');
  await fillField(page, 'Email', uniqueEmail);
  await fillField(page, 'Phone number', '9876543210');
  await page.screenshot({ path: 'docs/screenshots/onboarding/02-sign-up.png' });
  await page.getByRole('button', { name: 'Create My Account' }).click();

  await page.waitForURL('**/onboarding', { timeout: 30_000 });

  await expect(page.getByText('Pick a password')).toBeVisible({ timeout: 20_000 });
  await fillField(page, 'New password', 'DemoPassword123!');
  // Confirmed live: filling "Confirm password" immediately after "New
  // password" can occasionally race a rebuild that clears it (the field
  // came back empty with a "Passwords don't match" error on one run) -
  // a short settle wait avoids the race outright.
  await page.waitForTimeout(500);
  await fillField(page, 'Confirm password', 'DemoPassword123!');
  await page.screenshot({ path: 'docs/screenshots/onboarding/03-set-password.png' });
  await page.getByRole('button', { name: 'Continue' }).click();

  // See completeSetPasswordStep's doc comment in helpers.ts - not used
  // here since this test also needs a screenshot mid-step, but the same
  // rare "Confirm password ends up empty" race applies.
  const mismatch = page.getByText("Passwords don't match");
  if (await mismatch.isVisible().catch(() => false)) {
    await fillField(page, 'Confirm password', 'DemoPassword123!');
    await page.getByRole('button', { name: 'Continue' }).click();
  }

  // The personalization step - what do you sell?
  await expect(page.getByText('What do you sell?')).toBeVisible({ timeout: 15_000 });
  await page.getByRole('button', { name: 'Grocery', exact: true }).click();
  await page.screenshot({ path: 'docs/screenshots/onboarding/04-shop-type.png' });
  await page.getByRole('button', { name: 'Continue' }).click();

  // Region picking is shared with the E2E suite (see pickFirstRegion),
  // but inlined here so the screenshot lands before Continue is pressed.
  await expect(page.getByText("Where's your shop?")).toBeVisible({ timeout: 15_000 });
  const chrome = ['Back', 'Continue', 'Country', 'Skip', 'later', 'Local Bazaar'];
  await page.getByRole('button', { name: 'Country' }).click();
  await clickFirstNewButton(page, chrome);
  await clickFirstNewButton(page, chrome);
  await page.screenshot({ path: 'docs/screenshots/onboarding/05-pick-region.png' });
  await page.getByRole('button', { name: 'Continue' }).click();

  await expect(page.getByLabel('Shop name', { exact: true })).toBeVisible();
  await fillField(page, 'Shop name', 'Rina\'s Fresh Grocers');
  await fillField(page, 'Address', '14 Market Road, Jaipur');
  await fillField(page, 'Phone number', '9876543210');
  await page.screenshot({ path: 'docs/screenshots/onboarding/06-shop-details.png' });
  await page.getByRole('button', { name: 'Continue' }).click();

  await expect(page.getByText('Put something on the shelves')).toBeVisible({ timeout: 30_000 });
  await page.screenshot({ path: 'docs/screenshots/onboarding/07-empty-shelf.png' });
  await page.getByRole('button', { name: 'Add Product', exact: true }).click();
  // The dialog's 8 text fields don't all mount in one frame - filling by
  // index (see fillDialogFieldByIndex's doc comment) before the full set
  // is present can land a fill on the wrong field as indices shift under
  // it. Confirmed live: without this wait, "60" landed briefly on Brand
  // before a later retry corrected Price, but Offer price never got a
  // retry and was left empty, blocking the dialog's own validation.
  await expect(page.getByRole('dialog').getByRole('textbox')).toHaveCount(8, { timeout: 10_000 });
  const sku = `DEMO-${Date.now()}`;
  await fillDialogFieldByIndex(page, 0, 'Fresh Tomatoes (1kg)');
  await fillDialogFieldByIndex(page, 2, 'Groceries');
  await fillDialogFieldByIndex(page, 3, sku);
  await fillDialogFieldByIndex(page, 4, '60');
  await fillDialogFieldByIndex(page, 5, '49');
  await fillDialogFieldByIndex(page, 7, '25');
  await page.screenshot({ path: 'docs/screenshots/onboarding/08-add-product.png' });
  await page.getByRole('button', { name: 'Create' }).click();

  await expect(page.getByText('Fresh Tomatoes (1kg)')).toBeVisible({ timeout: 30_000 });
  await page.screenshot({ path: 'docs/screenshots/onboarding/09-product-added.png' });
  await page.getByRole('button', { name: 'Finish' }).click();

  // The first-win reveal builds itself in with a stagger - wait for the
  // last tile before capturing, or the screenshot catches it mid-animation.
  await expect(page.getByText("you're open")).toBeVisible({ timeout: 20_000 });
  await expect(page.getByText('A dashboard set up for you')).toBeVisible({ timeout: 10_000 });
  await page.waitForTimeout(600);
  await page.screenshot({ path: 'docs/screenshots/onboarding/10-first-win.png' });
  await page.getByRole('button', { name: 'Go to My Dashboard' }).click();

  await page.waitForURL('**/home', { timeout: 30_000 });
  await expect(page.getByRole('button', { name: 'Dashboard' })).toBeVisible({ timeout: 20_000 });
  // Give the dashboard's own data widgets (stat cards, etc.) a moment to
  // settle before the final screenshot, same as a real first-time visitor
  // would briefly see a loading state.
  await page.waitForTimeout(1500);
  await page.screenshot({ path: 'docs/screenshots/onboarding/11-dashboard.png' });

  console.log('SCREENSHOT_CLEANUP', JSON.stringify(createdIds));
});
