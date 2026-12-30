import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:iconly/iconly.dart';

import '../../../../models/UserType.dart';
import '../../../../themes/app_theme.dart';
import '../../../routes/app_pages.dart';
import '../../../widgets/components/metric_card.dart';
import '../../../widgets/utils/padding_wrapper.dart';
import '../../deletion_status/controllers/deletion_status_controller.dart';
import '../../deletion_status/views/deletion_status_view.dart';
import '../controllers/home_controller.dart';
import 'dashboard_alerts_panel.dart';
import 'widgets/home_skeleton.dart';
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
      if (!controller.hasFirstData.value) return const HomeSkeleton();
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
          icon: IconlyLight.bag,
          deltaPercent: c.ordersDeltaPercent,
          deltaContext: 'vs last month',
          footnote: 'No earlier month to compare',
          trend: c.orderTrend,
        ),
        MetricCardData(
          label: 'Awaiting action',
          value: '${c.newlyPlacedOrders.length}',
          icon: IconlyLight.time_circle,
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
              icon: IconlyLight.user_1,
              footnote: '${c.activeUserCount.value} active · ${c.inActiveUserCount.value} inactive',
            ),
            MetricCardData(
              label: 'Orders this month',
              value: '${c.ordersThisMonth}',
              icon: IconlyLight.bag,
              deltaPercent: c.ordersDeltaPercent,
              deltaContext: 'vs last month',
              footnote: 'No earlier month to compare',
              trend: c.orderTrend,
            ),
            MetricCardData(
              label: 'Orders, last 12 months',
              value: '${c.ordersLast12Months}',
              icon: IconlyLight.chart,
              footnote: 'Across every shop in scope',
            ),
          ],
          actions: userType == UserType.ADMIN
              ? const [
                  _QuickAction('Merchants', IconlyLight.profile, Routes.MERCHANTS, primary: true),
                  _QuickAction('Promotions', IconlyLight.discovery, Routes.PROMOTIONS),
                ]
              : const [
                  _QuickAction('Merchants', IconlyLight.profile, Routes.MERCHANTS, primary: true),
                ],
          showAlertsPanel: false,
        );
      case UserType.MERCHANT:
        return _RoleDashboardConfig(
          metrics: (HomeController c) => [
            MetricCardData(
              label: 'Active customers',
              value: '${c.activeUserCount.value}',
              icon: IconlyLight.user_1,
              footnote: '${c.inActiveUserCount.value} inactive',
            ),
            ..._orderMetrics(c),
            MetricCardData(
              label: 'Pending invites',
              value: '${c.requestedUser.value}',
              icon: IconlyLight.send,
              footnote: 'Requested access',
            ),
          ],
          actions: const [
            _QuickAction('Shop listing', Icons.storefront_outlined, Routes.SHOP_LISTING, primary: true),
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
              icon: IconlyLight.danger,
              higherIsBetter: false,
              emphasis: c.lowStockProducts.isEmpty ? null : AppSemanticColors.danger,
              footnote: c.lowStockProducts.isEmpty
                  ? 'Stock levels are healthy'
                  : 'Products at or below 5 units',
            ),
            MetricCardData(
              label: 'Customers',
              value: '${c.totalCustomerCount}',
              icon: IconlyLight.user_1,
              footnote: '${c.activeUserCount.value} active',
            ),
          ],
          actions: const [
            _QuickAction('Add product', Icons.add_rounded, Routes.PRODUCTS, primary: true),
            _QuickAction('Orders', IconlyLight.bag, Routes.ORDERS),
            _QuickAction('Storefront', Icons.storefront_outlined, Routes.STOREFRONT),
          ],
          showAlertsPanel: true,
        );
      case UserType.CUSTOMER:
      case UserType.RIDER:
        return null;
    }
  }
}

/// What differs between roles on this one dashboard — the metrics shown,
/// the shortcuts in the hero, and whether the shop-scoped alerts panel
/// (new orders / low stock / expiring soon) applies. Everything else is
/// shared.
class _RoleDashboardConfig {
  final List<MetricCardData> Function(HomeController) metrics;
  final List<_QuickAction> actions;
  final bool showAlertsPanel;

  const _RoleDashboardConfig({
    required this.metrics,
    required this.actions,
    required this.showAlertsPanel,
  });
}

/// A shortcut in the dashboard hero. Only ever points at a page the role
/// already has in its sidebar, so it's a faster path, never a new one.
class _QuickAction {
  final String label;
  final IconData icon;
  final String route;
  final bool primary;

  const _QuickAction(this.label, this.icon, this.route, {this.primary = false});

