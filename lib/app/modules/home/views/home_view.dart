import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:get/get.dart';

import '../../../../models/UserType.dart';
import '../../../../themes/app_theme.dart';
import '../../../widgets/components/metric_card.dart';
import '../../../widgets/utils/padding_wrapper.dart';
import '../../deletion_status/controllers/deletion_status_controller.dart';
import '../../deletion_status/views/deletion_status_view.dart';
import '../controllers/home_controller.dart';
import 'dashboard_alerts_panel.dart';
import 'widgets/performance_chart_card.dart';

// These three top-level globals are pre-existing cross-file coupling, not
// introduced here: several unrelated files (billing_view.dart,
// app_pages.dart, deletion_status/component/{header,masterheader}.dart,
// products_listing's greendeal_form.dart) import this file specifically to
// use these as date-picker bounds and a shared controller instance,
// instead of each owning its own. Left in place rather than fixed here -
// untangling it means touching 5+ unrelated files' imports, out of scope
// for a dashboard redesign.
DateTime startDate = DateTime(2000);
DateTime endDate = DateTime(3000);
DeletionStatusController deletionStatusController = Get.put(DeletionStatusController());

class HomeView extends GetResponsiveView<HomeController> {
  HomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    screen.context = context;
    // GetX already calls onInit() exactly once when the (lazyPut) controller
    // is first resolved - calling it again here ran it on *every* rebuild of
    // this view (any Obx anywhere in the tree firing, window resize, etc.),
    // which re-queried Firestore for user counts/invites on each rebuild.
    // That's what made the dashboard feel like it "takes lots of time to
    // populate": it wasn't one slow load, it was being repeatedly restarted.
    return Obx(() {
      final _RoleDashboardConfig? config = _configFor(controller.userType);
      if (config == null) {
        return const Scaffold(
          body: Center(
            child: Text("You don't have enough permission to view this page"),
          ),
        );
      }
      return _RoleDashboard(controller: controller, config: config, screen: screen);
    });
  }

  /// Metrics are built from data the controller already loads - order
  /// history, customer counts, stock alerts. Revenue deliberately isn't
  /// here: nothing on this screen loads billing data, and a revenue card
  /// filled with a placeholder would be worse than no revenue card.
  static List<MetricCardData> _orderMetrics(HomeController c) => [
        MetricCardData(
          label: 'Orders this month',
          value: '${c.ordersThisMonth}',
          deltaPercent: c.ordersDeltaPercent,
          deltaContext: 'vs last month',
          trend: c.orderTrend,
        ),
        MetricCardData(
          label: 'Awaiting action',
          value: '${c.newlyPlacedOrders.length}',
          emphasis: c.newlyPlacedOrders.isEmpty ? null : AppSemanticColors.warning,
          footnote: c.newlyPlacedOrders.isEmpty
              ? 'Nothing waiting on you'
              : 'Orders placed, not yet actioned',
        ),
      ];

  _RoleDashboardConfig? _configFor(UserType userType) {
    switch (userType) {
      case UserType.ADMIN:
      case UserType.AFFILIATES:
      case UserType.COUNTRY_HEAD:
        return _RoleDashboardConfig(
          metrics: (HomeController c) => [
            MetricCardData(
              label: 'Total customers',
              value: '${c.totalCustomerCount}',
              footnote: '${c.activeUserCount.value} active · ${c.inActiveUserCount.value} inactive',
            ),
            MetricCardData(
              label: 'Orders this month',
              value: '${c.ordersThisMonth}',
              deltaPercent: c.ordersDeltaPercent,
              deltaContext: 'vs last month',
              trend: c.orderTrend,
            ),
            MetricCardData(
              label: 'Orders, last 12 months',
              value: '${c.ordersLast12Months}',
              footnote: 'Across every shop in scope',
            ),
          ],
          showAlertsPanel: false,
        );
      case UserType.MERCHANT:
        return _RoleDashboardConfig(
          metrics: (HomeController c) => [
            MetricCardData(
              label: 'Active customers',
              value: '${c.activeUserCount.value}',
              footnote: '${c.inActiveUserCount.value} inactive',
            ),
            ..._orderMetrics(c),
            MetricCardData(
              label: 'Pending invites',
              value: '${c.requestedUser.value}',
              footnote: 'Requested access',
            ),
          ],
          showAlertsPanel: false,
        );
      case UserType.SHOP_ADMIN:
        return _RoleDashboardConfig(
          metrics: (HomeController c) => [
            ..._orderMetrics(c),
            MetricCardData(
              label: 'Low stock',
              value: '${c.lowStockProducts.length}',
              higherIsBetter: false,
              emphasis: c.lowStockProducts.isEmpty ? null : AppSemanticColors.danger,
              footnote: c.lowStockProducts.isEmpty
                  ? 'Stock levels are healthy'
                  : 'Products at or below 5 units',
            ),
            MetricCardData(
              label: 'Customers',
              value: '${c.totalCustomerCount}',
              footnote: '${c.activeUserCount.value} active',
            ),
          ],
          showAlertsPanel: true,
        );
      case UserType.CUSTOMER:
      case UserType.RIDER:
        return null;
    }
  }
}

/// What differs between roles on this one dashboard — the metrics shown
/// and whether the shop-scoped alerts panel (new orders / low stock /
/// expiring soon) applies. Everything else (greeting, chart, layout) is
/// shared. This replaces 5 near-identical ~200-line view classes
/// (_RootAdminHome, _AffiliatesAdminView, _CountryAdminView,
/// _MerchantAdminView, _ShopAdminView) that differed only in this data.
class _RoleDashboardConfig {
  final List<MetricCardData> Function(HomeController) metrics;
  final bool showAlertsPanel;

