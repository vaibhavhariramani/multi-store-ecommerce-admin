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
 * Targeting by position within the dialog, in the same order the actual
 * textboxes appear (confirmed via that same snapshot: name, brand,
 * category, sku, price, offer price, currency, quantity - 8 in total),
 * is more reliable here than guessing at hint text, which isn't unique
 * (Price and Offer price share the hint "0.00").
 */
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
