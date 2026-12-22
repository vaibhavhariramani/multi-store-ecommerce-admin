import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../models/Product.dart';
import '../../../../../themes/app_theme.dart';
import '../../../../routes/app_pages.dart';
import '../../../../widgets/components/metric_card.dart';
import '../controllers/product_management_controller.dart';
import 'widgets/product_form_dialog.dart';
import 'widgets/product_list_card.dart';

/// Replaces Master List + the orphaned Hot Deals page + the
/// easter-egg-only Scheduled/Published pages with one screen: search,
/// status filter chips, and one card design. See
/// docs/architecture/CURRENT_ARCHITECTURE.md for why those existed as 4
/// separate, largely-unreachable pages before this.
class ProductManagementView extends GetView<ProductManagementController> {
  const ProductManagementView({Key? key}) : super(key: key);

  static const SliverGridDelegate _grid = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 300,
    mainAxisSpacing: AppSpacing.lg,
    crossAxisSpacing: AppSpacing.lg,
    // 0.70 left phone-width cards (~170 pt) about 27 pt too short for the
    // name, price and action rows, so they overflowed.
    childAspectRatio: 0.62,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        final bool loading = controller.isLoading.value;
        final List<Product> products = controller.visibleProducts;
        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PageHeader(controller: controller),
                      const SizedBox(height: AppSpacing.xl),
                      _Toolbar(controller: controller),
                    ],
                  ),
                ),
              ),
              if (loading)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                  sliver: SliverGrid(
                    gridDelegate: _grid,
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => const _ProductCardSkeleton(),
                      childCount: 8,
                    ),
                  ),
                )
              else if (products.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: _EmptyState(controller: controller))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 48),
                  sliver: SliverGrid(
                    gridDelegate: _grid,
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final Product product = products[index];
                        return ProductListCard(
                          product: product,
                          isPublishedNow: controller.isPublishedNow(product),
                          isScheduled: controller.isScheduled(product),
                          isBusy: controller.isSaving.value,
                          onEdit: () => Get.dialog(
                            ProductFormDialog(controller: controller, existing: product),
                          ),
                          onDelete: () => _confirmDelete(context, product),
                          onPublishedChanged: (published) =>
                              controller.setPublished(product.id!, published),
                        );
                      },
                      childCount: products.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  void _confirmDelete(BuildContext context, Product product) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete product?'),
        content: Text('This permanently removes "${product.name}". This cannot be undone.'),
        actions: [
          OutlinedButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppSemanticColors.danger),
            onPressed: () {
              Get.back();
              controller.deleteProduct(product.id!);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final ProductManagementController controller;
  const _PageHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    final Widget title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('CATALOG', style: AppText.eyebrow.copyWith(color: AppColors.brandDeep)),
        const SizedBox(height: 6),
        Text('Products', style: AppText.pageTitle.copyWith(color: AppColors.black)),
        const SizedBox(height: 4),
        Obx(() => Text(
              controller.isLoading.value
                  ? 'Loading your catalog…'
                  : '${controller.allProducts.length} products · '
                      '${controller.publishedCount} live in your store',
              style: AppText.body.copyWith(color: AppColors.grey),
            )),
      ],
    );
    final Widget actions = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        OutlinedButton.icon(
          onPressed: () => Get.toNamed(Routes.PRODUCTS_LISTING),
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: const Text('Bulk upload'),
        ),
        ElevatedButton.icon(
          onPressed: () => Get.dialog(ProductFormDialog(controller: controller)),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Add product'),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => c.maxWidth < 640
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: AppSpacing.lg), actions],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [Expanded(child: title), actions],
            ),
    );
  }
}

/// Search and status filters on one bar, so "what am I looking at" is a
/// single control surface rather than a text field and a loose row of
/// chips.
class _Toolbar extends StatelessWidget {
  final ProductManagementController controller;
  const _Toolbar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final Widget search = SizedBox(
      height: 42,
      child: TextField(
        onChanged: (value) => controller.searchQuery.value = value,
        style: AppText.body.copyWith(color: AppColors.black),
        decoration: const InputDecoration(
          hintText: 'Search name, barcode, category or brand',
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.grey),
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
        boxShadow: AppSurfaces.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) => c.maxWidth < 820
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  search,
                  const SizedBox(height: AppSpacing.md),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _Segments(controller: controller),
                  ),
                ],
              )
            : Row(
                children: [
                  SizedBox(width: 360, child: search),
                  const Spacer(),
                  _Segments(controller: controller),
                ],
              ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  final ProductManagementController controller;
  const _Segments({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppSurfaces.subtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppSurfaces.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _segment('All', controller.allProducts.length, ProductStatusFilter.all),
              _segment('Published', controller.publishedCount, ProductStatusFilter.published),
              _segment('Scheduled', controller.scheduledCount, ProductStatusFilter.scheduled),
              _segment('Hot deals', controller.hotDealsCount, ProductStatusFilter.hotDeals),
            ],
          ),
        ));
  }

  Widget _segment(String label, int count, ProductStatusFilter value) {
    final bool selected = controller.statusFilter.value == value;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => controller.statusFilter.value = value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppSurfaces.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            boxShadow: selected ? AppSurfaces.cardShadow : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.bodySmall.copyWith(
                  color: selected ? AppColors.black : AppColors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? AppColors.brandSoft : AppSurfaces.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$count',
                  style: AppText.caption.copyWith(
                    color: selected ? AppColors.brandDeep : AppColors.grey,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 1.25, child: SkeletonBar(height: double.infinity, radius: 10)),
          SizedBox(height: AppSpacing.lg),
          SkeletonBar(width: 150, height: 14),
          SizedBox(height: 8),
          SkeletonBar(width: 90, height: 12),
          SizedBox(height: 16),
          SkeletonBar(width: 70, height: 18),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ProductManagementController controller;
  const _EmptyState({required this.controller});

  @override
  Widget build(BuildContext context) {
    final bool filtered = controller.statusFilter.value != ProductStatusFilter.all ||
        controller.searchQuery.value.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.brandSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.inventory_2_outlined, size: 28, color: AppColors.brandDeep),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              filtered ? 'No products match' : 'Your catalog is empty',
              style: AppText.sectionTitle.copyWith(color: AppColors.black),
            ),
            const SizedBox(height: 6),
            Text(
              filtered
                  ? 'Try a different search, or switch back to All.'
                  : 'Add your first product and it can go live in your store straight away.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.grey),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (filtered)
              OutlinedButton(
                onPressed: () => controller.statusFilter.value = ProductStatusFilter.all,
                child: const Text('Show all products'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => Get.dialog(ProductFormDialog(controller: controller)),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add product'),
              ),
          ],
        ),
      ),
    );
  }
}
