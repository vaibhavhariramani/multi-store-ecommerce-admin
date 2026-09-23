import 'package:flutter/material.dart';

import 'widgets/landing_ui_kit.dart';

/// The public marketing page shown at `/` for logged-out visitors —
/// explains what Local Bazaar is and how a merchant gets their store
/// online, with a "Sign Up" CTA into the onboarding flow and a "Log In"
/// link into the real dashboard shell's existing login screen.
///
/// Visual language: a warm cream canvas, confident near-black "ink" for
/// headlines and primary buttons, and soft pastel-mint ambient glows —
/// adapted from real e-commerce marketing-site design systems (see
/// LandingPalette's own doc comment) rather than the generic flat
/// pale-pink block color + purple/blue gradient look most AI-generated
/// landing pages default to.
class LandingPageView extends StatelessWidget {
  final VoidCallback onSignUp;
  final VoidCallback onLogIn;

  const LandingPageView({Key? key, required this.onSignUp, required this.onLogIn})
      : super(key: key);

  static const List<_Feature> _features = [
    _Feature(
      icon: Icons.storefront_rounded,
      title: 'Your own storefront',
      description: 'A public page for your shop, with your branding, in minutes — no web design needed.',
    ),
    _Feature(
      icon: Icons.inventory_2_rounded,
      title: 'Manage products and orders',
      description: 'Add products, track stock, and see orders come in, all from one dashboard.',
    ),
    _Feature(
      icon: Icons.near_me_rounded,
      title: 'Discoverable nearby',
      description: 'Customers in your area find your shop through the Local Bazaar app.',
    ),
  ];

