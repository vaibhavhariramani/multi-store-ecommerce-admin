import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';
import '../../services/create_data.dart';
import '../../services/data_service.dart';
import '../../services/fetch_data.dart';
import '../../services/storefront_service.dart';
import '../../themes/app_theme.dart';
import 'navigate_full_page.dart';
import 'onboarding/onboarding_wizard_view.dart';
import 'views/landing_page_view.dart';
import 'views/sign_up_view.dart';

/// A small, self-contained app shell for logged-out visitors (landing page,
/// sign-up, onboarding), mounted by main.dart *instead of* RootApp —
/// deliberately not sharing RootApp/FlutterDashboardMaterialApp's routing
/// at all, since a prior attempt to make that shell's root routing
/// path-aware caused a production-breaking re-render loop (see the comment
/// on RootApp.overrideRootPage in main.dart).
///
/// Landing, Sign Up, and Onboarding are all reached via in-app navigation
/// within this one widget tree - no reload between them. Sign-up used to
/// hand off to onboarding via a full page reload (so it'd land on the
/// `/onboarding` URL), but that reload made Firebase Auth re-restore its
/// persisted session from scratch, and doing that against the Auth
/// Emulator raced its own `useAuthEmulator()` call: confirmed live via the
/// Playwright E2E suite's network log, the SDK's automatic
/// persisted-session lookup fired against the *real* production
/// identitytoolkit endpoint before the emulator redirect took effect,
/// which 400'd and left the session stuck "loading" forever. Since the
/// signed-in session is already live in this same running instance right
/// after sign-up, there's no reload/restore needed at all - only the URL
/// is updated (cosmetically, via history.pushState, not a real
/// navigation) so refreshing mid-onboarding still resolves correctly
/// through main.dart's routing gate. Only the onboarding→dashboard
/// handoff still does a real full-page navigation (to `/home`), since
/// that one has to leave this widget tree entirely for RootApp - and it's
/// unaffected by the same race because RootApp's auth check
/// (AuthService.isAuthenticated) reads a synchronous GetStorage token,
/// never Firebase Auth SDK's own async session restore.
class LandingFlowApp extends StatelessWidget {
  final String initialPath;

  const LandingFlowApp({Key? key, required this.initialPath}) : super(key: key);

  void _registerServices() {
    // Mirrors RootApp's own `rootControllers` list — this app tree never
    // builds RootApp, so these are otherwise never registered with GetX.
    Get.lazyPut(() => AuthService(), fenix: true);
    Get.lazyPut(() => DataService(), fenix: true);
    Get.lazyPut(() => FetchService(), fenix: true);
    Get.lazyPut(() => CreateService(), fenix: true);
    Get.lazyPut(() => StorefrontService(), fenix: true);
  }

  @override
  Widget build(BuildContext context) {
    _registerServices();
    return GetMaterialApp(
      title: 'Local Bazaar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: _LandingFlowRoot(initialPath: initialPath),
    );
  }
}

enum _Screen { landing, signUp, onboarding }

class _LandingFlowRoot extends StatefulWidget {
  final String initialPath;

  const _LandingFlowRoot({required this.initialPath});

  @override
  State<_LandingFlowRoot> createState() => _LandingFlowRootState();
}

class _LandingFlowRootState extends State<_LandingFlowRoot> {
  late _Screen _screen = widget.initialPath.startsWith('/onboarding')
      ? _Screen.onboarding
      : widget.initialPath == '/signup'
          ? _Screen.signUp
          : _Screen.landing;

  @override
  Widget build(BuildContext context) {
    switch (_screen) {
      case _Screen.onboarding:
        // Reached either straight from sign-up (in-memory, session already
        // live) or by a fresh load of /onboarding for an already
        // authenticated visitor (a real reload, but a normal, non-emulator
        // one - see OnboardingWizardView's own session-restore fallback).
        return OnboardingWizardView(onFinished: () => navigateFullPage('/home'));
      case _Screen.signUp:
        return SignUpView(
          onBackToLanding: () => setState(() => _screen = _Screen.landing),
          onSignedUp: () {
            updateUrlWithoutReload('/onboarding');
            setState(() => _screen = _Screen.onboarding);
          },
        );
      case _Screen.landing:
        return LandingPageView(
          onSignUp: () {
            updateUrlWithoutReload('/signup');
            setState(() => _screen = _Screen.signUp);
          },
          onLogIn: () => navigateFullPage('/login'),
        );
    }
  }
}
