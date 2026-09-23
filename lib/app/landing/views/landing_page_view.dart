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
            const SliverToBoxAdapter(child: SizedBox(height: 48)),
          ],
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
