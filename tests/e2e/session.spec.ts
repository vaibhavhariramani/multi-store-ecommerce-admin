import { expect, Page, test } from '@playwright/test';
import admin from 'firebase-admin';
import './seed-emulator.mjs'; // points the Admin SDK at the emulators

const PASSWORD = 'demo1234';

function app() {
  return admin.apps[0] ?? admin.initializeApp({
    // Must match lib/firebase_options.dart. CI's placeholder is demo-local-bazaar.
    projectId: process.env.E2E_PROJECT_ID ?? 'vaibhav-s-ecommerce-app',
  });
}

/** Creates an account; `role` null means one without a profile. */
async function account(role: string | null, { withId = true } = {}) {
  const email = `${role ?? 'none'}-${Math.random().toString(36).slice(2)}@example.com`.toLowerCase();
  const { uid } = await app()!.auth().createUser({ email, password: PASSWORD });
  if (role) {
    await app()!.firestore().collection('Users').doc(uid).set({
      ...(withId ? { id: uid } : {}),
      fullname: 'Asha Verma', email, phone: '', userType: role,
    });
  }
  return { uid, email };
}

/** The sign-in fields have no accessible label, so they go by position. */
async function submitSignIn(page: Page, email: string, password = PASSWORD) {
  for (const [index, value] of [email, password].entries()) {
    const field = page.locator('input').nth(index);
    await field.click();
    await expect(async () => {
      await field.fill(value);
      await page.waitForTimeout(150);
      await expect(field).toHaveValue(value, { timeout: 200 });
    }).toPass({ timeout: 10_000 });
  }
  await page.getByRole('button', { name: 'Login to Continue' }).click();
}

async function signIn(page: Page, email: string, password = PASSWORD) {
  await page.goto('/login');
  await expectSignIn(page);
  await submitSignIn(page, email, password);
}

const expectSignIn = (page: Page) =>
  expect(page.getByRole('button', { name: 'Login to Continue' })).toBeVisible({ timeout: 30_000 });

const expectDashboard = async (page: Page) => {
  await expect(page.getByText('Good', { exact: false }).filter({ hasText: 'Asha' }).first())
    .toBeVisible({ timeout: 30_000 });
  await expect(page.getByText('Unknown role')).toHaveCount(0);
};

// On a reload Firebase restores the session before the app can point it at the
// emulator, so those first calls go to the real hosts. Answer them locally.
test.beforeEach(async ({ context }) => {
  await context.route(/^https:\/\/(identitytoolkit|securetoken)\.googleapis\.com\//, async (route) => {
    const url = route.request().url().replace('https://', 'http://localhost:9099/');
    await route.fulfill({ response: await route.fetch({ url }) });
  });
});

test('an id left over from an expired session opens sign-in', async ({ page }) => {
  await page.addInitScript(() =>
    localStorage.setItem('GetStorage',
      JSON.stringify({ token: 'expired-user', cachedUserTypeName: 'SHOP_ADMIN' })));
  await page.goto('/home');
  await expectSignIn(page);
  await expect(page.getByText('Unknown role')).toHaveCount(0);
});

test('a shop owner signs in and stays signed in after a reload', async ({ page }) => {
  const { email } = await account('SHOP_ADMIN');
  await signIn(page, email);
  await expectDashboard(page);
  await page.goto('/home');
  await expectDashboard(page);
});

test('a profile without an id field still opens the dashboard', async ({ page }) => {
  const { email } = await account('SHOP_ADMIN', { withId: false });
  await signIn(page, email);
  await expectDashboard(page);
});

test('signing in shows a spinner, then the skeleton, then the dashboard', async ({ page }) => {
  const { email } = await account('SHOP_ADMIN');
  await page.goto('/login');
  await expectSignIn(page);
  // Slow the profile and dashboard reads so each stage lasts long enough to see.
  await page.route(/:8080\//, async (route) => {
    await new Promise((resolve) => setTimeout(resolve, 1500));
    await route.continue();
  });
  await submitSignIn(page, email);
  await expect(page.getByText('Signing you in')).toBeVisible();
  await expect(page.getByLabel('Loading your dashboard')).toBeVisible({ timeout: 20_000 });
  await expectDashboard(page);
});

test('a wrong password shows a message and the form again', async ({ page }) => {
  const { email } = await account('SHOP_ADMIN');
  await signIn(page, email, 'wrong-password');
  await expect(page.getByText('Wrong email or password.')).toBeVisible();
  await expect(page.getByText('Signing you in')).toHaveCount(0);
  await expectSignIn(page);
});

test('a sign-in that gets no answer stops with a message', async ({ page }) => {
  const { email } = await account('SHOP_ADMIN');
  await page.goto('/login');
  await expectSignIn(page);
  await page.route(/signInWithPassword/, () => {}); // never answered
  await submitSignIn(page, email);
  await expect(page.getByText('taking too long')).toBeVisible({ timeout: 20_000 });
  await expect(page.getByText('Signing you in')).toHaveCount(0);
});

test('an account deleted since the last visit is sent to sign-in', async ({ page }) => {
  const { uid, email } = await account('SHOP_ADMIN');
  await signIn(page, email);
  await expectDashboard(page);
  await app()!.auth().deleteUser(uid);
  await page.goto('/home');
  await expectSignIn(page);
});

test('an account whose profile is gone is sent to sign-in', async ({ page }) => {
  const { uid, email } = await account('SHOP_ADMIN');
  await signIn(page, email);
  await expectDashboard(page);
  await app()!.firestore().collection('Users').doc(uid).delete();
  await page.goto('/home');
  await expectSignIn(page);
  await expect(page.getByText("isn't registered as a team member")).toBeVisible();
});

for (const role of [null, 'CUSTOMER']) {
  test(`${role ?? 'an account with no profile'} cannot sign in`, async ({ page }) => {
    const { email } = await account(role);
    await signIn(page, email);
    await expect(page.getByText("isn't registered as a team member").first())
      .toBeVisible({ timeout: 30_000 });
    await page.goto('/home');
    await expectSignIn(page);
  });
}
