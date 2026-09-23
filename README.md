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

| | |
|---|---|
| **1. Landing page** — public marketing page at `/`, no account needed to see it. | **2. Sign up** — shop name, owner name, email, phone. Signed in immediately with a temporary password. |
| ![Landing page](docs/screenshots/onboarding/01-landing-page.png) | ![Sign up](docs/screenshots/onboarding/02-sign-up.png) |
| **3. Set a real password** — replaces the emailed temporary one. | **4. Pick your market** — country, then nearest region. |
| ![Set password](docs/screenshots/onboarding/03-set-password.png) | ![Pick region](docs/screenshots/onboarding/04-pick-region.png) |
| **5. Shop details** — name, category, address, hours, currency, branding. | **6. Add a product** — at least one is required before finishing. |
| ![Shop details](docs/screenshots/onboarding/05-shop-details.png) | ![Add product](docs/screenshots/onboarding/06-add-product.png) |
| **7. Product added** — a live storefront and product catalog now exist. | **8. Dashboard** — lands straight on the shop's own scoped dashboard. |
| ![Product added](docs/screenshots/onboarding/07-product-added.png) | ![Dashboard](docs/screenshots/onboarding/08-dashboard.png) |

The public landing page itself shows a shorter, 4-step version of this same
walkthrough (see `lib/app/landing/views/landing_page_view.dart`).

To regenerate these screenshots after a UI change:

```bash
npx playwright test capture-screenshots --config=playwright.live.config.ts
```

This creates one real (clearly-named, harmless) shop in production — see
the header comment in `tests/e2e/capture-screenshots.spec.ts` for the
manual cleanup step afterward.