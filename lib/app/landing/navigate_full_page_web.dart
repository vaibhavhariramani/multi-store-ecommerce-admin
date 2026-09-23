import 'dart:html' as html;

Future<void> navigateFullPage(String path) async {
  final Uri target = Uri.base.replace(path: path);
  html.window.location.href = target.toString();
}

/// Updates the address bar to reflect an in-memory screen change (see
/// LandingFlowApp's sign-up -> onboarding transition) without reloading -
/// purely cosmetic/bookmark-friendly, since the app state itself doesn't
/// need a reload to move between those two screens.
void updateUrlWithoutReload(String path) {
  final Uri target = Uri.base.replace(path: path);
  html.window.history.pushState(null, '', target.toString());
}
