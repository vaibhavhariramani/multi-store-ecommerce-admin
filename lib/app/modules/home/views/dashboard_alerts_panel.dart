import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:iconly/iconly.dart';

import '../../../../models/Product.dart';
import '../../../../themes/app_theme.dart';
import '../../../widgets/components/metric_card.dart';
import '../controllers/home_controller.dart';

/// Sits below the dashboard's order-trend chart: new orders still awaiting
/// action, plus stock that's low or expiring soon. All three lists come
/// from [HomeController.loadDashboardData].
class DashboardAlertsPanel extends StatelessWidget {
  const DashboardAlertsPanel({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();
    return Obx(() {
      final bool loading = controller.isLoadingAlerts.value;
      final List<Widget> panels = [
        _AlertCard(
          title: 'New orders',
          icon: IconlyLight.bag,
          color: AppSemanticColors.info,
          emptyText: 'No new orders waiting.',
          loading: loading,
          rows: controller.newlyPlacedOrders
              .map((Map<String, dynamic> o) => _AlertRow(
                    title: o['name']?.toString().isNotEmpty == true
                        ? o['name'].toString()
                        : (o['id']?.toString() ?? ''),
                    trailing: '₹${o['total'] ?? 0}',
                  ))
              .toList(),
        ),
        _AlertCard(
          title: 'Low stock',
          icon: IconlyLight.danger,
          color: AppSemanticColors.warning,
          emptyText: 'No products running low.',
          loading: loading,
          rows: controller.lowStockProducts
              .map((Product p) => _AlertRow(title: p.name, trailing: '${p.count} left'))
              .toList(),
        ),
        _AlertCard(
          title: 'Expiring soon',
          icon: IconlyLight.time_circle,
          color: AppSemanticColors.danger,
          emptyText: 'Nothing expiring in the next 7 days.',
          loading: loading,
          rows: controller.expiringSoonProducts
              .map((Product p) => _AlertRow(
                    title: p.name,
                    trailing: p.expires_on != null ? DateFormat('d MMM').format(p.expires_on!) : '',
                  ))
              .toList(),
        ),
      ];

      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns = constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 560
                  ? 2
                  : 1;
          const double gap = AppSpacing.lg;
          final double itemWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final Widget p in panels) SizedBox(width: itemWidth, child: p)],
          );
        },
      );
    });
  }
}

class _AlertRow {
  final String title;
  final String trailing;
  const _AlertRow({required this.title, required this.trailing});
}

class _AlertCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String emptyText;
  final bool loading;
  final List<_AlertRow> rows;

  const _AlertCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.emptyText,
    required this.loading,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
        boxShadow: AppSurfaces.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: color, size: 17),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(title, style: AppText.cardTitle.copyWith(color: AppColors.black)),
                ),
                if (!loading)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      color: rows.isEmpty ? AppSurfaces.subtle : color.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: rows.isEmpty ? Border.all(color: AppSurfaces.border) : null,
                    ),
                    child: Text(
                      '${rows.length}',
                      style: AppText.caption.copyWith(
                        color: rows.isEmpty ? AppColors.grey : color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 196,
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBar(height: 14),
                        SizedBox(height: 16),
                        SkeletonBar(width: 180, height: 14),
                        SizedBox(height: 16),
                        SkeletonBar(width: 220, height: 14),
                      ],
                    ),
                  )
                : rows.isEmpty
                    ? _Empty(text: emptyText)
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, indent: 18, endIndent: 18),
                        itemBuilder: (BuildContext context, int i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  rows[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.bodySmall.copyWith(
                                    color: AppColors.black,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                rows[i].trailing,
                                style: AppText.bodySmall.copyWith(
                                  color: AppColors.grey,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppSemanticColors.successBg, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: AppSemanticColors.success, size: 20),
          ),
          const SizedBox(height: 10),
          Text(text, style: AppText.bodySmall.copyWith(color: AppColors.grey)),
        ],
      ),
    );
  }
}