  static const List<_OnboardingStep> _onboardingSteps = [
    _OnboardingStep(
      number: 1,
      title: 'Sign up',
      description:
          'Enter your shop and contact details — you\'re signed in immediately, no waiting for approval.',
      imageAsset: 'docs/screenshots/onboarding/02-sign-up.png',
    ),
    _OnboardingStep(
      number: 2,
      title: 'Set up your shop',
      description: 'Pick your nearest market, then add your shop\'s name, address, hours, and branding.',
      imageAsset: 'docs/screenshots/onboarding/05-shop-details.png',
    ),
    _OnboardingStep(
      number: 3,
      title: 'Add your first product',
      description: 'List a product with a price and stock count to get your catalog started.',
      imageAsset: 'docs/screenshots/onboarding/06-add-product.png',
    ),
    _OnboardingStep(
      number: 4,
      title: 'You\'re live',
      description: 'Land straight on your own dashboard, ready to manage orders, customers, and your storefront.',
      imageAsset: 'docs/screenshots/onboarding/08-dashboard.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingPalette.canvas,
      body: Stack(
        children: [
          const Positioned(top: -140, right: -120, child: AmbientGlow(size: 420, color: LandingPalette.aloe)),
          const Positioned(top: 260, left: -160, child: AmbientGlow(size: 360, color: LandingPalette.pistachio)),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: _NavBar(onLogIn: onLogIn),
                  ),
                ),
                SliverToBoxAdapter(child: _Hero(onSignUp: onSignUp)),
                SliverToBoxAdapter(child: _FeatureSection(features: _features)),
                SliverToBoxAdapter(child: _HowItWorksSection(steps: _onboardingSteps)),
                SliverToBoxAdapter(child: _ClosingCta(onSignUp: onSignUp)),
                SliverToBoxAdapter(child: _Footer(onLogIn: onLogIn)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final VoidCallback onLogIn;
  const _NavBar({required this.onLogIn});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.75),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingPalette.hairline),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle),
                child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Text('Local Bazaar', style: landingDisplayFont(size: 16, weight: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: onLogIn,
                style: TextButton.styleFrom(
                  foregroundColor: LandingPalette.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: Text('Log In', style: landingBodyFont(size: 14, weight: FontWeight.w600, color: LandingPalette.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final VoidCallback onSignUp;
  const _Hero({required this.onSignUp});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            children: [
              const FadeSlideIn(child: EyebrowPill(label: 'Now open for shop owners')),
              const SizedBox(height: 28),
              FadeSlideIn(
                delay: const Duration(milliseconds: 100),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Take your shop online', style: landingDisplayFont(size: 56, weight: FontWeight.w600)),
                      TextSpan(
                        text: ', in one afternoon.',
                        style: landingDisplayFont(size: 56, weight: FontWeight.w600, color: const Color(0xFF2F8F63)),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                child: Text(
                  'Local Bazaar gives local shop owners a storefront, an order dashboard, '
                  'and a way for nearby customers to find them — all set up yourself, right now.',
                  textAlign: TextAlign.center,
                  style: landingBodyFont(size: 18),
                ),
              ),
              const SizedBox(height: 36),
              FadeSlideIn(
                delay: const Duration(milliseconds: 260),
                child: PrimaryPillButton(label: 'Set Up My Store', onPressed: onSignUp),
              ),
              const SizedBox(height: 56),
              FadeSlideIn(
                delay: const Duration(milliseconds: 340),
                child: Transform.rotate(
                  angle: -0.012,
                  child: const BrowserFrame(imageAsset: 'docs/screenshots/onboarding/08-dashboard.png'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureSection extends StatelessWidget {
  final List<_Feature> features;
  const _FeatureSection({required this.features});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 20,
            children: [
              for (int i = 0; i < features.length; i++)
                FadeSlideIn(delay: Duration(milliseconds: i * 90), child: _FeatureCard(feature: features[i])),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  final List<_OnboardingStep> steps;
  const _HowItWorksSection({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FadeSlideIn(child: EyebrowPill(label: 'How it works')),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Text(
                  'From sign-up to your first sale, in four steps',
                  style: landingDisplayFont(size: 32, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 48),
              for (int i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(height: 40),
                FadeSlideIn(
                  delay: Duration(milliseconds: i * 80),
                  child: _StepRow(step: steps[i], reversed: i.isOdd),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final _OnboardingStep step;
  final bool reversed;
  const _StepRow({required this.step, required this.reversed});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final Widget textBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: LandingPalette.ink, shape: BoxShape.circle),
              child: Text(
                '${step.number}',
                style: landingDisplayFont(size: 16, weight: FontWeight.w600, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            Text(step.title, style: landingDisplayFont(size: 24, weight: FontWeight.w600)),
            const SizedBox(height: 10),
            Text(step.description, style: landingBodyFont(size: 15.5)),
          ],
        );
        final Widget imageBlock = BrowserFrame(imageAsset: step.imageAsset);

        if (constraints.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [imageBlock, const SizedBox(height: 24), textBlock],
          );
        }
        final List<Widget> children = [
          Expanded(child: textBlock),
          const SizedBox(width: 48),
          Expanded(child: imageBlock),
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: reversed ? children.reversed.toList() : children,
        );
      },
    );
  }
}

class _ClosingCta extends StatelessWidget {
  final VoidCallback onSignUp;
  const _ClosingCta({required this.onSignUp});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 56),
              decoration: BoxDecoration(color: LandingPalette.ink, borderRadius: BorderRadius.circular(28)),
              child: Column(
                children: [
                  Text(
                    'Ready to open your shop?',
                    textAlign: TextAlign.center,
                    style: landingDisplayFont(size: 32, weight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'It takes about as long as making a cup of chai.',
                    textAlign: TextAlign.center,
                    style: landingBodyFont(size: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 28),
                  PrimaryPillButton(
                    label: 'Set Up My Store',
                    onPressed: onSignUp,
                    background: Colors.white,
                    foreground: LandingPalette.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final VoidCallback onLogIn;
  const _Footer({required this.onLogIn});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 12,
            children: [
              Text('© 2026 Local Bazaar', style: landingBodyFont(size: 13, color: LandingPalette.shade40)),
              TextButton(
                onPressed: onLogIn,
                style: TextButton.styleFrom(foregroundColor: LandingPalette.shade60),
                child: Text('Log In', style: landingBodyFont(size: 13, color: LandingPalette.shade60)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feature {
  final IconData icon;
  final String title;
  final String description;
  const _Feature({required this.icon, required this.title, required this.description});
}

class _FeatureCard extends StatefulWidget {
  final _Feature feature;
  const _FeatureCard({required this.feature});

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
        width: 320,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: LandingPalette.canvasElevated,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LandingPalette.hairline),
          boxShadow: _hover
              ? [BoxShadow(color: LandingPalette.ink.withOpacity(0.08), blurRadius: 32, offset: const Offset(0, 16))]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: LandingPalette.aloe, shape: BoxShape.circle),
              child: Icon(widget.feature.icon, color: LandingPalette.ink, size: 24),
            ),
            const SizedBox(height: 20),
            Text(widget.feature.title, style: landingDisplayFont(size: 18, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(widget.feature.description, style: landingBodyFont(size: 14.5)),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStep {
  final int number;
  final String title;
  final String description;
  final String imageAsset;
  const _OnboardingStep({
    required this.number,
    required this.title,
    required this.description,
    required this.imageAsset,
  });
}