  /// Same navigation the sidebar performs (flutter_dashboard's drawer),
  /// so the selected nav item follows.
  void go() => FlutterDashboardController.to.delegate?.toNamed('${DashboardRoutes.DASHBOARD}$route');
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
              topPadding: AppSpacing.sm,
              bottomPadding: 0,
              child: SliverToBoxAdapter(
                child: _DashboardHero(controller: controller, actions: config.actions),
              ),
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
              topPadding: AppSpacing.xl,
              child: SliverToBoxAdapter(
                child: Obx(() {
                  final List<MetricCardData> metrics = config.metrics(controller);
                  // Still fetching: show one skeleton per metric, shaped
                  // like the card that replaces it, so the row doesn't
                  // jump when the numbers land.
                  final bool loading =
                      controller.isLoadingChart.value || controller.isLoadingAlerts.value;
                  return MetricGrid(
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
              topPadding: AppSpacing.xl,
              child: SliverToBoxAdapter(
                child: Obx(
                  () => PerformanceChartCard(
                    data: controller.data.toList(),
                    total: controller.ordersLast12Months,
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
                horizontalPadding: AppSpacing.xl,
                topPadding: AppSpacing.xxl,
                child: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Needs attention', style: AppText.sectionTitle.copyWith(color: AppColors.black)),
                      const SizedBox(height: 2),
                      Text(
                        'New orders to action, and stock to top up before it runs out.',
                        style: AppText.bodySmall.copyWith(color: AppColors.grey),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const DashboardAlertsPanel(),
                    ],
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }
}

/// Metrics laid out for the viewport rather than shrunk to fit it:
/// four across on a wide desktop, two on a laptop/tablet, one on a
/// phone. Cards keep a comfortable width instead of being squeezed into
/// a fixed column count the way the old fit(3,3,1) grid did.
class MetricGrid extends StatelessWidget {
  final List<Widget> children;

  const MetricGrid({required this.children});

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

/// Shown to a Shop Admin whose shop a region admin has restricted (see
/// UpdateService.restrictShop / HomeController.isShopRestricted) - the
/// owner is also emailed and gets a Notifications doc at the same time
/// the restriction is applied, but this banner is what actually guarantees
/// they see it, since there's no dedicated in-app notification inbox yet.
class _ShopRestrictedBanner extends StatelessWidget {
  final String reason;
  const _ShopRestrictedBanner({required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppSemanticColors.dangerBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppSemanticColors.danger.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppSemanticColors.danger),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your shop has been suspended',
                  style: AppText.cardTitle.copyWith(color: AppSemanticColors.danger),
                ),
                const SizedBox(height: 4),
                Text(
                  reason.isNotEmpty
                      ? 'Reason: $reason'
                      : 'Contact Local Bazaar support for more details.',
                  style: AppText.bodySmall.copyWith(color: AppSemanticColors.danger),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The top of the dashboard: greeting, the period the numbers cover, and
/// shortcuts to the pages this role uses most. Sits on the same ink as
/// the sidebar so the page opens with one confident block rather than a
/// line of grey text floating on the canvas.
class _DashboardHero extends StatelessWidget {
  final HomeController controller;
  final List<_QuickAction> actions;
  const _DashboardHero({required this.controller, required this.actions});

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: const BoxDecoration(gradient: AppInk.heroGradient),
        child: Stack(
          children: [
            // Soft brand glows - depth and a hint of colour without an
            // illustration competing with the text.
            Positioned(
              right: -80,
              top: -120,
              child: _Glow(size: 320, color: AppColors.brand.withOpacity(0.35)),
            ),
            Positioned(
              right: 180,
              bottom: -160,
              child: _Glow(size: 260, color: const Color(0xff2DD4BF).withOpacity(0.16)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 26, 28, 26),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool stacked = constraints.maxWidth < 760;
                  final Widget text = _heroText();
                  final Widget buttons = Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [for (final _QuickAction a in actions) _HeroButton(action: a)],
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        text,
                        if (actions.isNotEmpty) ...[const SizedBox(height: 20), buttons],
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: text),
                      const SizedBox(width: AppSpacing.xl),
                      buttons,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroText() {
    final String firstName = (controller.user?.fullname ?? '').split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Anchors the numbers below to a period, so "this month" isn't
        // left for the reader to guess at.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                style: AppText.caption.copyWith(
                  color: AppInk.text,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          firstName.isEmpty ? _greeting() : '${_greeting()}, $firstName',
          style: AppText.pageTitle.copyWith(color: AppInk.textStrong, fontSize: 28),
        ),
        const SizedBox(height: 6),
        Text(
          "Here's how your business is doing today.",
          style: AppText.body.copyWith(color: AppInk.text),
        ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  const _Glow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withOpacity(0)]),
        ),
      ),
    );
  }
}

class _HeroButton extends StatefulWidget {
  final _QuickAction action;
  const _HeroButton({required this.action});

  @override
  State<_HeroButton> createState() => _HeroButtonState();
}

class _HeroButtonState extends State<_HeroButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final _QuickAction a = widget.action;
    final Color bg = a.primary
        ? (_hover ? const Color(0xff5FD3A5) : AppColors.brand)
        : Colors.white.withOpacity(_hover ? 0.14 : 0.08);
    final Color fg = a.primary ? AppInk.base : AppInk.textStrong;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: a.go,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: a.primary ? null : Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(a.icon, size: 17, color: fg),
              const SizedBox(width: 8),
              Text(
                a.label,
                style: AppText.font(fontSize: 13.5, fontWeight: FontWeight.w600, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
