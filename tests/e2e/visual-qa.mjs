/**
 * Visual QA only - logs in and screenshots real screens so the redesign
 * can be checked against what actually renders. Read-only: it navigates
 * and captures, it never creates or edits data.
 *
 * Credentials come from the environment so they are never written to a
 * file:
 *   LB_EMAIL=... LB_PASSWORD=... node tests/e2e/_visual-qa.mjs
 */
import { chromium } from '@playwright/test';

const EMAIL = process.env.LB_EMAIL;
const PASSWORD = process.env.LB_PASSWORD;
const BASE = 'https://local-bazaar-admin-panel.web.app';

if (!EMAIL || !PASSWORD) {
  console.error('Set LB_EMAIL and LB_PASSWORD.');
  process.exit(1);
}

const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
page.on('pageerror', (err) => console.log('PAGEERROR:', String(err).slice(0, 200)));

await page.goto(`${BASE}/login`);
await page.waitForTimeout(7000);

// .fill() silently no-ops on the obscured password field here, so each
// field is typed with real key events and verified before moving on.
async function typeInto(index, value) {
  const field = page.getByRole('textbox').nth(index);
  for (let attempt = 0; attempt < 4; attempt++) {
    await field.click();
    await page.keyboard.press('Control+A');
    await page.keyboard.press('Backspace');
    await page.keyboard.type(value, { delay: 25 });
    await page.waitForTimeout(400);
    if ((await field.inputValue().catch(() => '')) === value) return;
  }
  throw new Error(`could not type into field ${index}`);
}

await typeInto(0, EMAIL);
await typeInto(1, PASSWORD);
await page.screenshot({ path: 'test-results/qa-00-login.png' });

await page.getByRole('button', { name: 'Login to Continue' }).click();

try {
  await page.getByRole('button', { name: 'Dashboard' }).waitFor({ timeout: 45000 });
} catch (e) {
  await page.screenshot({ path: 'test-results/qa-login-failed.png' });
  throw e;
}
await page.waitForTimeout(6000);
await page.screenshot({ path: 'test-results/qa-01-dashboard.png' });

// Scroll the dashboard to see the chart and alerts below the fold.
await page.mouse.wheel(0, 700);
await page.waitForTimeout(1500);
await page.screenshot({ path: 'test-results/qa-02-dashboard-lower.png' });

const sections = ['Products', 'Orders', 'Customers', 'Billing'];
for (const name of sections) {
  try {
    const item = page.getByRole('button', { name, exact: true }).first();
    if (!(await item.isVisible().catch(() => false))) {
      console.log(`skip ${name} - not in nav for this role`);
      continue;
    }
    await item.click();
    await page.waitForTimeout(6000);
    await page.screenshot({ path: `test-results/qa-${name.toLowerCase()}.png` });
    console.log(`captured ${name}`);
  } catch (e) {
    console.log(`failed ${name}: ${String(e).slice(0, 120)}`);
  }
}

// Mobile view of the dashboard.
await page.setViewportSize({ width: 390, height: 844 });
await page.waitForTimeout(3000);
await page.screenshot({ path: 'test-results/qa-mobile.png' });

console.log('done');
await browser.close();
