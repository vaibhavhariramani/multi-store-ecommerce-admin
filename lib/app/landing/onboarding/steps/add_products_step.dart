import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../modules/products/product_management/controllers/product_management_controller.dart';
import '../../../modules/products/product_management/views/widgets/product_form_dialog.dart';
import '../onboarding_controller.dart';

/// Reuses the existing product create dialog/controller unchanged
/// (ProductManagementController resolves the current shop itself via
/// FetchService.fetchShopId, which now finds the shop this wizard just
/// created via its `shopAdmin` field) rather than re-implementing product
/// creation. Requires at least one product before "Finish."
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

  @override
  void initState() {
    super.initState();
    _productController = Get.put(ProductManagementController());
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    await widget.controller.sendWelcomeEmail();
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text('Add at least one product to finish setting up your store.'),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(() {
              if (_productController.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              final products = _productController.allProducts;
              if (products.isEmpty) {
                return const Center(child: Text('No products yet.'));
              }
              return ListView.builder(
                itemCount: products.length,
                itemBuilder: (context, i) => ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(products[i].name),
                  subtitle: Text('${products[i].currency_type} ${products[i].price}'),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
            onPressed: () {
              // ProductFormDialog's own Get.back() (fired after a
              // successful create) was observed, live, to not actually
              // close the dialog when it's shown from this onboarding
              // flow's own GetMaterialApp (confirmed via the Playwright
              // E2E suite: the product was created correctly in
              // Firestore and picked up into allProducts, but the dialog
              // stayed on screen). A first fix attempt guarded on
              // `Get.isDialogOpen`, but that still didn't close it -
              // GetX's own internal open/closed bookkeeping had already
              // flipped to "closed" from the failed attempt, even though
              // the widget was still on screen, so that guard silently
              // no-opped. Going around GetX entirely and popping via
              // Flutter's own root Navigator (guarded by canPop(), so
              // this is a no-op on any run where the dialog *did* close
              // normally) is what actually works. Root cause of GetX's
              // desync here wasn't pinned down; this fix lives in this
              // onboarding-only code rather than touching the shared
              // dialog widget, which works fine from the main admin app.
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
            },
          ),
          const SizedBox(height: 16),
          Obx(
            () => ElevatedButton(
              onPressed: (_productController.allProducts.isEmpty || _finishing) ? null : _finish,
              child: _finishing
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Finish'),
            ),
          ),
        ],
      ),
    );
  }
}
