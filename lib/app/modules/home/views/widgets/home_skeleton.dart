import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

import '../../../../../themes/app_theme.dart';
import '../../../../widgets/components/metric_card.dart';
import '../home_view.dart';
import 'performance_chart_card.dart';

/// The home page's shape, shown while its first numbers load.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading your dashboard'.tr,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
        children: const [
          _HeroSkeleton(),
          SizedBox(height: AppSpacing.xl),
          MetricGrid(children: [
            MetricCardSkeleton(),
            MetricCardSkeleton(),
            MetricCardSkeleton(),
            MetricCardSkeleton(),
          ]),
          SizedBox(height: AppSpacing.xl),
          PerformanceChartCard(data: [], total: 0, isLoading: true),
        ],
      ),
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 26),
      decoration: BoxDecoration(
        gradient: AppInk.heroGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(170, 26),
          const SizedBox(height: 14),
          bar(260, 32),
          const SizedBox(height: 10),
          bar(220, 16),
        ],
      ),
    );
  }
}
