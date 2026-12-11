// Captures the README screenshots at 2x from the demo build.
//
// 1. Build the web app in emulator mode with placeholder Firebase options:
//      cp tool/ci/firebase_options_stub.dart lib/firebase_options.dart
//      flutter build web --release --dart-define=USE_EMULATOR=true
//      cp -r tool/seed/images build/web/demo-images
// 2. Start the emulators, serving build/web on port 8600 (see docker/firebase.json),
//    or simply run the Docker image, which does all of this:
//      docker run --rm -p 8600:8600 -p 9099:9099 -p 8080:8080 ghcr.io/vaibhavhariramani/multi-store-ecommerce-admin
// 3. Seed (the Docker image seeds itself):
//      (cd tool/seed && npm ci && SEED_IMAGE_BASE=http://localhost:8600/demo-images npm run seed)
// 4. (cd tool/screenshots && npm install && npx playwright install chromium && npm run capture)
//
// APP_URL          where the demo build is served (default http://localhost:8600/)
// OUT_DIR          output folder (default ../../docs/screenshots)
// FIREBASE_JS_DIR  optional: folder holding firebase-<version>/node_modules/firebase
//                  packages, for machines that cannot reach www.gstatic.com.

import { chromium } from 'playwright';
import { mkdirSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const APP_URL = (process.env.APP_URL ?? 'http://localhost:8600/').replace(/\/?$/, '/');
const OUT = resolve(process.env.OUT_DIR ?? fileURLToPath(new URL('../../docs/screenshots', import.meta.url)));
const FIREBASE_JS_DIR = process.env.FIREBASE_JS_DIR;
const OWNER = { email: 'owner@example.com', password: 'demo1234' };
mkdirSync(OUT, { recursive: true });

const browser = await chromium.launch();

async function session({ dark = false, width = 1440, height = 900 } = {}) {
  const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: 2 });
  if (FIREBASE_JS_DIR) {
    await context.route('https://www.gstatic.com/firebasejs/**', (route) => {
      const [version, file] = route.request().url().split('/').slice(-2);
      route.fulfill({ path: `${FIREBASE_JS_DIR}/firebase-${version}/node_modules/firebase/${file}`, contentType: 'application/javascript' });
    });
  }
  // The admin panel keeps its theme choice (Settings > Dark mode) in GetStorage,
  // which is localStorage on the web.
  if (dark) {
    await context.addInitScript(() => {
      const box = JSON.parse(localStorage.getItem('GetStorage') || '{}');
      box.themeMode = 'dark';
      localStorage.setItem('GetStorage', JSON.stringify(box));
    });
  }
  const page = await context.newPage();
  await page.goto(`${APP_URL}login`);
  await page.waitForTimeout(8000);
  // Hide the Firebase SDK's "running in emulator mode" strip: it is not part of the app.
  await page.addStyleTag({ content: '.firebase-emulator-warning{display:none!important}' });
  return { context, page };
}

async function shot(page, name, wait = 2500) {
  await page.mouse.move(1, 1);
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForTimeout(wait);
  await page.screenshot({ path: `${OUT}/${name}.jpg`, type: 'jpeg', quality: 82 });
  console.log('saved', name);
}

// Flutter text fields: click, select all, type key by key (fill() is unreliable).
async function typeInto(page, label, text) {
  await page.locator(`input[aria-label="${label}"]`).click();
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.type(text, { delay: 15 });
}

async function signIn(page) {
  // The first sign-in after the emulators start is occasionally dropped; try twice.
  for (let attempt = 1; ; attempt++) {
    await typeInto(page, 'example@local.com', OWNER.email);
    await typeInto(page, 'Enter your password', OWNER.password);
    await page.getByRole('button', { name: 'Login to Continue' }).click();
    try {
      await page.waitForFunction(() => location.pathname.startsWith('/dashboard'), null, { timeout: 30_000 });
      break;
    } catch (e) {
      if (attempt >= 2) throw e;
      await page.goto(`${APP_URL}login`);
      await page.waitForTimeout(6000);
    }
  }
  await page.waitForTimeout(6000);
}

const nav = async (page, name) => {
  await page.getByRole('button', { name, exact: true }).first().click();
  await page.waitForTimeout(3500);
};

async function openOnlineOrders(page) {
  await nav(page, 'Orders');
  await page.getByRole('button', { name: 'Online Orders' }).click();
  await page.waitForTimeout(4000);
}

// Light, desktop: the main tour.
{
  const { context, page } = await session();
  await shot(page, 'sign-in', 1000);
  await signIn(page);
  await shot(page, 'dashboard');
  await openOnlineOrders(page);
  await shot(page, 'orders');
  await nav(page, 'Products');
  await shot(page, 'products', 5000);
  await nav(page, 'Storefront');
  await shot(page, 'storefront');
  await context.close();
}

// Dark mode.
{
  const { context, page } = await session({ dark: true });
  await signIn(page);
  await shot(page, 'dashboard-dark');
  await openOnlineOrders(page);
  await shot(page, 'orders-dark');
  await nav(page, 'Products');
  await shot(page, 'products-dark', 5000);
  await context.close();
}

await browser.close();
