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

  static const Color canvas = Color(0xffF4F6F8);
  static const Color surface = Color(0xffFFFFFF);
  static const Color elevated = Color(0xffFFFFFF);
  static const Color border = Color(0xffE4E7EC);
  static const Color borderStrong = Color(0xffD0D5DD);

  /// A quieter fill inside a surface - table headers, input fills, the
  /// track behind a segmented control.
  static const Color subtle = Color(0xffF9FAFB);

  static const Color canvasDark = Color(0xff0E1117);
  static const Color surfaceDark = Color(0xff161B22);
  static const Color elevatedDark = Color(0xff1F2630);
  static const Color borderDark = Color(0xff2A313C);

  /// Resting shadow for cards. Two tight, low-opacity layers: enough to
  /// lift a card off the canvas without the soft grey halo of a single
  /// large blur, which is what made the old cards look like floating tiles.
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xff101828).withOpacity(0.04),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: const Color(0xff101828).withOpacity(0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  /// Shadow for a card under the pointer, paired with a small lift.
  static List<BoxShadow> get cardShadowHover => [
        BoxShadow(
          color: const Color(0xff101828).withOpacity(0.06),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: const Color(0xff101828).withOpacity(0.09),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ];

  /// For genuinely floating surfaces (menus, dialogs) - tinted rather
  /// than pure black so it sits in the palette instead of greying
  /// everything under it.
  static List<BoxShadow> get overlayShadow => [
        BoxShadow(
          color: const Color(0xff101828).withOpacity(0.12),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ];
}

/// The sidebar and the dashboard hero sit on a deep ink rather than on
/// the light canvas. A dark frame around a light workspace is the
/// clearest single signal of "this is the product's chrome, that is your
/// content", and it gives the brand green something to glow against.
class AppInk {
  AppInk._();

  static const Color base = Color(0xff0B1220);
  static const Color raised = Color(0xff131C2E);
  static const Color border = Color(0xff1F2A3D);
  static const Color text = Color(0xffC5CEDB);
  static const Color textMuted = Color(0xff7D8BA1);
  static const Color textStrong = Color(0xffF8FAFC);

  /// Dashboard hero: ink shading into a deep brand green.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff0B1220), Color(0xff0F2A2A), Color(0xff145943)],
    stops: [0.0, 0.55, 1.0],
  );
}

/// Text roles for the admin panel. Sizes and weights carry the hierarchy
/// so colour doesn't have to - the dashboard previously leaned on a
/// different accent colour per card to separate things that plain type
/// scale should have separated.
class AppText {
  AppText._();

  /// Inter replaced Poppins: Poppins' round geometric forms read as a
  /// consumer app, and its wide numerals made dense figures hard to scan.
  /// Inter is built for UI at small sizes and has true tabular figures.
  static TextStyle font({
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    double? letterSpacing,
    Color? color,
    List<FontFeature>? fontFeatures,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
        fontFeatures: fontFeatures,
      );

  static TextStyle get pageTitle =>
      font(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.6);

  static TextStyle get sectionTitle =>
      font(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3, letterSpacing: -0.2);

  static TextStyle get cardTitle =>
      font(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3, letterSpacing: -0.1);

  static TextStyle get body => font(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

  static TextStyle get bodySmall => font(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.45);

  static TextStyle get caption => font(fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.4);

  /// Small, wide, uppercase - used above a page title to say which area
  /// of the product you're in without competing with the title itself.
  static TextStyle get eyebrow => font(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.2);

  /// Dashboard numbers. Tabular figures so a column of values lines up
  /// on the decimal instead of jittering as digits change.
  static TextStyle get metricValue => font(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -1.0,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle get metricLabel => font(fontSize: 13, fontWeight: FontWeight.w500, height: 1.3);
}

/// Semantic colors for status chips, alerts, and data visualization —
/// separate from AppColors' brand palette so "what does this status mean"
/// stays consistent regardless of which specific brand color happens to be
/// in use.
class AppSemanticColors {
  AppSemanticColors._();

  static const Color info = Color(0xff1570EF);
  static const Color infoBg = Color(0xffEFF8FF);
  static const Color success = Color(0xff079455);
  static const Color successBg = Color(0xffECFDF3);
  static const Color warning = Color(0xffB54708);
  static const Color warningBg = Color(0xffFFFAEB);
  static const Color danger = Color(0xffD92D20);
  static const Color dangerBg = Color(0xffFEF3F2);
  static const Color neutral = Color(0xff6955BF);
  static const Color neutralBg = Color(0xffF6F3FF);
}
