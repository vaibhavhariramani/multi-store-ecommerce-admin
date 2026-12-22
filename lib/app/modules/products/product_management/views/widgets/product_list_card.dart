import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../../../constants/constants.dart';
import '../../../../../../models/Product.dart';
import '../../../../../../models/ProductDealType.dart';
import '../../../../../../themes/app_theme.dart';

/// One card design for every product list in the admin panel. Replaces 5
/// near-identical, independently-maintained cards (MasterCard, ProductCard,
/// ScheduledProductCard, PublishedProductCard, HotDealProductCard) that
/// rendered the same fields with only cosmetic differences — see
/// docs/architecture/CURRENT_ARCHITECTURE.md.
class ProductListCard extends StatefulWidget {
  final Product product;
  final bool isPublishedNow;
  final bool isScheduled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onPublishedChanged;
  final bool isBusy;

  const ProductListCard({
    Key? key,
    required this.product,
    required this.isPublishedNow,
    required this.isScheduled,
    required this.onEdit,
    required this.onDelete,
    required this.onPublishedChanged,
    this.isBusy = false,
  }) : super(key: key);

  @override
  State<ProductListCard> createState() => _ProductListCardState();
}

class _ProductListCardState extends State<ProductListCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final Product product = widget.product;
    final bool hasOffer =
        product.discount != null && product.discount != product.price;
    final String currency = product.currency_type?.toString() ?? '';

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: AppSurfaces.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
              color: _hover ? AppSurfaces.borderStrong : AppSurfaces.border),
          boxShadow:
              _hover ? AppSurfaces.cardShadowHover : AppSurfaces.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image inset within the card rather than bleeding to its
            // edges, so a product photo on a white background still has
            // a visible frame.
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: AspectRatio(
                aspectRatio: 1.25,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: AppSurfaces.subtle),
                      CachedNetworkImage(
                        imageUrl: (product.img_token?.isNotEmpty ?? false)
                            ? product.img_token!
                            : noImg,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Center(
                          child: Icon(Icons.image_outlined,
                              color: Color(0xff98A2B3), size: 28),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: _StatusBadge(
                            published: widget.isPublishedNow,
                            scheduled: widget.isScheduled),
                      ),
                      if (product.deal_type == ProductDealType.HOTDEALS)
                        const Positioned(
                            top: 8, right: 8, child: _HotDealBadge()),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(color: AppColors.black),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (product.category ?? '').toString().isNotEmpty
                          ? product.category.toString()
                          : 'Uncategorised',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: AppColors.grey),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$currency ${(product.discount ?? product.price).toStringAsFixed(0)}',
                          style: AppText.font(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: AppColors.black,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (hasOffer) ...[
                          const SizedBox(width: 6),
                          Text(
                            product.price.toStringAsFixed(0),
                            style: AppText.caption.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color: const Color(0xff98A2B3),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            textAlign: TextAlign.right,
                            '${product.count} in stock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              color: product.count <= 5
                                  ? AppSemanticColors.warning
                                  : AppColors.grey,
                              fontWeight: product.count <= 5
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  _ActionIcon(
                    icon: Icons.edit_outlined,
                    tooltip: 'Edit',
                    onTap: widget.isBusy ? null : widget.onEdit,
                  ),
                  _ActionIcon(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete',
                    hoverColor: AppSemanticColors.danger,
                    onTap: widget.isBusy ? null : widget.onDelete,
                  ),
                  const Spacer(),
                  Text(
                    widget.isPublishedNow ? 'Live' : 'Hidden',
                    style: AppText.caption.copyWith(
                      color: widget.isPublishedNow
                          ? AppColors.brandDeep
                          : AppColors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  // Transform.scale only shrinks the paint, not the layout
                  // box, so the full-size switch overflowed narrow cards.
                  SizedBox(
                    width: 44,
                    height: 32,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Switch(
                        value: widget.isPublishedNow,
                        activeColor: Colors.white,
                        activeTrackColor: AppColors.brand,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: AppSurfaces.borderStrong,
                        trackOutlineColor:
                            WidgetStateProperty.all(Colors.transparent),
                        onChanged:
                            widget.isBusy ? null : widget.onPublishedChanged,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool published;
  final bool scheduled;
  const _StatusBadge({required this.published, required this.scheduled});

  @override
  Widget build(BuildContext context) {
    final String label =
        published ? 'Published' : (scheduled ? 'Scheduled' : 'Draft');
    final Color color = published
        ? AppSemanticColors.success
        : (scheduled ? AppSemanticColors.warning : AppColors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: AppSurfaces.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppText.caption.copyWith(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
                fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _HotDealBadge extends StatelessWidget {
  const _HotDealBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xffF97316), Color(0xffE11D48)]),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department_rounded,
              color: Colors.white, size: 12),
          const SizedBox(width: 3),
          Text(
            'Hot deal',
            style: AppText.caption.copyWith(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color? hoverColor;
  final VoidCallback? onTap;
  const _ActionIcon(
      {required this.icon,
      required this.tooltip,
      this.hoverColor,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 18),
      color: AppColors.grey,
      hoverColor: (hoverColor ?? AppColors.brand).withOpacity(0.08),
      highlightColor: (hoverColor ?? AppColors.brand).withOpacity(0.12),
      visualDensity: VisualDensity.compact,
    );
  }
}
