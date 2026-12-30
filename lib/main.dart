import 'package:bot_toast/bot_toast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:get_storage/get_storage.dart';
import 'package:url_strategy/url_strategy.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'app/landing/landing_flow_app.dart';
import 'app/routes/app_pages.dart';
import 'app/utilities/settings/controllers/settings_controller.dart';
import 'app/widgets/appbar_actions/go_to_live_store_button.dart';
import 'app/widgets/appbar_actions/notification_button.dart';
import 'app/widgets/appbar_actions/user_button.dart';
import 'app/widgets/components/brand_mark.dart';
import 'app/widgets/components/not_found_page.dart';
import 'app/widgets/drawer_header.dart';
import 'firebase_options.dart';
import 'middlewares/auth_middleware.dart';
import 'services/auth_service.dart';
import 'services/create_data.dart';
import 'services/data_service.dart';
import 'services/fetch_data.dart';
import 'services/storefront_service.dart';
import 'services/update_data.dart';
import 'themes/app_theme.dart';
part './configurations/app_configs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Playwright's E2E suite (tests/e2e/) builds with
  // --dart-define=USE_EMULATOR=true so sign-up/onboarding runs against the
  // Firebase Emulator Suite instead of creating real accounts/data in the
  // live project. Not read anywhere else - production builds simply don't
  // pass this flag.
  const bool useEmulator = bool.fromEnvironment('USE_EMULATOR', defaultValue: false);
  if (useEmulator) {
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
    FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001);
  }
  // Flutter web renders to a <canvas> by default - there's no real DOM for
  // assistive tech (or Playwright's getByRole/getByText selectors,
  // tests/e2e/*.spec.ts) to find buttons/text in. Forcing semantics on
  // unconditionally is both a real accessibility improvement for actual
  // screen-reader users and what makes E2E testing against the deployed
  // site (not just the emulator) possible at all.
  SemanticsBinding.instance.ensureSemantics();
  setPathUrlStrategy();
  await GetStorage.init();
  // await initHiveForFlutter();
  packageInfo = await PackageInfo.fromPlatform();

  // The dashboard shell's own root-level routing (RootApp.overrideRootPage
  // below) deliberately ignores the actual deep-linked path and always
  // hardcodes either the dashboard or /login - a prior attempt to make it
  // path-aware caused a runaway re-render loop that blanked the whole app
  // (see the comment on overrideRootPage). So the public landing/sign-up/
  // onboarding flow for logged-out visitors is decided here instead,
  // before the dashboard shell is ever constructed, as a one-time
  // check rather than a reactive callback that could re-fire.
  // Firebase restores its session asynchronously, so this waits for it: a
  // saved id with no live session behind it must open sign-in.
  final bool hasSession = await AuthService.restoreSession();
  final String path = kIsWeb ? Uri.base.path : '/home';
  final bool isLandingFlowPath =
      path == '/' || path == '/signup' || path.startsWith('/onboarding');
  final bool showLandingFlow =
      isLandingFlowPath && !((path == '/' || path == '/signup') && hasSession);

  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: showLandingFlow ? LandingFlowApp(initialPath: path) : RootApp(),
  ));
}

class RootApp extends AppConfig {
  const RootApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // return Container(
    //   color: Colors.blue,
    //   child: Text('Colored Card'),
    // );

    return FlutterDashboardMaterialApp(
      title: "Local Bazaar Admin",
      dashboardItems: AppPages.allPages(context),
      notFoundPage: const NotFoundPage(),
      // This was commented out, so FlutterDashboardMaterialApp fell back to
      // DashboardConfig's own bare defaults (theme/darkTheme both null,
      // themeMode: ThemeMode.system) instead of AppTheme's actual
      // light/dark themes - GetMaterialApp.router falls back to `theme`
      // for every mode when `darkTheme` is null, so Settings' dark-mode
      // toggle had nothing to switch to no matter what it set.
      config: AppConfig.dashboardConfig(context),

      drawerOptions: AppConfig.drawerOptions(context),
      appBarOptions: AppConfig.rootAppBarOptions,
      overrideActions: [
        NotificationButton(),
        const GoToLiveStoreButton(),
        AppBarUserButton(),
      ],
      rootControllers: [
        Get.lazyPut(() => AuthService(), fenix: true),
        Get.lazyPut(() => DataService(), fenix: true),
        Get.lazyPut(() => FetchService(), fenix: true),
        Get.lazyPut(() => CreateService(), fenix: true),
        Get.lazyPut(() => UpdateService(), fenix: true),
        Get.lazyPut(() => StorefrontService(), fenix: true),
      ],
      rootPages: AppPages.rootPages,
      dashboardMiddlewares: [
        EnsureAuthenticated(),
      ],
      overrideRootPage: (BuildContext context, GetDelegate delegate,
          GetNavConfig? currentRoute) {
        // Reverted - respecting the deep-linked path here (instead of
        // always hardcoding /dashboard or /login) caused a runaway
        // re-render loop that threw continuously and left the whole app
        // blank, confirmed live. Needs a different fix that doesn't touch
        // this root-level callback; reverted to the original behavior
        // rather than ship a broken app.
        String _initialRoute = '/';

        if (AuthService.to.isAuthenticated) {
          _initialRoute = DashboardRoutes.DASHBOARD;
        } else {
          _initialRoute = Routes.LOGIN;
        }
        return GetRouterOutlet(
          initialRoute: _initialRoute,
        );
      },
      builder: BotToastInit(), //1. call BotToastInit
      navigatorObservers: [
        BotToastNavigatorObserver(),
      ],
    );
  }
}
