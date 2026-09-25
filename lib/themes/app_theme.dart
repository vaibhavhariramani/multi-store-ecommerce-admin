import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

part './colors.dart';
part './tokens.dart';

part 'light_theme.dart';
part 'dark_theme.dart';

class AppTheme {
  static TextStyle globalFontStyle = GoogleFonts.inter();
  static ThemeData get _lightTheme => ThemeData.light();

  static ThemeData get _darkTheme => ThemeData.dark();

  static AppBarTheme get _appBarTheme => const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
      );

  /// `surfaceTintColor: transparent` stops Material 3 from tinting every
  /// raised surface toward the primary colour as its elevation rises -
  /// the reason cards across this panel rendered as grey-lavender boxes
  /// rather than the white they were told to be.
  static CardTheme get cardTheme => const CardTheme(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        surfaceTintColor: Colors.transparent,
      );

  /// flutter_dashboard reuses these for the content panel beside the
  /// sidebar, not just the drawer: elevation 20 and a 30px radius are what
  /// drew the page as one big shadowed box inside the window. Flat and
  /// square lets the content sit directly on the canvas.
  static DrawerThemeData get drawerTheme => const DrawerThemeData(
        elevation: 0,
        backgroundColor: AppInk.base,
        shape: RoundedRectangleBorder(),
      );

  static final TextTheme globalTextTheme =
      GoogleFonts.interTextTheme().copyWith(
    displayLarge: globalFontStyle.copyWith(
      fontSize: 30,
    ),
    displayMedium: globalFontStyle.copyWith(
      fontSize: 28,
    ),
    displaySmall: globalFontStyle.copyWith(
      fontSize: 26,
    ),
    headlineMedium: globalFontStyle.copyWith(
      fontSize: 24,
    ),
    headlineSmall: globalFontStyle.copyWith(
      fontSize: 22,
    ),
    titleLarge: globalFontStyle.copyWith(
      fontSize: 20,
    ),
    titleMedium: globalFontStyle.copyWith(
      fontSize: 14,
    ),
    titleSmall: globalFontStyle.copyWith(
      fontSize: 12,
    ),
    bodyLarge: globalFontStyle.copyWith(
      fontSize: 16,
    ),
    bodyMedium: globalFontStyle.copyWith(
      fontSize: 14,
    ),
    bodySmall: globalFontStyle.copyWith(
      fontSize: 12,
    ),
    labelLarge: globalFontStyle.copyWith(
      fontSize: 16,
    ),
    labelSmall: globalFontStyle.copyWith(
      fontSize: 12,
    ),
  );

  static ThemeData get lightTheme => _lightTheme.copyWith(
        indicatorColor: Colors.green,
        primaryColor: const Color(0xff48BF91),
        // White cards were sitting on a white scaffold, so every surface
        // had to draw its own border or shadow just to be visible at all
        // - which is why the panel read as a pile of outlined boxes. A
        // faintly warm canvas behind white surfaces gives that hierarchy
        // for free (see AppSurfaces).
        scaffoldBackgroundColor: AppSurfaces.canvas,
        canvasColor: AppSurfaces.canvas,
        // ThemeData.light() ships Material 3's baseline colour scheme,
        // which is purple. That's where the lavender app bar, the
        // violet-tinted selected nav item and the purple cast on icons
        // and secondary text all came from - none of it chosen, all of
        // it fighting the brand green. Seeding the scheme from the brand
        // colour makes those defaults land in the right family.
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff48BF91),
        ).copyWith(surface: AppSurfaces.surface),
        // flutter_dashboard's app bar falls back to `cardColor` when no
        // background is given (app_bar.dart:193), and Material 3's
        // default cardColor is a purple-tinted surface - which is why
        // the top bar rendered as a pale lavender band on every screen.
        cardColor: AppSurfaces.surface,
        appBarTheme: _appBarTheme.copyWith(
          titleTextStyle: ThemeData.light().appBarTheme.titleTextStyle?.apply(
                fontFamily: GoogleFonts.inter().fontFamily,
                color: AppColors.black,
                backgroundColor: AppColors.black,
                decorationColor: AppColors.black,
              ),
          toolbarTextStyle: ThemeData.light().appBarTheme.titleTextStyle?.apply(
                fontFamily: GoogleFonts.inter().fontFamily,
                color: AppColors.black,
                backgroundColor: AppColors.black,
                decorationColor: AppColors.black,
              ),
          iconTheme: ThemeData.light().iconTheme.copyWith(
                color: AppColors.black,
              ),
          // Explicit, so the bar doesn't fall back to the colour scheme's
          // tinted surface and read as a pale lavender band.
          backgroundColor: AppSurfaces.surface,
          surfaceTintColor: Colors.transparent,
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          displayColor: AppColors.black,
          bodyColor: AppColors.black,
          decorationColor: AppColors.black,
        ),
        primaryTextTheme: GoogleFonts.interTextTheme().apply(
          displayColor: AppColors.black,
          bodyColor: AppColors.black,
          decorationColor: AppColors.black,
        ),
        iconTheme: ThemeData.light().iconTheme.copyWith(
              color: AppColors.black,
            ),
        // `AppColors.white` is #F1F1F2 - a light grey despite the name -
        // so every themed card rendered grey against the white surfaces
        // the newer components draw. Cards and the sidebar use the real
        // surface token; AppColors.white is left alone because plenty of
        // other code still references it.
        cardTheme: cardTheme.copyWith(
          color: AppSurfaces.surface,
        ),
        drawerTheme: drawerTheme,
        tabBarTheme: TabBarTheme(
          labelColor: _lightTheme.scaffoldBackgroundColor,
          unselectedLabelColor: _lightTheme.disabledColor,
        ),
        disabledColor: AppColors.grey,
        dividerColor: AppSurfaces.border,
        dividerTheme: const DividerThemeData(color: AppSurfaces.border, thickness: 1, space: 1),
        elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
        filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
        outlinedButtonTheme: OutlinedButtonThemeData(style: secondaryButtonStyle),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.brandDeep,
            textStyle: AppText.font(fontSize: 13.5, fontWeight: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
          ),
        ),
        inputDecorationTheme: inputTheme,
        dialogTheme: DialogTheme(
          backgroundColor: AppSurfaces.elevated,
          surfaceTintColor: Colors.transparent,
          elevation: 12,
          shadowColor: const Color(0xff101828).withOpacity(0.25),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
          titleTextStyle: AppText.sectionTitle.copyWith(fontSize: 18, color: AppColors.black),
        ),
        tooltipTheme: TooltipThemeData(
          decoration: BoxDecoration(
            color: AppInk.base,
            borderRadius: BorderRadius.circular(6),
          ),
          textStyle: AppText.caption.copyWith(color: Colors.white),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: AppSurfaces.elevated,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: const BorderSide(color: AppSurfaces.border),
          ),
        ),
      );

  /// One primary button across the panel: deep brand fill, flat, with a
  /// radius that matches inputs so a form's controls line up as a set.
  static ButtonStyle get primaryButtonStyle => ElevatedButton.styleFrom(
        backgroundColor: AppColors.brandDeep,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppSurfaces.border,
        elevation: 0,
        shadowColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        minimumSize: const Size(0, 42),
        textStyle: AppText.font(fontSize: 13.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );

  static ButtonStyle get secondaryButtonStyle => OutlinedButton.styleFrom(
        foregroundColor: AppColors.black,
        backgroundColor: AppSurfaces.surface,
        side: const BorderSide(color: AppSurfaces.borderStrong),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        minimumSize: const Size(0, 42),
        textStyle: AppText.font(fontSize: 13.5, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );

  static InputDecorationTheme get inputTheme {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecorationTheme(
      filled: true,
      fillColor: AppSurfaces.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: AppText.body.copyWith(color: const Color(0xff98A2B3)),
      labelStyle: AppText.body.copyWith(color: AppColors.grey),
      border: border(AppSurfaces.borderStrong),
      enabledBorder: border(AppSurfaces.borderStrong),
      focusedBorder: border(AppColors.brand, 1.6),
      errorBorder: border(AppSemanticColors.danger),
      focusedErrorBorder: border(AppSemanticColors.danger, 1.6),
    );
  }

  static ThemeData get darkTheme => _darkTheme.copyWith(
        indicatorColor: AppColors.primaryColor,
        primaryColor: AppColors.primaryColor,
        // Same hierarchy in dark mode, built from tinted near-blacks
        // rather than inverting the light palette - a pure-black canvas
        // under near-black cards has the same "no separation" problem.
        scaffoldBackgroundColor: AppSurfaces.canvasDark,
        canvasColor: AppSurfaces.canvasDark,
        cardColor: AppSurfaces.surfaceDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff48BF91),
          brightness: Brightness.dark,
        ).copyWith(surface: AppSurfaces.surfaceDark),
        appBarTheme: _appBarTheme.copyWith(
          titleTextStyle: ThemeData.dark().appBarTheme.titleTextStyle?.apply(
                fontFamily: GoogleFonts.inter().fontFamily,
                color: AppColors.white,
                backgroundColor: AppColors.white,
                decorationColor: AppColors.white,
              ),
          toolbarTextStyle: ThemeData.dark().appBarTheme.titleTextStyle?.apply(
                fontFamily: GoogleFonts.inter().fontFamily,
                color: AppColors.white,
                backgroundColor: AppColors.white,
                decorationColor: AppColors.white,
              ),
          iconTheme: ThemeData.dark().iconTheme.copyWith(
                color: AppColors.white,
              ),
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          displayColor: AppColors.white,
          bodyColor: AppColors.white,
          decorationColor: AppColors.white,
        ),
        primaryTextTheme: GoogleFonts.interTextTheme().apply(
          displayColor: AppColors.white,
          bodyColor: AppColors.white,
          decorationColor: AppColors.white,
        ),
        iconTheme: ThemeData.dark().iconTheme.copyWith(
              color: AppColors.white,
            ),
        cardTheme: cardTheme.copyWith(
          color: AppSurfaces.surfaceDark,
        ),
        drawerTheme: drawerTheme,
      );

  static ThemeData get globalThemeData => ThemeData(
        appBarTheme: _appBarTheme,
        fontFamily: globalFontStyle.fontFamily,
        dividerColor: Colors.transparent,
        textTheme: globalTextTheme,
        platform: TargetPlatform.iOS,
      );
}
