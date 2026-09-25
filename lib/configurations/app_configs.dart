part of '../main.dart';

late PackageInfo packageInfo;

abstract class AppConfig extends StatelessWidget {
  const AppConfig({Key? key}) : super(key: key);

  static Map<String, String> get _packageInfoData => {
        "appName": packageInfo.appName,
        "packageName": packageInfo.packageName,
        "version": packageInfo.version,
        "buildNumber": packageInfo.buildNumber,
      };

  // Takes BuildContext (RootApp.build's, from the plain MaterialApp wrapping
  // it in main()) instead of reading Get.height: this getter runs while
  // FlutterDashboardMaterialApp - and the GetMaterialApp.router inside it -
  // is still being constructed, so GetX's own navigator/context isn't
  // attached yet and Get.height null-checks a window that doesn't exist.
  static DashboardConfig dashboardConfig(BuildContext context) => DashboardConfig(
        enableSpacing: false,
        enableBodySpacing: true,
        debugShowCheckedModeBanner: false,
        hasScrollingBody: false,
        brandLogo: const BrandMark(),
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        // Settings > Dark mode switches this live via Get.changeThemeMode()
        // regardless of what's picked here - this only decides which mode
        // the app boots into, from whatever was last saved to GetStorage.
        themeMode: GetStorage().read(themeModeStorageKey) == 'dark'
            ? ThemeMode.dark
            : ThemeMode.light,
        dashboardAppbarPadding: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height * 0.03,
        ),
      );

  static DrawerOptions drawerOptions(BuildContext context) => DrawerOptions(
        // A deep ink sidebar framing a light workspace: the chrome reads as
        // chrome and the page as content, and the brand green has
        // something to glow against. Same ink in dark mode, where it sits
        // just below the dark canvas.
        //
        // The package applies `selectedTextColor` to every item's label
        // and icon, not only the selected one, so it has to be a colour
        // that works as the resting label. "You are here" comes from the
        // lifted tile and the brand-coloured icon (see AppPages._navIcon).
        backgroundColor: AppInk.base,
        selectedItemColor: Colors.white.withOpacity(0.08),
        selectedTextColor: AppInk.text,
        unSelectedItemColor: Colors.transparent,
        footer: Align(
          alignment: AlignmentDirectional.bottomCenter,
          child: Padding(
            // Was bottom: 10 - the drawer's footer area (nav list + this
            // footer widget) sits in a SliverFillRemaining(hasScrollBody:
            // false), which doesn't grant extra scroll room for overflow.
            // Adding the Settings item to the footer nav list pushed total
            // content 1px past the remaining space; trimming this margin
            // gives back more than enough room without a visible change.
            padding: const EdgeInsets.only(
              bottom: 2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '\u24B8 ${(_packageInfoData['appName'] ?? "").replaceAll("_", " ").replaceAll("-", " ").capitalize} - ${DateTime.now().year}',
                  textScaleFactor: Get.textScaleFactor,
                  style: AppText.caption.copyWith(color: AppColors.grey),
                ),
                Text(
                  'Version ${_packageInfoData['version']}',
                  textScaleFactor: Get.textScaleFactor,
                  style: AppText.caption.copyWith(color: AppColors.grey),
                ),
              ],
            ),
          ),
        ),
        centerHeaderLogo: true,
        overrideHeader: CustomDrawerHeader(),
        // Tighter rhythm than the previous 20pt gaps: nav items belong to
        // one list and should read as a list, not as separate buttons
        // floating in whitespace.
        listSpacing: 4,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 2,
        ),
        tileContentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        tileShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        footerNavItems: AppPages.footerPages(context),
      );

  /// Flat rather than floating-with-a-shadow. `elevation: 10` put a
  /// heavy drop shadow under a rounded bar on every screen, which is the
  /// single most template-looking thing in the shell - depth here should
  /// come from the surface sitting on the canvas, not from a shadow.
  static AppBarOptions get rootAppBarOptions => AppBarOptions(
        floating: true,
        floatingOnMobile: true,
        // backgroundColor is first in the package's own fallback chain
        // (app_bar.dart:190); without it the bar lands on `cardColor`,
        // which Material 3 tints, and rendered as a pale lavender band.
        theme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: AppSurfaces.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
            side: BorderSide(color: AppSurfaces.border),
          ),
        ),
        showTitle: false,
      );

  static FlutterDashboarAuthConfig get authConfiguration =>
      const FlutterDashboarAuthConfig();
}
