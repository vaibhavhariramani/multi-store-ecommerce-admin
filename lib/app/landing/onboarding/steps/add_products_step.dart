import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../modules/products/product_management/controllers/product_management_controller.dart';
import '../../../modules/products/product_management/views/widgets/product_form_dialog.dart';
import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_kit.dart';

/// Reuses the existing product create dialog/controller unchanged
/// (ProductManagementController resolves the current shop itself via
/// FetchService.fetchShopId, which now finds the shop this wizard just
/// created via its `shopAdmin` field) rather than re-implementing product
/// creation. Requires at least one product before finishing - this is the
/// step that turns an empty account into a storefront with something on
/// it, which is the actual first win here.
class AddProductsStep extends StatefulWidget {
  final OnboardingController controller;
  final VoidCallback onFinish;

  const AddProductsStep({Key? key, required this.controller, required this.onFinish}) : super(key: key);

  @override
  State<AddProductsStep> createState() => _AddProductsStepState();
}

class _AddProductsStepState extends State<AddProductsStep> {
  late final ProductManagementController _productController;
  bool _finishing = false;

  /// The answer from the "what do you sell?" step earns its keep here:
  /// a grocer and a boutique get different example products, so the empty
  /// state reads as advice rather than filler.
  static const Map<String, String> _exampleByCategory = {
    'Grocery': 'e.g. Fresh tomatoes, 1kg — ₹49',
    'Fashion': 'e.g. Cotton kurta, medium — ₹899',
    'Electronics': 'e.g. Fast charger, 33W — ₹1,299',
    'Pharmacy': 'e.g. Paracetamol strip — ₹35',
    'Restaurant': 'e.g. Butter chicken, full — ₹320',
    'General Store': 'e.g. Detergent bar, 250g — ₹25',
  };

  @override
  void initState() {
    super.initState();
    _productController = Get.put(ProductManagementController());
  }

  void _finish() {
    setState(() => _finishing = true);
    // The welcome email is sent by the wizard itself (see
    // OnboardingWizardView._finishOnboarding) so the "skip for now" path
    // gets one too.
    widget.onFinish();
  }

  void _openProductDialog() {
    // ProductFormDialog's own Get.back() (fired after a successful
    // create) was observed, live, to not actually close the dialog when
    // it's shown from this onboarding flow's own GetMaterialApp
    // (confirmed via the Playwright E2E suite: the product was created
    // correctly in Firestore and picked up into allProducts, but the
    // dialog stayed on screen). A first fix attempt guarded on
    // `Get.isDialogOpen`, but that still didn't close it - GetX's own
    // internal open/closed bookkeeping had already flipped to "closed"
    // from the failed attempt, even though the widget was still on
    // screen, so that guard silently no-opped. Going around GetX
    // entirely and popping via Flutter's own root Navigator (guarded by
    // canPop(), so this is a no-op on any run where the dialog *did*
    // close normally) is what actually works. Root cause of GetX's
    // desync here wasn't pinned down; this fix lives in this
    // onboarding-only code rather than touching the shared dialog
    // widget, which works fine from the main admin app.
    final int countBeforeOpening = _productController.allProducts.length;
    Get.dialog(ProductFormDialog(controller: _productController));
    late final Worker worker;
    worker = ever(_productController.allProducts, (List products) {
      if (products.length > countBeforeOpening) {
        final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) navigator.pop();
        worker.dispose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final String category = widget.controller.shopCategory.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OnboardingHeading(
          title: 'Put something on the shelves',
          subtitle: 'Add one product now so your storefront goes live with something real on it. '
              'You can bulk-add the rest later.',
        ),
        const SizedBox(height: 28),
        Obx(() {
          if (_productController.isLoading.value) {
            return const _ProductSkeleton();
          }
          final products = _productController.allProducts;
          if (products.isEmpty) {
            return _EmptyShelf(
              example: _exampleByCategory[category] ?? 'e.g. Your best seller',
              onAdd: _openProductDialog,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < products.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _ProductRow(
                  name: products[i].name,
                  price: '${products[i].currency_type} ${products[i].price}',
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _openProductDialog,
                  icon: const Icon(Icons.add_rounded, size: 18, color: LandingPalette.ink),
                  label: Text(
                    'Add Product',
                    style: landingBodyFont(size: 14, weight: FontWeight.w600, color: LandingPalette.ink),
                  ),
                ),
              ),
            ],
          );
        }),
        const SizedBox(height: 28),
        Obx(
          () => _finishing
              ? Row(
                  children: [
                    const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: LandingPalette.ink),
                    ),
                    const SizedBox(width: 14),
                    Text('Publishing your storefront…', style: landingBodyFont(size: 14)),
                  ],
                )
              : AnimatedOpacity(
                  opacity: _productController.allProducts.isEmpty ? 0.45 : 1,
                  duration: const Duration(milliseconds: 250),
                  child: PrimaryPillButton(
                    label: 'Finish',
                    onPressed: _productController.allProducts.isEmpty ? () {} : _finish,
                  ),
                ),
        ),
      ],
    );
  }
}

/// An inviting shelf rather than "No products yet." - it shows what goes
/// here and gives the one action that fills it.
class _EmptyShelf extends StatelessWidget {
  final String example;
  final VoidCallback onAdd;
  const _EmptyShelf({required this.example, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      decoration: BoxDecoration(
        color: LandingPalette.canvasElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingPalette.hairline),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: LandingPalette.aloe, shape: BoxShape.circle),
            child: const Icon(Icons.inventory_2_rounded, color: LandingPalette.ink, size: 26),
          ),
          const SizedBox(height: 18),
          Text('Your shelf is empty', style: landingDisplayFont(size: 19, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(example, textAlign: TextAlign.center, style: landingBodyFont(size: 14)),
          const SizedBox(height: 22),
          PrimaryPillButton(label: 'Add Product', onPressed: onAdd),
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final String name;
  final String price;
  const _ProductRow({required this.name, required this.price});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: LandingPalette.canvasElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LandingPalette.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LandingPalette.aloe,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.check_rounded, size: 18, color: LandingPalette.ink),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: landingBodyFont(size: 14.5, weight: FontWeight.w600, color: LandingPalette.ink),
            ),
          ),
          Text(price, style: landingBodyFont(size: 14)),
        ],
      ),
    );
  }
}

/// A shelf-shaped skeleton rather than a spinner, so the layout doesn't
/// jump when the real rows arrive.
class _ProductSkeleton extends StatelessWidget {
  const _ProductSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Container(
            height: 68,
            decoration: BoxDecoration(
              color: LandingPalette.hairline.withOpacity(0.55),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ],
      ],
    );
  }
}
