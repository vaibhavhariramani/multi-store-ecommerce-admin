import 'package:flutter/material.dart';

import '../../widgets/components/brand_mark.dart';

/// The public marketing page shown at `/` for logged-out visitors —
/// explains what Local Bazaar is and how a merchant gets their store
/// online, with a "Sign Up" CTA into the onboarding flow and a "Log In"
/// link into the real dashboard shell's existing login screen.
class LandingPageView extends StatelessWidget {
  final VoidCallback onSignUp;
  final VoidCallback onLogIn;

  const LandingPageView({Key? key, required this.onSignUp, required this.onLogIn})
      : super(key: key);

  static const List<_OnboardingStep> _onboardingSteps = [
    _OnboardingStep(
      number: 1,
      title: 'Sign up',
      description: 'Enter your shop and contact details — you\'re signed in immediately, no waiting for approval.',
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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: 160,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(height: 56, width: 160, child: const BrandMark()),
                      ),
                    ),
                    TextButton(onPressed: onLogIn, child: const Text('Log In')),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      children: [
                        Text(
                          'Take your shop online, in one afternoon.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Local Bazaar gives local shop owners a storefront, an order dashboard, '
                          'and a way for nearby customers to find them — all set up yourself, right now.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: onSignUp,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Set Up My Store', style: TextStyle(fontSize: 16)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 24,
                      runSpacing: 24,
                      children: _features.map((f) => _FeatureCard(feature: f)).toList(),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      children: [
                        Text(
                          'From sign-up to your first sale, in four steps',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 32),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 24,
                          runSpacing: 24,
                          children: _onboardingSteps.map((s) => _OnboardingStepCard(step: s)).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 48)),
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

class _OnboardingStepCard extends StatelessWidget {
  final _OnboardingStep step;
  const _OnboardingStepCard({required this.step});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Container(
                color: theme.cardColor,
                child: Image.asset(step.imageAsset, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: theme.primaryColor,
                child: Text(
                  '${step.number}',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(step.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(step.description, style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor)),
        ],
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

class _FeatureCard extends StatelessWidget {
  final _Feature feature;
  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: 280,
      child: Card(
        elevation: 0,
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(feature.icon, color: theme.primaryColor, size: 32),
              const SizedBox(height: 12),
              Text(feature.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(feature.description, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
            ],
          ),
        ),
      ),
    );
  }
}
