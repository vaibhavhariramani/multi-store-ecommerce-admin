import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_kit.dart';

/// Country → Region cascading picker. Regions have no dedicated model or
/// display-name field anywhere in this codebase (confirmed: `Regions` is
/// read everywhere as a raw map, keyed by `Country`/`RegionHeadID`/
/// `ShopsList`), so the document id itself is the region's name (the same
/// convention `StoreCodes/{code}` uses), which is what's shown here.
///
/// Regions are presented as chips rather than a second dropdown: the list
/// per country is small, and seeing the options at once is faster than
/// opening a menu to discover there were only three.
class PickRegionStep extends StatelessWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const PickRegionStep({Key? key, required this.controller, required this.onNext}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.allRegions.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OnboardingHeading(
              title: "Where's your shop?",
              subtitle: 'Loading the markets we currently cover…',
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Container(
                    width: 120,
                    height: 40,
                    decoration: BoxDecoration(
                      color: LandingPalette.hairline.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      }

      final List<Map<String, dynamic>> regions = controller.regionsForSelectedCountry;
      final Map<String, dynamic>? selectedRegion = controller.selectedRegion.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingHeading(
            title: "Where's your shop?",
            subtitle: 'Customers nearby will find you under this market.',
          ),
          const SizedBox(height: 28),
          if (controller.hasCountryData)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Country',
                filled: true,
                fillColor: LandingPalette.canvasElevated,
                labelStyle: landingBodyFont(size: 14, color: LandingPalette.shade60),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: LandingPalette.hairline),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: LandingPalette.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: LandingPalette.ink, width: 1.6),
                ),
              ),
              value: controller.selectedCountry.value.isEmpty ? null : controller.selectedCountry.value,
              items: controller.countries
                  .map((c) => DropdownMenuItem(value: c, child: Text(c, style: landingBodyFont(size: 15, color: LandingPalette.ink))))
                  .toList(),
              onChanged: (value) {
                controller.selectedCountry.value = value ?? '';
                controller.selectedRegion.value = null;
                controller.saveProgress();
              },
            ),
          ),
          if (regions.isEmpty && controller.hasCountryData) ...[
            const SizedBox(height: 24),
            Text('Pick a country to see the markets we cover there.', style: landingBodyFont(size: 14)),
          ],
          if (regions.isNotEmpty) ...[
            SizedBox(height: controller.hasCountryData ? 28 : 0),
            Text('Nearest market', style: landingDisplayFont(size: 16, weight: FontWeight.w600)),
            const SizedBox(height: 12),
            // Deliberately not wrapped in a labelled Semantics container:
            // Flutter merges such a wrapper into each child button's own
            // name, so every chip ended up announcing as "Nearest market
            // options <region id>" instead of just the market's name.
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final Map<String, dynamic> region in regions)
                  _RegionChip(
                    label: controller.regionDisplayName(region),
                    selected: selectedRegion != null && selectedRegion['id'] == region['id'],
                    onTap: () => controller.selectedRegion.value = region,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          AnimatedOpacity(
            opacity: selectedRegion == null ? 0.45 : 1,
            duration: const Duration(milliseconds: 250),
            child: PrimaryPillButton(
              label: 'Continue',
              onPressed: selectedRegion == null ? () {} : onNext,
            ),
          ),
        ],
      );
    });
  }
}

class _RegionChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RegionChip({required this.label, required this.selected, required this.onTap});

  @override
  State<_RegionChip> createState() => _RegionChipState();
}

class _RegionChipState extends State<_RegionChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: widget.selected
                  ? LandingPalette.ink
                  : (_hover ? LandingPalette.aloe : LandingPalette.canvasElevated),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: widget.selected ? LandingPalette.ink : LandingPalette.hairline,
              ),
            ),
            child: Text(
              widget.label,
              style: landingBodyFont(
                size: 14,
                weight: FontWeight.w500,
                color: widget.selected ? Colors.white : LandingPalette.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
