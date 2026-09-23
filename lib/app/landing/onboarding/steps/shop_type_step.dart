import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_kit.dart';

/// The one question that earns its place in this flow: it decides the
/// shop's category (so the shop-details form never has to ask), and it
/// changes the copy and example product on the first-product step. It
/// replaces a buried dropdown in the old details form with a single
/// visual choice, which is also what makes the flow feel like it's
/// responding to the owner rather than collecting a form.
class ShopTypeStep extends StatelessWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const ShopTypeStep({required this.controller, required this.onNext, Key? key}) : super(key: key);

  /// Values map 1:1 onto the `ShopCategory` strings the rest of the app
  /// already writes to `Shops` (see shop_details_step.dart's original
  /// category list) - this is a nicer way to ask the same question, not a
  /// new taxonomy.
  static const List<_ShopType> _types = [
    _ShopType('Grocery', Icons.local_grocery_store_rounded, 'Daily essentials, fresh produce'),
    _ShopType('Fashion', Icons.checkroom_rounded, 'Clothing, footwear, accessories'),
    _ShopType('Electronics', Icons.devices_rounded, 'Phones, appliances, repairs'),
    _ShopType('Pharmacy', Icons.medical_services_rounded, 'Medicines and wellness'),
    _ShopType('Restaurant', Icons.restaurant_rounded, 'Food made to order'),
    _ShopType('General Store', Icons.storefront_rounded, 'A bit of everything'),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final String selected = controller.shopCategory.value;
      final String name = controller.ownerFirstName;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingHeading(
            title: name.isEmpty ? 'What do you sell?' : 'Nice to meet you, $name. What do you sell?',
            subtitle: "We'll use this to set up your storefront and suggest the right starting point.",
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final _ShopType type in _types)
                ChoiceCard(
                  icon: type.icon,
                  label: type.label,
                  description: type.description,
                  selected: selected == type.label,
                  onTap: () {
                    controller.shopCategory.value = type.label;
                    controller.saveProgress();
                  },
                ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              AnimatedOpacity(
                opacity: selected.isEmpty ? 0.45 : 1,
                duration: const Duration(milliseconds: 250),
                child: PrimaryPillButton(
                  label: 'Continue',
                  onPressed: selected.isEmpty ? () {} : onNext,
                ),
              ),
              const SizedBox(width: 16),
              if (selected.isEmpty)
                Text("Pick the closest match — you can change it later.", style: landingBodyFont(size: 13)),
            ],
          ),
        ],
      );
    });
  }
}

class _ShopType {
  final String label;
  final IconData icon;
  final String description;
  const _ShopType(this.label, this.icon, this.description);
}
