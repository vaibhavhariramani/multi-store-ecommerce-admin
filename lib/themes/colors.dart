part of './app_theme.dart';

class AppColors {
  /// The Local Bazaar green, as a constant.
  ///
  /// Prefer `Theme.of(context).primaryColor` inside the app's own widget
  /// tree. This exists for the places that run *outside* it: the shell's
  /// nav items and drawer options are built in `RootApp.build`, whose
  /// context belongs to the bare `MaterialApp` wrapper in `main()` - it
  /// carries no custom theme, so `Theme.of(context).primaryColor` there
  /// returns Material's default purple. That is what tinted the selected
  /// sidebar item and its icon lavender.
  static const Color brand = Color(0xff48BF91);

  /// The brand green deepened for text and fills on light surfaces - the
  /// raw brand colour is too light to carry white text or read as a label.
  static const Color brandDeep = Color(0xff1E8A63);
  static const Color brandSoft = Color(0xffE9F7F1);

  static const Color primaryColor = Color(0xffDF0019);
  static const Color white = Color(0xffF1F1F2);

  /// Default text colour across the panel. A cool slate ink rather than
  /// the warm near-black it used to be, so text sits in the same family
  /// as the canvas, borders and sidebar instead of against them.
  static const Color black = Color(0xff101828);
  static const Color green = Color(0xff2ED47A);
  static const Color greencard = Color(0xffD5E8CF);
  static const Color greentext = Color(0xff006E1B);
  static const Color yellow = Color(0xffFF9F43);
  /// Secondary text. Was #6E6B7B, a purple-leaning grey that clashed
  /// with the green brand; this is the neutral slate it was standing in for.
  static const Color grey = Color(0xff667085);
  static const Color grey2 = Color(0xff525F7F);
  static const Color purple = Color(0xff7367F0);
  static const Color bluecard = Color(0xffE5F6FF);
  static const Color bluetext = Color(0xff2C71FF);

  static Gradient gradient1 = LinearGradient(
    colors: <Color>[
      const Color(0xFFEA5455),
      const Color(0xFFEA5455).withOpacity(0.7),
    ],
    begin: const FractionalOffset(0.0, 0.0),
    end: const FractionalOffset(1.0, 1.0),
    stops: const <double>[0.0, 1.0],
    tileMode: TileMode.clamp,
  );
}
