import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart' show GoogleFonts;

/// Landing-page-only design tokens - deliberately not merged into
/// AppTheme/AppColors, which drive the whole dashboard shell. A warm
/// cream canvas + confident near-black ink + soft pastel-mint accents
/// (loosely modeled on Shopify's own marketing-site palette, see
/// docs/design-inspiration if referenced), rather than the generic
/// "purple/blue AI gradient on white" look, or the flat pale-pink block
/// color the previous version of this page used everywhere.
class LandingPalette {
  const LandingPalette._();
  static const Color canvas = Color(0xFFFBFBF5);
  static const Color canvasElevated = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF14140F);
  static const Color aloe = Color(0xFFC1FBD4);
  static const Color pistachio = Color(0xFFD4F9E0);
  static const Color hairline = Color(0xFFE7E5DA);
  static const Color shade40 = Color(0xFFA0A099);
  static const Color shade60 = Color(0xFF57574F);
}

/// Big, geometric, confident - deliberately not Inter/Roboto/Arial (the
/// three fonts that make an AI-generated page look generic). Poppins
/// (already this app's body font everywhere else, via AppTheme) is kept
/// for body copy so the landing page doesn't feel disconnected from the
/// rest of the product once a merchant signs in.
TextStyle landingDisplayFont({
  required double size,
  FontWeight weight = FontWeight.w600,
  double? letterSpacing,
  Color color = LandingPalette.ink,
  double height = 1.04,
}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing ?? -size * 0.01,
      color: color,
      height: height,
    );

TextStyle landingBodyFont({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = LandingPalette.shade60,
  double height = 1.5,
}) =>
    GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color, height: height);

/// Fades and slides its child in once, after [delay] - the load-time
/// stagger used across the hero and section headers. Deliberately a
/// simple one-shot reveal (not a scroll-triggered IntersectionObserver
/// equivalent, which Flutter web has no built-in primitive for without a
/// new dependency) - cheap, dependency-free, and enough to make the page
/// feel considered rather than static.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const FadeSlideIn({required this.child, this.delay = Duration.zero, Key? key}) : super(key: key);

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// A soft, borderless glow used behind the hero and closing sections
/// instead of a hard-edged illustration or a busy stock photo - a radial
/// gradient fading to transparent reads as an ambient "mesh gradient"
/// blob without the GPU cost of an actual blur filter on scrolling
/// content (see the performance note this was written against).
class AmbientGlow extends StatelessWidget {
  final double size;
  final Color color;
  const AmbientGlow({required this.size, required this.color, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(0.55), color.withOpacity(0)],
          ),
        ),
      ),
    );
  }
}

/// The primary pill CTA: black-ink pill, a trailing arrow nested in its
/// own circular "island" rather than sitting bare next to the label, and
/// a magnetic hover (slight scale + the icon nudging toward the arrow's
/// own direction of travel) instead of an instant color-swap.
class PrimaryPillButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;
  const PrimaryPillButton({
    required this.label,
    required this.onPressed,
    this.background = LandingPalette.ink,
    this.foreground = Colors.white,
    Key? key,
  }) : super(key: key);

  @override
  State<PrimaryPillButton> createState() => _PrimaryPillButtonState();
}

class _PrimaryPillButtonState extends State<PrimaryPillButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: ElevatedButton(
          onPressed: widget.onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.background,
            foregroundColor: widget.foreground,
            elevation: 0,
            padding: const EdgeInsets.only(left: 28, right: 8, top: 8, bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ).copyWith(
            overlayColor: MaterialStateProperty.all(Colors.transparent),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.w600, color: widget.foreground),
              ),
              const SizedBox(width: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(_hover ? 3 : 0, _hover ? -3 : 0, 0),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.foreground.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_outward_rounded, color: widget.foreground, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A screenshot framed like a real browser window (traffic-light dots +
/// title bar) instead of a bare thumbnail - makes each onboarding step
/// read as "here's the actual product" rather than a floating image clipping.
class BrowserFrame extends StatelessWidget {
  final String imageAsset;
  const BrowserFrame({required this.imageAsset, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: LandingPalette.canvasElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LandingPalette.hairline),
        boxShadow: [
          BoxShadow(color: LandingPalette.ink.withOpacity(0.06), blurRadius: 48, offset: const Offset(0, 24)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              color: Color(0xFFF3F2EB),
              border: Border(bottom: BorderSide(color: LandingPalette.hairline)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dot(const Color(0xFFFF5F57)),
                _dot(const Color(0xFFFEBC2E)),
                _dot(const Color(0xFF28C840)),
              ],
            ),
          ),
          // No forced AspectRatio + BoxFit.cover here: the screenshots are
          // 16:9 (captured at Playwright's 1280x720 desktop viewport), so
          // squeezing them into a 16:10 frame and covering cropped the
          // bottom off every one. fitWidth lets each image keep its own
          // intrinsic ratio and show in full.
          Image.asset(imageAsset, fit: BoxFit.fitWidth, width: double.infinity),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}

/// A small uppercase pill label preceding a headline (an "eyebrow") -
/// gives the section a sense of context/status without shouting.
class EyebrowPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  const EyebrowPill({
    required this.label,
    this.background = LandingPalette.aloe,
    this.foreground = LandingPalette.ink,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.6,
          color: foreground,
        ),
      ),
    );
  }
}
