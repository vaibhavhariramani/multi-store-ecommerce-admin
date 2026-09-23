import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../onboarding_controller.dart';

/// Country → Region cascading picker. Regions have no dedicated model or
/// display-name field anywhere in this codebase (confirmed: `Regions` is
/// read everywhere as a raw map, keyed by `Country`/`RegionHeadID`/
/// `ShopsList`) - the document id itself is the region's name (the same
/// convention `StoreCodes/{code}` uses), which is what's shown here.
class PickRegionStep extends StatelessWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const PickRegionStep({Key? key, required this.controller, required this.onNext}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.allRegions.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Which market is your shop closest to?'),
                const SizedBox(height: 24),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Country'),
                  value: controller.selectedCountry.value.isEmpty ? null : controller.selectedCountry.value,
                  items: controller.countries
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) {
                    controller.selectedCountry.value = value ?? '';
                    controller.selectedRegion.value = null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Map<String, dynamic>>(
                  decoration: const InputDecoration(labelText: 'Nearest market / region'),
                  value: controller.selectedRegion.value,
                  items: controller.regionsForSelectedCountry
                      .map((r) => DropdownMenuItem(value: r, child: Text(r['id']?.toString() ?? '')))
                      .toList(),
                  onChanged: (value) => controller.selectedRegion.value = value,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: controller.selectedRegion.value == null ? null : onNext,
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
