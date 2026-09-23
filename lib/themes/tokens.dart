part of './app_theme.dart';

/// Spacing/radius/elevation scale for the admin panel. Mirrors the naming
/// convention already used in the Client app's own token system
/// (AppSpacing/AppRadius there too) so the platform's design language reads
/// consistently across apps, even though each is its own Flutter project
/// with its own copy of these constants.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;
}

/// Surface hierarchy. Depth in this panel comes from stacking these
/// levels and using hairline borders, not from drop shadows on every
/// widget - the previous look, where each card carried its own shadow,
/// is what made screens read as a pile of floating boxes rather than one
/// composed page.
///
///   canvas            the page behind everything
///     surface         cards, panels, table bodies
///       elevated      menus, popovers, dialogs
class AppSurfaces {
  AppSurfaces._();

  static const Color canvas = Color(0xffF7F7F5);
  static const Color surface = Color(0xffFFFFFF);
  static const Color elevated = Color(0xffFFFFFF);
  static const Color border = Color(0xffE6E5E0);
  static const Color borderStrong = Color(0xffD2D1CA);

  static const Color canvasDark = Color(0xff121212);
  static const Color surfaceDark = Color(0xff1A1A1A);
  static const Color elevatedDark = Color(0xff222222);
  static const Color borderDark = Color(0xff2E2E2E);

  /// The one shadow used in this panel, for genuinely floating surfaces
  /// (menus, dialogs) - tinted rather than pure black so it sits in the
  /// palette instead of greying everything under it.
  static List<BoxShadow> get overlayShadow => [
        BoxShadow(
          color: const Color(0xff14140F).withOpacity(0.10),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ];
}

/// Text roles for the admin panel. Sizes and weights carry the hierarchy
/// so colour doesn't have to - the dashboard previously leaned on a
/// different accent colour per card to separate things that plain type
/// scale should have separated.
class AppText {
  AppText._();

  static TextStyle get pageTitle =>
      GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.4);

  static TextStyle get sectionTitle =>
      GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w600, height: 1.3);

  static TextStyle get cardTitle =>
      GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3);

  static TextStyle get body =>
      GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

  static TextStyle get bodySmall =>
      GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.45);

  static TextStyle get caption =>
      GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.4);

  /// Small, wide, uppercase - used above a page title to say which area
  /// of the product you're in without competing with the title itself.
  static TextStyle get eyebrow => GoogleFonts.poppins(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
      );

  /// Dashboard numbers. Tabular figures so a column of values lines up
  /// on the decimal instead of jittering as digits change.
  static TextStyle get metricValue => GoogleFonts.poppins(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.8,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle get metricLabel => GoogleFonts.poppins(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        height: 1.3,
      );
}

/// Semantic colors for status chips, alerts, and data visualization —
/// separate from AppColors' brand palette so "what does this status mean"
/// stays consistent regardless of which specific brand color happens to be
/// in use.
class AppSemanticColors {
  AppSemanticColors._();

  static const Color info = Color(0xff2C71FF);
  static const Color infoBg = Color(0xffE5F6FF);
  static const Color success = Color(0xff1FAE5E);
  static const Color successBg = Color(0xffD5E8CF);
  static const Color warning = Color(0xffB4790C);
  static const Color warningBg = Color(0xffFDF2E3);
  static const Color danger = Color(0xffD8373B);
  static const Color dangerBg = Color(0xffFBE7E7);
  static const Color neutral = Color(0xff6955BF);
  static const Color neutralBg = Color(0xffF6F3FF);
}
