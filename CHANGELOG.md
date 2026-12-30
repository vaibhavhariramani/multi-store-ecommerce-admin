# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- `tool/seed`: seeds the Firebase emulators with a Jaipur marketplace (four
  shops, 32 products, a year of orders and counter bills) and a demo shop
  owner, `owner@example.com` / `demo1234`.
- `tool/screenshots`: Playwright script that captures the README screenshots
  at 2x in light and dark mode.
- Docker image with the web app, this repo's Firestore rules and the seeded
  emulators, published to GHCR.
- CI (analyze, unit tests, web build, Firestore rules tests), release-on-tag,
  opt-in GitHub Pages and container workflows; Dependabot.
- Code of conduct, security policy and this changelog.
- Unit tests for `Product.fromJson`.

### Fixed
- Shop owners can create bills again: the Firestore rules refused the lookup of
  a new bill's number that billing does first. Needs a rules deploy.
- Order items without a pack size no longer show "null".
- Products without an offer price showed a price of 0 on the product cards.

### Already in the app before this changelog started
- Self-service shop onboarding, role-scoped dashboard, role hierarchy,
  products and categories, online orders, in-store billing with barcode
  scanning, storefront editor, customers, invitations and campaigns, rider
  dispatch Cloud Functions, activity logs, Firestore rules and their tests.
