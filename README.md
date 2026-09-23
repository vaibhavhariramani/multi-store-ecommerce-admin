# vdsadmin

## Created New Branch [getx-architecture](https://github.com/vaibhavhariramanipvt/VDS-Admin-Panel-Ecommerce-App/tree/getx-architecture)
- Will be using 
- Have added *[flutter dashboard](https://pub.dev/packages/flutter_dashboard)* library which helps in getting more formatted and uniformality across the dashboard.
- added couple of more feature using Getx Architeture
- Added a toogle button to make it multi-Ecommerce Store Platform 
- Also enabled a feature to heirarchy based login
   - Employee Login
   - Manager Login
   - Shop Adminstrator Login
   - Multi-chain Store Login
   - Service Provider Login
   - Country Head Login
   - Super Admin Login
- Also maintains logs for activity monitoring

## How a new shop owner signs up and onboards

Self-service sign-up: no approval step, no waiting — a new shop owner is
signed in immediately and walks through a short wizard to set a password,
pick their market, set up their shop, and add their first product. The
same flow is what `tests/e2e/live-signup-onboarding.spec.ts` and
`tests/e2e/signup-onboarding.spec.ts` automate end-to-end, and what
generated the screenshots below (`tests/e2e/capture-screenshots.spec.ts`).

The journey is built around getting a merchant to a real first win — a
published storefront with a product on it — rather than explaining the
product to them. Every question asked feeds a later step: the shop type
picked in step 4 sets the shop's category, changes the copy on the
details step, and chooses the example product shown on the empty shelf.

| | |
|---|---|
| **1. Landing page** — public marketing page at `/`, no account needed to see it. | **2. Sign up** — shop name, owner name, email, phone, alongside what happens next. |
| ![Landing page](docs/screenshots/onboarding/01-landing-page.png) | ![Sign up](docs/screenshots/onboarding/02-sign-up.png) |
| **3. Pick a password** — replaces the emailed temporary one. | **4. What do you sell?** — one visual choice that personalizes the rest. |
| ![Set password](docs/screenshots/onboarding/03-set-password.png) | ![Shop type](docs/screenshots/onboarding/04-shop-type.png) |
| **5. Where's your shop?** — country, then the markets under it as chips. | **6. Shop details** — three fields; look-and-feel is optional and folded away. |
| ![Pick region](docs/screenshots/onboarding/05-pick-region.png) | ![Shop details](docs/screenshots/onboarding/06-shop-details.png) |
| **7. Empty shelf** — an inviting empty state with a category-aware example. | **8. Add a product** — the existing product form, reused as-is. |
| ![Empty shelf](docs/screenshots/onboarding/07-empty-shelf.png) | ![Add product](docs/screenshots/onboarding/08-add-product.png) |
| **9. Product added** — the storefront now has something real on it. | **10. First win** — what was actually created, including the live storefront link. |
| ![Product added](docs/screenshots/onboarding/09-product-added.png) | ![First win](docs/screenshots/onboarding/10-first-win.png) |
| **11. Dashboard** — lands on the shop's own role-scoped dashboard. | |
| ![Dashboard](docs/screenshots/onboarding/11-dashboard.png) | |

The public landing page itself shows a shorter, 4-step version of this same
walkthrough (see `lib/app/landing/views/landing_page_view.dart`).

To regenerate these screenshots after a UI change:

```bash
npx playwright test capture-screenshots --config=playwright.live.config.ts
```

This creates one real (clearly-named, harmless) shop in production — see
the header comment in `tests/e2e/capture-screenshots.spec.ts` for the
manual cleanup step afterward.