  const _RoleDashboardConfig({required this.metrics, required this.showAlertsPanel});
}

class _RoleDashboard extends StatelessWidget {
  final HomeController controller;
  final _RoleDashboardConfig config;
  final ResponsiveScreen screen;

  const _RoleDashboard({
    required this.controller,
    required this.config,
    required this.screen,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => FlutterDashboardListView(
        slivers: [
          SliverVisibility(
            visible: deletionStatusController.isVisible.value,
            sliver: SliverToBoxAdapter(child: DeletionStatusView()),
          ),
          SliverVisibility(
            visible: !deletionStatusController.isVisible.value,
            sliver: PaddingWrapper(
              isSliverItem: true,
              horizontalPadding: AppSpacing.xl,
              topPadding: AppSpacing.xl,
              bottomPadding: 0,
              child: SliverToBoxAdapter(child: _GreetingHeader(controller: controller)),
            ),
          ),
          SliverVisibility(
            visible: !deletionStatusController.isVisible.value && controller.isShopRestricted.value,
            sliver: PaddingWrapper(
              isSliverItem: true,
              horizontalPadding: AppSpacing.xl,
              topPadding: AppSpacing.lg,
              child: SliverToBoxAdapter(
                child: _ShopRestrictedBanner(reason: controller.restrictionReason.value),
              ),
            ),
          ),
          SliverVisibility(
            visible: !deletionStatusController.isVisible.value,
            sliver: PaddingWrapper(
              isSliverItem: true,
              horizontalPadding: AppSpacing.xl,
              topPadding: AppSpacing.lg,
              child: SliverToBoxAdapter(
                child: Obx(() {
                  final List<MetricCardData> metrics = config.metrics(controller);
                  // Still fetching: show one skeleton per metric, shaped
                  // like the card that replaces it, so the row doesn't
                  // jump when the numbers land.
                  final bool loading =
                      controller.isLoadingChart.value || controller.isLoadingAlerts.value;
                  return _MetricGrid(
                    screen: screen,
                    children: [
                      for (int i = 0; i < metrics.length; i++)
                        loading ? const MetricCardSkeleton() : MetricCard(data: metrics[i]),
                    ],
                  );
                }),
              ),
            ),
          ),
          SliverVisibility(
            visible: !deletionStatusController.isVisible.value,
            sliver: PaddingWrapper(
              isSliverItem: true,
              horizontalPadding: AppSpacing.xl,
              topPadding: AppSpacing.xxl,
              child: SliverToBoxAdapter(
                child: Obx(
                  () => PerformanceChartCard(
                    data: controller.data,
                    isLoading: controller.isLoadingChart.value,
                  ),
                ),
              ),
            ),
          ),
          if (config.showAlertsPanel)
            SliverVisibility(
              visible: !deletionStatusController.isVisible.value,
              sliver: PaddingWrapper(
                isSliverItem: true,
                topPadding: AppSpacing.xxl,
                child: const SliverToBoxAdapter(child: DashboardAlertsPanel()),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
        ],
      ),
    );
  }
}

/// Shown to a Shop Admin whose shop a region admin has restricted (see
/// UpdateService.restrictShop / HomeController.isShopRestricted) - the
/// owner is also emailed and gets a Notifications doc at the same time
/// the restriction is applied, but this banner is what actually guarantees
/// they see it, since there's no dedicated in-app notification inbox yet.
/// Metrics laid out for the viewport rather than shrunk to fit it:
/// four across on a wide desktop, two on a laptop/tablet, one on a
/// phone. Cards keep a comfortable width instead of being squeezed into
/// a fixed column count the way the old fit(3,3,1) grid did.
class _MetricGrid extends StatelessWidget {
  final ResponsiveScreen screen;
  final List<Widget> children;

  const _MetricGrid({required this.screen, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Thresholds are for the content area, which is already ~305px
        // narrower than the window because of the sidebar - measuring
        // the window instead would leave a single card orphaned on its
        // own row at common desktop widths.
        final double width = constraints.maxWidth;
        final int columns = width >= 1020
            ? 4
            : width >= 780
                ? 3
                : width >= 520
                    ? 2
                    : 1;
        final int effectiveColumns = columns > children.length ? children.length : columns;
        const double gap = AppSpacing.lg;
        final double itemWidth = effectiveColumns <= 1
            ? width
            : (width - (gap * (effectiveColumns - 1))) / effectiveColumns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final Widget child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

class _ShopRestrictedBanner extends StatelessWidget {
  final String reason;
  const _ShopRestrictedBanner({required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppSemanticColors.dangerBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppSemanticColors.danger),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: AppSemanticColors.danger),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your shop has been suspended',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700, color: AppSemanticColors.danger),
                ),
                const SizedBox(height: 4),
                Text(
                  reason.isNotEmpty
                      ? 'Reason: $reason'
                      : 'Contact Local Bazaar support for more details.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppSemanticColors.danger),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  final HomeController controller;
  const _GreetingHeader({required this.controller});

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final String firstName = (controller.user?.fullname ?? '').split(' ').first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OVERVIEW',
                style: AppText.eyebrow.copyWith(color: AppColors.grey),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                firstName.isEmpty ? _greeting() : '${_greeting()}, $firstName',
                style: AppText.pageTitle.copyWith(color: AppColors.black),
              ),
              const SizedBox(height: 6),
              Text(
                "Here's what's happening with your store today.",
                style: AppText.body.copyWith(color: AppColors.grey),
              ),
            ],
          ),
        ),
        // Anchors the numbers below to a period, so "this month" isn't
        // left for the reader to guess at.
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppSurfaces.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppSurfaces.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.grey),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  DateFormat('MMMM yyyy').format(DateTime.now()),
                  style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
