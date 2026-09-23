import 'package:flutter/material.dart';

import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';

/// The payoff screen. Onboarding shouldn't end on "you're all set" - it
/// should end by showing the owner the thing that now exists because of
/// the answers they gave: a named shop, a live public storefront at a
/// real address, and a product on its shelves. Everything listed here is
/// genuinely created by this point in the flow (see
/// OnboardingController.createShop and the product step), so this is a
/// receipt, not a congratulation.
class FirstWinStep extends StatefulWidget {
  final OnboardingController controller;
  final int productCount;
  final VoidCallback onGoToDashboard;

  const FirstWinStep({
    required this.controller,
    required this.productCount,
    required this.onGoToDashboard,
    Key? key,
  }) : super(key: key);

  @override
  State<FirstWinStep> createState() => _FirstWinStepState();
}

class _FirstWinStepState extends State<FirstWinStep> {
  int _revealed = 0;

  @override
  void initState() {
    super.initState();
    // Staggered reveal: the list builds itself in front of the owner,
    // which reads as "this was just made for you" rather than a static
    // summary that was always going to be there.
    for (int i = 1; i <= 3; i++) {
      Future.delayed(Duration(milliseconds: 260 * i), () {
        if (mounted) setState(() => _revealed = i);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String shopName = widget.controller.shopName.value;
    final String storeCode = widget.controller.storeCode.value;
    final String category = widget.controller.shopCategory.value;
    final String name = widget.controller.ownerFirstName;
    final bool narrow = MediaQuery.of(context).size.width < 640;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EyebrowPill(label: 'Your shop is live'),
        const SizedBox(height: 20),
        Text(
          name.isEmpty ? "That's it — you're open." : "That's it, $name — you're open.",
          style: landingDisplayFont(size: narrow ? 28 : 36, weight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Text(
          shopName.isEmpty
              ? 'Here’s what we set up while you answered those questions.'
              : 'Here’s what we set up for $shopName while you answered those questions.',
          style: landingBodyFont(size: 15.5),
        ),
        const SizedBox(height: 28),
        _RevealTile(
          visible: _revealed >= 1,
          icon: Icons.public_rounded,
          title: 'A public storefront',
          subtitle: storeCode.isEmpty
              ? 'Published and ready for customers.'
              : 'Published at /store/$storeCode — share that link anywhere.',
        ),
        const SizedBox(height: 12),
        _RevealTile(
          visible: _revealed >= 2,
          icon: Icons.inventory_2_rounded,
          // The product step is skippable, so this has to read honestly
          // either way rather than claiming a shelf that's still empty.
          title: switch (widget.productCount) {
            0 => 'Shelves ready for your first product',
            1 => '1 product on the shelves',
            _ => '${widget.productCount} products on the shelves',
          },
          subtitle: widget.productCount == 0
              ? 'Add one from your dashboard whenever you’re ready.'
              : 'Customers can see and order these right now.',
        ),
        const SizedBox(height: 12),
        _RevealTile(
          visible: _revealed >= 3,
          icon: Icons.dashboard_customize_rounded,
          title: 'A dashboard set up for you',
          subtitle: category.isEmpty
              ? 'Orders, customers and storefront controls, all in one place.'
              : 'Tuned for a $category shop — orders, customers and storefront controls.',
        ),
        const SizedBox(height: 32),
        PrimaryPillButton(label: 'Go to My Dashboard', onPressed: widget.onGoToDashboard),
        const SizedBox(height: 16),
        Text(
          'Next up: your first order. We’ll walk you through it when it lands.',
          style: landingBodyFont(size: 13, color: LandingPalette.shade40),
        ),
      ],
    );
  }
}

class _RevealTile extends StatelessWidget {
  final bool visible;
  final IconData icon;
  final String title;
  final String subtitle;

  const _RevealTile({
    required this.visible,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.18),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: LandingPalette.canvasElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LandingPalette.hairline),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: LandingPalette.aloe, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: LandingPalette.ink),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: landingBodyFont(size: 14.5, weight: FontWeight.w600, color: LandingPalette.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: landingBodyFont(size: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
