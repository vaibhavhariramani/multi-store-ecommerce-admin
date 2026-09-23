Future<void> navigateFullPage(String path) async {
  throw UnsupportedError('navigateFullPage is only supported on web.');
}

void updateUrlWithoutReload(String path) {
  // No-op on non-web platforms.
}
