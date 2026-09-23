// A real same-tab browser navigation (not an in-app route push) is needed
// wherever this is called, so main.dart's routing gate re-runs fresh
// against the new path/session on the next page load. `dart:html`'s
// window.location is the standard, reliable way to do that on web - the
// conditional export keeps this file compiling on this app's non-web
// build targets (dart:html isn't available there), swapping in a stub
// that's never actually called outside web (see main.dart's kIsWeb guard
// around everything that reaches this code path).
//
// An earlier version of this used url_launcher's
// `webOnlyWindowName: '_self'` to avoid dart:html - that turned out to be
// unreliable: Firebase Auth's persisted session sometimes didn't survive
// the navigation it performed, confirmed live via the Playwright E2E
// suite (tests/e2e/signup-onboarding.spec.ts hung forever post-sign-up
// waiting for a session that never came back after that navigation).
export 'navigate_full_page_stub.dart'
    if (dart.library.html) 'navigate_full_page_web.dart';
