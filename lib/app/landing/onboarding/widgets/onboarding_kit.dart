import 'package:flutter/material.dart';

import '../../views/widgets/landing_ui_kit.dart';

/// Shared building blocks for the onboarding journey. Deliberately built
/// on the same tokens as the public landing page (LandingPalette,
/// landingDisplayFont, PrimaryPillButton) so signing up doesn't drop the
/// visitor from a designed marketing page into bare Material defaults,
/// which is exactly how the previous version of this flow looked.

/// One idea per screen: a conversational question, and at most one line
/// of supporting context under it.
class OnboardingHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const OnboardingHeading({required this.title, this.subtitle, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.of(context).size.width < 640;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: landingDisplayFont(size: narrow ? 26 : 34, weight: FontWeight.w600)),
        if (subtitle != null) ...[
          const SizedBox(height: 10),
          Text(subtitle!, style: landingBodyFont(size: 15.5)),
        ],
      ],
    );
  }
}

/// A text input that keeps Material's `labelText` (so the accessibility
/// tree still associates the label with the field - the Playwright suites
/// find every field by label, and screen readers do the same) while
/// dropping the default underline for a filled, rounded surface with a
/// real focus state.
class OnboardingField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? helper;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;

  const OnboardingField({
    required this.controller,
    required this.label,
    this.helper,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.prefixIcon,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: landingBodyFont(size: 15, color: LandingPalette.ink),
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperStyle: landingBodyFont(size: 12, color: LandingPalette.shade40),
        labelStyle: landingBodyFont(size: 14, color: LandingPalette.shade60),
        floatingLabelStyle: landingBodyFont(size: 13, color: LandingPalette.ink, weight: FontWeight.w600),
        prefixIcon: prefixIcon,
        filled: true,
        fillColor: LandingPalette.canvasElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        enabledBorder: border(LandingPalette.hairline, 1),
        border: border(LandingPalette.hairline, 1),
        focusedBorder: border(LandingPalette.ink, 1.6),
        errorBorder: border(const Color(0xFFD14343), 1),
        focusedErrorBorder: border(const Color(0xFFD14343), 1.6),
        errorStyle: landingBodyFont(size: 12, color: const Color(0xFFD14343)),
      ),
    );
  }
}

/// A large, tappable answer card - the interactive alternative to yet
/// another dropdown. Exposed to the accessibility tree as a single button
/// named after its label (so both screen readers and the E2E suites see
/// one clean node rather than the icon/label/description text nodes
/// inside it).
class ChoiceCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? description;
  final bool selected;
  final VoidCallback onTap;

  const ChoiceCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.description,
    Key? key,
  }) : super(key: key);

  @override
  State<ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<ChoiceCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bool selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, _hover && !selected ? -3 : 0, 0),
            width: 220,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: selected ? LandingPalette.aloe : LandingPalette.canvasElevated,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? LandingPalette.ink : LandingPalette.hairline,
                width: selected ? 1.8 : 1,
              ),
              boxShadow: _hover && !selected
                  ? [BoxShadow(color: LandingPalette.ink.withOpacity(0.07), blurRadius: 24, offset: const Offset(0, 10))]
                  : const [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(widget.icon, size: 24, color: LandingPalette.ink),
                    const Spacer(),
                    AnimatedScale(
                      scale: selected ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: LandingPalette.ink, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(widget.label, style: landingDisplayFont(size: 17, weight: FontWeight.w600)),
                if (widget.description != null) ...[
                  const SizedBox(height: 4),
                  Text(widget.description!, style: landingBodyFont(size: 13)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented progress across the journey. Each segment fills as its step
/// is completed, so progress reads as "how much is left" at a glance
/// rather than as an abstract percentage - and the labels tell the user
/// what's still coming, which is what actually makes a flow feel short.
class StepProgress extends StatelessWidget {
  final List<String> labels;
  final int currentIndex;

  const StepProgress({required this.labels, required this.currentIndex, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.of(context).size.width < 720;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 4,
                        color: LandingPalette.hairline,
                        child: AnimatedFractionallySizedBox(
                          duration: const Duration(milliseconds: 550),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.centerLeft,
                          widthFactor: i < currentIndex ? 1.0 : (i == currentIndex ? 0.45 : 0.0),
                          child: Container(color: LandingPalette.ink),
                        ),
                      ),
                    ),
                    if (!narrow) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${(i + 1).toString().padLeft(2, '0')}  ${labels[i]}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: landingBodyFont(
                          size: 11.5,
                          weight: i == currentIndex ? FontWeight.w600 : FontWeight.w400,
                          color: i <= currentIndex ? LandingPalette.ink : LandingPalette.shade40,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
        if (narrow) ...[
          const SizedBox(height: 8),
          Text(
            'Step ${currentIndex + 1} of ${labels.length} · ${labels[currentIndex]}',
            style: landingBodyFont(size: 12, weight: FontWeight.w600, color: LandingPalette.ink),
          ),
        ],
      ],
    );
  }
}

/// The page chrome every onboarding step sits in: brand mark, progress,
/// a back affordance, and an optional skip. Keeping this in one place is
/// what stops each step from inventing its own layout, which is how the
/// previous version ended up with four differently-shaped screens.
class OnboardingScaffold extends StatelessWidget {
  final List<String> stepLabels;
  final int currentIndex;
  final Widget child;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final String skipLabel;

  const OnboardingScaffold({
    required this.stepLabels,
    required this.currentIndex,
    required this.child,
    this.onBack,
    this.onSkip,
    this.skipLabel = 'Skip for now',
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingPalette.canvas,
      body: Stack(
        children: [
          const Positioned(top: -160, right: -140, child: AmbientGlow(size: 420, color: LandingPalette.aloe)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (onBack != null)
                            _QuietButton(icon: Icons.arrow_back_rounded, label: 'Back', onTap: onBack!)
                          else
                            const SizedBox(width: 4),
                          const Spacer(),
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text('Local Bazaar', style: landingDisplayFont(size: 14, weight: FontWeight.w700)),
                          const Spacer(),
                          if (onSkip != null)
                            _QuietButton(label: skipLabel, onTap: onSkip!)
                          else
                            const SizedBox(width: 4),
                        ],
                      ),
                      const SizedBox(height: 24),
                      StepProgress(labels: stepLabels, currentIndex: currentIndex),
                      const SizedBox(height: 36),
                      Expanded(
                        child: SingleChildScrollView(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 380),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) => FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                                    .animate(animation),
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(key: ValueKey<int>(currentIndex), child: child),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuietButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  const _QuietButton({required this.label, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: LandingPalette.shade60,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Text(label, style: landingBodyFont(size: 13.5, color: LandingPalette.shade60)),
        ],
      ),
    );
  }
}
