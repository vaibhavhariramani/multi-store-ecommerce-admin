<div align="center">

<img src="docs/banner.jpg" alt="Local Bazaar Admin: run your local shop online" width="100%">

<h3>The open-source back office for neighbourhood marketplaces.<br>Every shop gets its own dashboard, catalogue, orders, counter billing and storefront.</h3>

[![CI](https://img.shields.io/github/actions/workflow/status/vaibhavhariramani/multi-store-ecommerce-admin/ci.yml?branch=main&label=CI&logo=githubactions&logoColor=white&color=0F9D6C)](https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/vaibhavhariramani/multi-store-ecommerce-admin?color=0F9D6C&logo=github)](https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/releases)
[![Downloads](https://img.shields.io/github/downloads/vaibhavhariramani/multi-store-ecommerce-admin/total?color=0F9D6C&logo=github)](https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-064E3B)](LICENSE)
<br>
[![Flutter 3.29](https://img.shields.io/badge/Flutter-3.29-064E3B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platforms](https://img.shields.io/badge/platforms-Web%20%C2%B7%20Android-064E3B)](#-get-the-app)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-34D399)](CONTRIBUTING.md)
[![Stars](https://img.shields.io/github/stars/vaibhavhariramani/multi-store-ecommerce-admin?style=flat&color=34D399&logo=github)](https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/stargazers)

<a href="https://local-bazaar-admin-panel.web.app"><img src="https://img.shields.io/badge/Try%20the%20web%20demo-0F9D6C?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Try the web demo"></a>
<a href="https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/releases/latest"><img src="https://img.shields.io/badge/Download%20APK-064E3B?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"></a>
<a href="#-docker"><img src="https://img.shields.io/badge/Run%20with%20Docker-34D399?style=for-the-badge&logo=docker&logoColor=white" alt="Run with Docker"></a>

</div>

---

**Local Bazaar Admin** is where local merchants run their shop online. A shop owner signs up, picks what they sell and where they are, adds a first product and gets a live storefront in a few minutes. After that they manage the catalogue, online orders, in-store billing, customers and their team from one dashboard. Platform staff use the same app, with wider roles, to look after every shop.

It is one of three apps in [Local Bazaar](https://github.com/vaibhavhariramani/local-bazaar), and it owns the shared Firebase backend: the Firestore rules, indexes and Cloud Functions that the [customer app](https://github.com/vaibhavhariramani/multi-store-ecommerce-app) and [rider app](https://github.com/vaibhavhariramani/delivery-app-using-flutter) rely on live in this repository.

## ✨ Features

| | Feature | Why it matters |
| :-: | --- | --- |
| 🏪 | **Self-service onboarding** | A shop owner signs up, sets a password, picks a shop type and market, adds a first product and gets a storefront link. No approval queue. |
| 📊 | **Role-scoped dashboard** | Sales charts and alerts. A shop admin only ever sees their own shop. |
| 🧑‍💼 | **Role hierarchy** | Super Admin, Country Admin, Region Admin, Shop Admin and Referral Partner, each with its own permissions (`lib/models/Permission.dart`). |
| 📦 | **Products and categories** | Add, edit and publish products, bulk listing, images in Cloud Storage. |
| 🧾 | **Orders and billing** | Online orders with line items, plus in-store billing with barcode scanning and PDF bills. |
| 🛍️ | **Storefront editor** | Theme, banners, home page sections, navigation, pages, custom URL and a live preview. |
| 👥 | **Customers** | Customer list and account deletion requests. |
| ✉️ | **Invitations and promotions** | Invite merchants and team members; schedule promotional email campaigns through the Firebase Trigger Email extension. |
| 🛵 | **Your own riders** | A shop admin invites riders by email or phone on the Riders page. Whoever accepts in the rider app sees and delivers only that shop's orders. |
| 🚚 | **Rider dispatch backend** | The `acceptDelivery` and `notifyNearbyRidersOnReadyForPickup` Cloud Functions behind the rider app. |
| 📝 | **Activity logs** | See who changed what. |
| 🧪 | **Offline demo** | Runs fully against the Firebase emulators with a seeded marketplace and shop owner, no cloud project needed. |

## 📸 Screenshots

Taken with Playwright at 2x from the web build running against the seeded Firebase emulators ([`tool/screenshots`](tool/screenshots/capture.mjs)). The data is the demo seed: Sharma Kirana Store in Jaipur, its owner Rakesh, ten products and a year of orders.

<div align="center">

| Dashboard | Online orders |
| :-: | :-: |
| <img src="docs/screenshots/dashboard.jpg" width="420" alt="Shop dashboard with order volume"> | <img src="docs/screenshots/orders.jpg" width="420" alt="Online orders with status filters"> |
| **Products** | **Storefront editor** |
| <img src="docs/screenshots/products.jpg" width="420" alt="Product catalogue"> | <img src="docs/screenshots/storefront.jpg" width="420" alt="Storefront editor"> |

</div>

<details>
<summary><b>🌙 Dark mode</b> (work in progress: some cards stay light)</summary>
<br>
<div align="center">

| Dashboard | Online orders | Products |
| :-: | :-: | :-: |
| <img src="docs/screenshots/dashboard-dark.jpg" width="280" alt="Dashboard, dark"> | <img src="docs/screenshots/orders-dark.jpg" width="280" alt="Orders, dark"> | <img src="docs/screenshots/products-dark.jpg" width="280" alt="Products, dark"> |

</div>
</details>

<details>
<summary><b>🖥️ Sign in</b></summary>
<br>
<div align="center"><img src="docs/screenshots/sign-in.jpg" width="720" alt="Sign in"></div>
</details>

<details>
<summary><b>🚀 Onboarding: a new shop owner's first ten minutes</b></summary>

Captured from the live site by [`tests/e2e/capture-screenshots.spec.ts`](tests/e2e/capture-screenshots.spec.ts).


| | |
|---|---|
| **1. Landing page:** public marketing page at `/`. | **2. Sign up:** shop name, owner name, email, phone. |
| ![Landing page](docs/screenshots/onboarding/01-landing-page.png) | ![Sign up](docs/screenshots/onboarding/02-sign-up.png) |
| **3. Pick a password:** replaces the emailed temporary one. | **4. What do you sell?** One choice that personalises the rest. |
| ![Set password](docs/screenshots/onboarding/03-set-password.png) | ![Shop type](docs/screenshots/onboarding/04-shop-type.png) |
| **5. Where's your shop?** Country, then markets as chips. | **6. Shop details:** three fields; look and feel is optional. |
| ![Pick region](docs/screenshots/onboarding/05-pick-region.png) | ![Shop details](docs/screenshots/onboarding/06-shop-details.png) |
| **7. Empty shelf:** an empty state with a category-aware example. | **8. Add a product:** the normal product form. |
| ![Empty shelf](docs/screenshots/onboarding/07-empty-shelf.png) | ![Add product](docs/screenshots/onboarding/08-add-product.png) |
| **9. Product added.** | **10. First win:** what was created, with the storefront link. |
| ![Product added](docs/screenshots/onboarding/09-product-added.png) | ![First win](docs/screenshots/onboarding/10-first-win.png) |
| **11. Dashboard:** the shop's own role-scoped dashboard. | |
| ![Dashboard](docs/screenshots/onboarding/11-dashboard.png) | |

</details>

## 📲 Get the app

| Platform | How | Status |
| --- | --- | --- |
| 🌐 **Web** | [local-bazaar-admin-panel.web.app](https://local-bazaar-admin-panel.web.app) | Live, deployed from `main` by `deploy.yml` |
| 🤖 **Android** | APK from [Releases](https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/releases) | Built by the release workflow on every `v*` tag; no release published yet. Designed for desktop browsers first |
| 🐳 **Docker** | [`ghcr.io/vaibhavhariramani/multi-store-ecommerce-admin`](#-docker) | Self-contained demo; published from `main` once this setup is merged |

## 🐳 Docker

Web app, this repo's Firestore rules and a seeded emulator backend in one container:

```bash
docker run --rm -p 8600:8600 -p 9099:9099 -p 8080:8080 -p 4000:4000 ghcr.io/vaibhavhariramani/multi-store-ecommerce-admin
```

Open <http://localhost:8600/login> and sign in as `owner@example.com` / `demo1234`. The Emulator UI at <http://localhost:4000> shows the data live. Nothing leaves your machine. Cloud Functions are not part of the demo, so invitations and campaign emails do nothing there.

To build the image yourself: `docker build -t local-bazaar-admin .`

## 🛠️ Build from source

You need **Flutter 3.29.2** (pinned by `flutter_dashboard 2.0.1`), Node.js 20+ and Java 21 for the emulators.

**Try it locally with demo data (no Firebase project needed).**

```bash
git clone https://github.com/vaibhavhariramani/multi-store-ecommerce-admin.git
cd multi-store-ecommerce-admin
cp tool/ci/firebase_options_stub.dart lib/firebase_options.dart   # placeholder config
flutter pub get

# terminal 1: start the emulators with this repo's rules
npx firebase-tools emulators:start --only auth,firestore --project demo-local-bazaar

# terminal 2: seed demo data, then run the app against the emulators
(cd tool/seed && npm ci && npm run seed)
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

Sign in at `/login` as `owner@example.com` / `demo1234`. The seed points product pictures at `tool/seed/images` on GitHub; set `SEED_IMAGE_BASE` to serve your own copy.

**Connect to your own Firebase project.** Enable Authentication (Email/Password, Google), Firestore, Storage and Functions, then:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-project-id> --platforms=web,android
firebase deploy --only firestore,functions
flutter run -d chrome
```

`lib/firebase_options.dart` and the platform config files are git-ignored: never commit them. CI writes them from the `FIREBASE_OPTIONS_DART` secret.

**Tests.**

```bash
flutter test          # unit tests
npm ci
npm run test:rules    # Firestore security rules, against the emulator
npm run e2e:build && npm run e2e   # Playwright onboarding flow, against the emulator
```

**Checks.** On Flutter 3.29.2, `flutter test` passes (4 tests), `flutter analyze` reports no errors (66 warnings, still to clean up), `flutter build web --release` succeeds and `npm run test:rules` passes 38 tests. The Android build was not run for this README.

<details>
<summary><b>Configuration reference</b></summary>

| Setting | Where | Default |
| --- | --- | --- |
| `USE_EMULATOR` | `--dart-define` | `false` |
| Firebase client config | `lib/firebase_options.dart` (generated) | none |
| Firebase project and Hosting site | `.firebaserc` | `local-bazaar-admin-panel` |
| Security rules and indexes | `firestore.rules`, `firestore.indexes.json` | |
| Cloud Functions | `functions/`, `store-api/` | Node 20 |
| Design tokens | `lib/themes/`, see [DESIGN.md](DESIGN.md) | brand `#0F9D6C` |

</details>

## 🧭 How it works

```mermaid
flowchart LR
    subgraph Clients["Local Bazaar apps"]
        A["Admin Panel<br/>(this repo, Flutter web)"]
        C["Customer app<br/>(Flutter)"]
        R["Rider app<br/>(Flutter)"]
    end

    subgraph Firebase["Firebase project"]
        Auth["Authentication<br/>email, Google, Facebook"]
        FS[("Cloud Firestore<br/>Shops, Products, OnlineOrders,<br/>Users, Regions, Bills ...")]
        ST[("Cloud Storage<br/>product and banner images")]
        FN["Cloud Functions (Node 20)<br/>invitations, rider dispatch,<br/>campaigns, backfills"]
        H["Hosting<br/>local-bazaar-admin-panel.web.app"]
        Mail["mail collection →<br/>Trigger Email extension"]
    end

    A --> Auth & FS & ST
    A -- callable --> FN
    C --> FS
    R -- acceptDelivery --> FN
    FN --> FS
    FN -- FCM --> R
    FN --> Mail
    H -. serves .-> A
```

```
lib/
  app/
    landing/        public landing page and onboarding wizard
    modules/        auth, home, products, orders, billing, customers,
                    merchants, shop_listing, storefront, deletion_status
    routes/         app_pages.dart, app_routes.dart
    widgets/        shared components (see DESIGN.md)
  models/  services/  themes/  configurations/  middlewares/
functions/          Cloud Functions for the whole platform
firestore.rules     security rules for the shared project
tests/e2e/          Playwright onboarding suite against the emulator
tests/rules/        Firestore security-rules tests
tool/seed/          seeds the emulators with demo data
tool/screenshots/   Playwright capture for this README
```

**The clever part:** every screen is scoped to one shop without the app having to be trusted. A shop admin's shop is found by `Shops.shopAdmin == uid` (or `additionalAdmins`), and every query for orders, products and bills filters on that `shopId`. The same rule is enforced again in `firestore.rules`, which the customer and rider apps share and which 38 emulator tests pin down, so a shop owner who edits the web app still can't read another shop's orders. Wider roles (region, country, super admin) widen the scope in the rules rather than in client code.

## 🗺️ Roadmap

- [x] Self-service shop onboarding
- [x] Role hierarchy with per-shop scoping, covered by rules tests
- [x] Storefront editor
- [x] Emulator demo, Docker image and CI
- [ ] Finish dark mode on cards and headings
- [ ] Razorpay payment Cloud Functions
- [ ] Replace `flutter_dashboard` so the app builds on current Flutter
- [ ] Order cancellation
- [ ] Clear the remaining analyzer warnings and grow the test suite

## 🤝 Contributing

Bug reports, fixes and features are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md), the [Code of Conduct](CODE_OF_CONDUCT.md) and [DESIGN.md](DESIGN.md), then open a pull request against `main`. The emulator setup above means you can work on the app without access to any real Firebase project.

Related repositories: [local-bazaar](https://github.com/vaibhavhariramani/local-bazaar) (platform overview), [multi-store-ecommerce-app](https://github.com/vaibhavhariramani/multi-store-ecommerce-app) (customer app) and [delivery-app-using-flutter](https://github.com/vaibhavhariramani/delivery-app-using-flutter) (rider app).

## 🔐 Privacy & security

- A shop admin only sees and changes their own shop's orders and bills, and only edits their own products; the Firestore rules enforce this, not just the UI. Product listings are public, as a shop's catalogue is.
- No API key, Firebase config file, service account or keystore is committed. CI and Docker use a `demo-` placeholder project that only works against local emulators.
- Open security work is tracked in [local-bazaar/SECURITY.md](https://github.com/vaibhavhariramani/local-bazaar/blob/main/SECURITY.md).
- Found a vulnerability? Please report it privately; see [SECURITY.md](SECURITY.md).

## 📄 License

[MIT](LICENSE) © 2026 Vaibhav Hariramani. See [CHANGELOG.md](CHANGELOG.md) for what's new.

---

<div align="center">

**If this project helps you, please give it a ⭐. It helps others find it.**

<a href="https://github.com/vaibhavhariramani/multi-store-ecommerce-admin/stargazers"><img src="https://img.shields.io/github/stars/vaibhavhariramani/multi-store-ecommerce-admin?style=for-the-badge&color=0F9D6C&logo=github" alt="Star on GitHub"></a>

Made with ❤️ in 🇮🇳 by [Vaibhav Hariramani](https://github.com/vaibhavhariramani)

</div>
