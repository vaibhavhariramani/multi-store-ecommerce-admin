import { expect, Page } from '@playwright/test';

/**
 * Fills a Flutter-web semantics text field robustly. A plain
 * `locator.fill()` was observed to silently land on a field mid-rebuild
 * (the "Your name" field in sign-up came back empty with a "Required"
 * validation error even though `.fill()` didn't throw, on the first real
 * run of this suite) — clicking to focus first, then retrying fill+verify
 * until the value actually sticks, is what fixed it. This is a known
 * class of Flutter-web E2E flakiness (a widget rebuild can detach the
 * semantics node a locator already resolved), not a fixed delay guess.
 */
export async function fillField(page: Page, label: string, value: string) {
  const field = page.getByLabel(label, { exact: true });
  await field.click();
  await expect(async () => {
    await field.fill(value);
    await expect(field).toHaveValue(value);
  }).toPass({ timeout: 10_000 });
}

/**
 * The product create dialog's LabeledTextField widgets render each label
 * as a separate static-text sibling, not an associated <label> - the
 * textbox's own accessible name ends up being its hint text instead
 * (confirmed via a failed run's page snapshot: "Product name *" is a
 * plain text node, while its textbox's name is "e.g. Fresh Apples").
 * Targeting by position within the dialog is more reliable here than
 * guessing at hint text, which isn't unique (Price and Offer price share
 * the hint "0.00").
 *
 * Textbox order is now: name, brand, sku, price, offer price, quantity -
 * six of them. Category and Currency used to sit at indices 2 and 6 as
 * free-text fields; both are dropdowns now (see PRODUCT_FIELD below).
 */
/** Textbox positions inside the product dialog, by meaning. */
export const PRODUCT_FIELD = {
  name: 0,
  brand: 1,
  sku: 2,
  price: 3,
  offerPrice: 4,
  quantity: 5,
} as const;

/** How many textboxes the product dialog has once fully mounted. */
export const PRODUCT_TEXTBOX_COUNT = 6;

/**
 * Fills the whole product dialog: the six text fields plus the Category
 * dropdown. Currency is left at its default (INR).
 */
export async function fillProductDialog(
  page: Page,
  { name, sku, price, offerPrice, quantity, category }: {
    name: string;
    sku: string;
    price: string;
    offerPrice: string;
    quantity: string;
    category: string;
  },
) {
  // The dialog's fields don't all mount in one frame - filling by index
  // before the full set is present can land a fill on the wrong field as
  // indices shift under it (confirmed live).
  await expect(page.getByRole('dialog').getByRole('textbox')).toHaveCount(PRODUCT_TEXTBOX_COUNT, {
    timeout: 10_000,
  });

  await fillDialogFieldByIndex(page, PRODUCT_FIELD.name, name);
  await fillDialogFieldByIndex(page, PRODUCT_FIELD.sku, sku);
  await fillDialogFieldByIndex(page, PRODUCT_FIELD.price, price);
  await fillDialogFieldByIndex(page, PRODUCT_FIELD.offerPrice, offerPrice);
  await fillDialogFieldByIndex(page, PRODUCT_FIELD.quantity, quantity);

  await page.getByRole('button', { name: 'Select a category' }).click();
  await page.getByRole('button', { name: category, exact: true }).first().click();
}

export async function fillDialogFieldByIndex(page: Page, index: number, value: string) {
  const field = page.getByRole('dialog').getByRole('textbox').nth(index);
  await field.click();
  await expect(async () => {
    await field.fill(value);
    await expect(field).toHaveValue(value);
  }).toPass({ timeout: 10_000 });
}

/**
 * Fills and submits the onboarding wizard's "set your password" step.
 * Confirmed live (three separate runs, across both the emulator and
 * production suites): "Confirm password" can occasionally end up empty by
 * the time Continue is pressed, even though it verified correctly right
 * after being filled. set_password_step.dart owns plain, stable
 * TextEditingControllers with no code path that clears either field, so
 * this reads as a rare Flutter-web text-field state race rather than an
 * app bug - a fixed delay before filling Confirm password cut how often
 * it happens but didn't eliminate it, so this also detects the resulting
 * "Passwords don't match" validation error after submitting and retries
 * once instead of failing the whole run on a low-probability timing flake.
 */
export async function completeSetPasswordStep(page: Page, password: string) {
  await fillField(page, 'New password', password);
  await page.waitForTimeout(500);
  await fillField(page, 'Confirm password', password);
  await page.getByRole('button', { name: 'Continue' }).click();

  const mismatch = page.getByText("Passwords don't match");
  if (await mismatch.isVisible().catch(() => false)) {
    await fillField(page, 'Confirm password', password);
    await page.getByRole('button', { name: 'Continue' }).click();
  }
}

/**
 * The "what do you sell?" step (shop_type_step.dart). Each option is a
 * ChoiceCard, exposed to the accessibility tree as a single button named
 * after its label, so it's selected by role+name like any other button.
 * Selecting is what enables Continue, hence the two clicks.
 */
export async function chooseShopType(page: Page, type: string) {
  await expect(page.getByText('What do you sell?')).toBeVisible({ timeout: 15_000 });
  await page.getByRole('button', { name: type, exact: true }).click();
  await page.getByRole('button', { name: 'Continue' }).click();
}

/** Accessible names of every button currently in the page's a11y tree. */
async function buttonNames(page: Page): Promise<string[]> {
  return page
    .getByRole('button')
    .evaluateAll((els) => els.map((el) => el.getAttribute('aria-label') || el.textContent || ''));
}

/**
 * Clicks the first button that wasn't already on the page, ignoring the
 * wizard's own chrome. Used for the Country dropdown, whose menu items
 * come from live data (so they can't be named up front) and whose menu
 * is NOT exposed as its own `role=dialog` in Flutter's semantics tree -
 * "first button in the last dialog" quietly resolved to the wizard's
 * Back button once the redesign added one, silently walking the flow
 * backwards instead of failing.
 */
export async function clickFirstNewButton(page: Page, ignore: string[]) {
  let name: string | undefined;
  await expect(async () => {
    const names = await buttonNames(page);
    name = names.find((n) => n.trim().length > 0 && !ignore.some((i) => n.includes(i)));
    expect(name, `no new button appeared (saw: ${names.join(' | ')})`).toBeTruthy();
  }).toPass({ timeout: 10_000 });
  await page.getByRole('button', { name: name!, exact: true }).first().click();
  return name!;
}

/**
 * The region step (pick_region_step.dart): a Country dropdown, then the
 * markets under it as chips. Picks whichever country/region happen to be
 * first rather than hardcoding one, so this works against a live project
 * whose Regions collection this test doesn't control.
 */
export async function pickFirstRegion(page: Page) {
  await expect(page.getByText("Where's your shop?")).toBeVisible({ timeout: 15_000 });

  // Everything that is part of the wizard's own chrome rather than an
  // answer. "Country" also covers the dropdown's post-selection name
  // ("Country India"), so the only unmatched buttons left are real
  // choices - first the country menu's items, then the region chips.
  const chrome = ['Back', 'Continue', 'Country', 'Skip', 'later', 'Local Bazaar'];
  await page.getByRole('button', { name: 'Country' }).click();
  await clickFirstNewButton(page, chrome);
  await clickFirstNewButton(page, chrome);
  await page.getByRole('button', { name: 'Continue' }).click();
}
