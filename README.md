<div align="center">

<img src="docs/banner.jpg" alt="Local Bazaar Admin Panel" width="100%">

# Local Bazaar · Admin Panel

**Put your local shop online in minutes.**<br>
Onboarding, products, orders, billing, storefront and team roles for every merchant on a multi-store marketplace, in one Flutter web app.

[![Deploy](https://github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App/actions/workflows/deploy.yml/badge.svg?branch=getx-architecture)](https://github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App/actions/workflows/deploy.yml) 
[![Live](https://img.shields.io/badge/live-admin%20panel-0F9D6C?logo=firebase&logoColor=white)](https://local-bazaar-admin-panel.web.app) 
[![License](https://img.shields.io/badge/license-all%20rights%20reserved-F4A261.svg)](#-licence-and-security)
<br>
[![Flutter](https://img.shields.io/badge/Flutter-3.29.2-02569B?logo=flutter&logoColor=white)](https://flutter.dev) 
[![Dart](https://img.shields.io/badge/Dart-3.7-0175C2?logo=dart&logoColor=white)](https://dart.dev) 
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20·%20Firestore%20·%20Functions-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com) 
[![GetX](https://img.shields.io/badge/state-GetX-8E7DBE)](https://pub.dev/packages/get) 
[![Platforms](https://img.shields.io/badge/platforms-Web%20%7C%20Android-264653)](#-run-on-the-web)

<a href="https://local-bazaar-admin-panel.web.app"><img src="https://img.shields.io/badge/▶%20Open%20the%20admin%20panel-0F9D6C?style=for-the-badge" alt="Open the admin panel"></a>
<a href="https://github.com/vaibhavhariramani/local-bazaar"><img src="https://img.shields.io/badge/Local%20Bazaar%20platform-264653?style=for-the-badge&logo=github&logoColor=white" alt="Local Bazaar platform"></a>
<a href="#-firebase-setup"><img src="https://img.shields.io/badge/Set%20up%20Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Set up Firebase"></a>

</div>

---

Local Bazaar Admin is where local merchants run their shop online. A shop owner signs up, picks what they sell and where they are, adds a first product and gets a live storefront, all in a few minutes. After that they manage the catalogue, online orders, in-store billing, customers and their team from the same dashboard. Platform staff use the same app, with wider roles, to look after every shop on the marketplace.

It is one of three apps in the [Local Bazaar](https://github.com/vaibhavhariramani/local-bazaar) platform, and it owns the shared Firebase backend: the Firestore rules, indexes and Cloud Functions that the customer and rider apps also rely on live in this repository.

> **Branch note.** This README describes the `getx-architecture` branch (the multi-store Local Bazaar admin). The default `main` branch is a different app: the single-store *the partner store* admin. See [Branches](#branches).

## ✨ Features

| | Feature | What it does |
| :-: | --- | --- |
| 🏪 | **Self-service onboarding** | A shop owner signs up, sets a password, picks a shop type and market, adds a first product and gets a storefront link. No approval queue. |
| 📊 | **Role-scoped dashboard** | Sales charts and alerts. A shop admin only ever sees their own shop. |
| 🧑‍💼 | **Role hierarchy** | Super Admin, Country Admin, Region Admin, Shop Admin and Referral Partner, each with its own permissions (`lib/models/Permission.dart`). |
| 📦 | **Products and categories** | Add, edit and publish products, bulk listing, images in Cloud Storage. |
| 🧾 | **Orders and billing** | Online orders with line items, plus in-store billing with barcode scanning and PDF bills. |
| 🛍️ | **Storefront editor** | Theme, banners, home page sections, navigation, pages, custom URL and a live preview. |
| 👥 | **Customers** | Customer list and account deletion requests. |
| ✉️ | **Invitations and promotions** | Invite merchants and team members; schedule promotional email campaigns through the Firebase Trigger Email extension. |
| 🚚 | **Rider dispatch backend** | The `acceptDelivery` and `notifyNearbyRidersOnReadyForPickup` Cloud Functions behind the rider app. |
| 📝 | **Activity logs** | See who changed what. |

## 📸 Screenshots

Captured from this code running in a browser by the Playwright script `tests/e2e/capture-screenshots.spec.ts`. They show a new shop owner's first ten minutes, from the public landing page to their own dashboard.

| Landing page | Sign up | What do you sell? |
|---|---|---|
| <img src="docs/screenshots/onboarding/01-landing-page.png" width="280" alt="Public landing page"> | <img src="docs/screenshots/onboarding/02-sign-up.png" width="280" alt="Shop owner sign-up form"> | <img src="docs/screenshots/onboarding/04-shop-type.png" width="280" alt="Shop type picker"> |
| **Shop details** | **Add a product** | **Dashboard** |
| <img src="docs/screenshots/onboarding/06-shop-details.png" width="280" alt="Shop details step"> | <img src="docs/screenshots/onboarding/08-add-product.png" width="280" alt="Add product form"> | <img src="docs/screenshots/onboarding/11-dashboard.png" width="280" alt="Shop dashboard"> |

<details>
<summary>All 11 onboarding steps</summary>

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

Screenshots of the orders, billing, customers and storefront editor screens with realistic data have not been captured yet. To regenerate the onboarding set after a UI change, see [tests/e2e/README.md](tests/e2e/README.md).

## 👥 Who it's for

- **Shop owners and their staff** who want to sell online without building their own website.
- **Marketplace operators** (super admins, country and regional heads) who look after many shops.
- **Developers** who want a real-world example of a multi-tenant Flutter web admin on Firebase, with GetX, role-based access and Cloud Functions.

## 🏗 Architecture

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

Code layout (GetX modules, each with its own binding, controller and views):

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
tests/e2e/          Playwright suite against the Firebase emulator
```

The design tokens and component rules are documented in [DESIGN.md](DESIGN.md).

## 🧰 Tech stack

| Layer | Technology |
|---|---|
| App | Flutter web (also builds for Android), Dart 3, GetX, get_storage |
| UI | flutter_dashboard, Syncfusion charts and date picker, shimmer, bot_toast |
| Backend | Firebase Authentication, Cloud Firestore, Cloud Storage, Cloud Functions (2nd gen, Node 20), Hosting |
| Documents | `pdf` and `printing` for bills |
| Testing | `flutter test`, Playwright end-to-end tests on the Firebase Emulator Suite |
| CI/CD | GitHub Actions (`.github/workflows/deploy.yml`) builds with Flutter 3.29.2 and deploys to Firebase Hosting |

## ✅ Prerequisites

- Flutter **3.29.2** (the version CI uses; see [compatibility](#-flutter-and-dart-compatibility)) and Google Chrome.
- Node.js 20 and the Firebase CLI: `npm install -g firebase-tools`.
- Java 21+, only for the local Firebase emulators.
- A Firebase project on the **Blaze** plan if you deploy Cloud Functions.

## 🎯 Flutter and Dart compatibility

| | Version |
|---|---|
| Dart SDK constraint (`pubspec.yaml`) | `>=3.0.6 <4.0.0` |
| Flutter used by CI | 3.29.2 |
| Newer Flutter (3.50) | **Does not compile:** `flutter_dashboard 2.0.1` is not compatible. Use 3.29.2 until that dependency is replaced. |

**Checked on 2026-12-10:**

- ✅ `flutter build web --release` succeeds with Flutter 3.29.2.
- ❌ With Flutter 3.50.2, `flutter analyze` reports 10 compile errors (theme API changes and `flutter_dashboard`).

## 🔥 Firebase setup

The live deployment uses the Firebase project `vaibhav-s-ecommerce-app`, shared with the customer and rider apps. To run your own copy:

1. Create a project in the [Firebase console](https://console.firebase.google.com) and upgrade it to Blaze if you want Cloud Functions.
2. Enable **Authentication** (Email/Password, plus Google or Facebook if you want them), **Cloud Firestore** and **Storage**.
3. Point the app at it. This rewrites `lib/firebase_options.dart`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<your-project-id> --platforms=web,android
   ```
4. Update `.firebaserc` with your project id and Hosting site.
5. Deploy the rules, indexes and functions:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   cd functions && npm install && cd ..
   firebase deploy --only functions
   ```
6. Install the **Trigger Email** extension if you want invitation and campaign emails to actually send. Without it, emails are queued in the `mail` collection and go nowhere.
7. Create your first super admin: sign up in the app, then set that user's role in `Users/{uid}` in Firestore.

> Firebase web config values (`apiKey`, `appId` and so on) are public client identifiers, not secrets. What protects the data is `firestore.rules`. Never commit service-account JSON files or Admin SDK keys.

## ⚙️ Environment configuration

The app has no `.env` file. Settings are passed at build time with `--dart-define`:

| Variable | Default | What it does |
|---|---|---|
| `USE_EMULATOR` | `false` | `true` points Auth and Firestore at the local emulators (`localhost:9099`, `localhost:8080`). Used by the Playwright suite. |

Cloud Functions read no custom secrets on this branch. CI needs one GitHub secret for deploys: the Firebase service account named in `.github/workflows/deploy.yml`.

## 💻 Run locally

```bash
git clone https://github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App.git
cd VDS-Admin-Panel-Ecommerce-App
git checkout getx-architecture
flutter pub get
flutter run -d chrome
```

Against the local emulators instead of a real project (no real accounts are created):

```bash
npm install
firebase emulators:start --only auth,firestore        # terminal 1
npm run e2e:seed                                       # terminal 2: one sample region
flutter run -d chrome --dart-define=USE_EMULATOR=true  # terminal 2
```

Run the tests:

```bash
flutter test
npm run e2e        # Playwright, needs the emulators
```

## 🤖 Build for Android

The project includes an Android target, but the admin panel is designed for desktop browsers first.

```bash
flutter build apk --release
```

Release signing and the new store ID (`com.vaibhav.localbazaar.admin`) are being added in an open pull request; until it is merged, release builds use the debug key. Do not upload those builds to Google Play.

## 🌐 Run on the web

Web is the main target.

```bash
flutter build web --release
firebase deploy --only hosting:local-bazaar-admin
```

`firebase.json` serves `build/web` with a single-page-app rewrite. Pushes to this branch deploy automatically through GitHub Actions.

## 🎨 Branding

- **Name:** `MaterialApp` title in `lib/main.dart`, `web/index.html`, `web/manifest.json` and the landing page copy in `lib/app/landing/`.
- **Colours and type:** design tokens in `lib/themes/` (`tokens.dart`, `colors.dart`, `app_theme.dart`). Read [DESIGN.md](DESIGN.md) before changing them.
- **Logo and icons:** replace `assets/icons/logo.png` and `assets/icons/app_icon_master.png`, then regenerate launcher icons.
- **Favicon and PWA icons:** `web/favicon.png` and `web/icons/`.

## 🤝 Contributing

1. Fork the repo and branch from `getx-architecture`.
2. Keep changes focused. Run `flutter analyze` and `flutter test` (with Flutter 3.29.2), and the Playwright suite if you touched sign-up or onboarding.
3. Never commit service-account files, keystores, `.env` files or API secrets.
4. Open a pull request that says what changed and how you tested it.

## 🗺️ Roadmap

- [x] Self-service shop onboarding
- [x] Role hierarchy with per-shop scoping
- [x] Storefront editor
- [ ] Razorpay payment Cloud Functions (in review)
- [ ] Lock user roles and scope shop admins in the rules (in review)
- [ ] Replace `flutter_dashboard` so the app builds on current Flutter
- [ ] Order cancellation
- [ ] Screenshots of orders, billing and storefront with sample data

## ⚠️ Known limitations

- Pinned to Flutter 3.29.2 because of `flutter_dashboard 2.0.1`.
- Only a placeholder widget test plus the Playwright onboarding suite; most screens have no automated tests.
- Online payments are cash on delivery only on this branch. Razorpay support is in review in a separate pull request.
- No order cancellation flow yet in any of the three Local Bazaar apps.
- Open security work is tracked in [local-bazaar/SECURITY.md](https://github.com/vaibhavhariramani/local-bazaar/blob/main/SECURITY.md).

## 🔗 Related projects

- [local-bazaar](https://github.com/vaibhavhariramani/local-bazaar): platform overview, architecture docs and landing page.
- [Ecommerce-App-using-Flutter-and-Firebase](https://github.com/vaibhavhariramani/Ecommerce-App-using-Flutter-and-Firebase) (`getx_Architecture`): the customer app.
- [delivery-app-using-flutter](https://github.com/vaibhavhariramani/delivery-app-using-flutter): the rider app.

## <a name="branches"></a>🌿 Branches

| Branch | What it is |
|---|---|
| `getx-architecture` | Local Bazaar multi-store admin (this README). |
| `main` | the partner store single-store admin. Different code and a different Firebase project. |

## 📄 Licence and security

- **Licence:** this repository has no licence file yet, so all rights are reserved by the author.
- **Security:** please do not open public issues for vulnerabilities. Contact the maintainer privately through [LinkedIn](https://www.linkedin.com/in/vaibhav-hariramani/).

---

<div align="center">
  Made with ❤️ in 🇮🇳 by <a href="https://github.com/vaibhavhariramani">Vaibhav Hariramani</a>
</div>
