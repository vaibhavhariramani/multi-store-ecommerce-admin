import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../../../../../themes/app_theme.dart';
import '../../../../widgets/components/metric_card.dart';
import '../../controllers/home_controller.dart';

/// The dashboard's order-volume chart. Used to sit next to a date-range
/// dropdown and a calendar picker that looked interactive but weren't
/// wired to anything (`onChanged`/`onSelectionChanged` just called
/// `print(value)`) — removed rather than kept as decoration; the subtitle
/// now just says plainly what the chart actually shows.
class PerformanceChartCard extends StatelessWidget {
  final List<ShopVisitorChartData> data;

  /// Orders across the whole series, shown beside the title so the card
  /// answers "how much?" before the reader has to scan twelve points.
  final int total;
  final bool isLoading;

  const PerformanceChartCard({
    Key? key,
    required this.data,
    required this.total,
    required this.isLoading,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
        boxShadow: AppSurfaces.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order volume', style: AppText.sectionTitle.copyWith(color: AppColors.black)),
                    const SizedBox(height: 2),
                    Text(
                      'Orders placed per month, last 12 months',
                      style: AppText.bodySmall.copyWith(color: AppColors.grey),
                    ),
                  ],
                ),
              ),
              if (!isLoading)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$total',
                      style: AppText.metricValue.copyWith(fontSize: 24, color: AppColors.black),
                    ),
                    Text('orders in total', style: AppText.caption.copyWith(color: AppColors.grey)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 280,
            child: isLoading ? const SkeletonBar(height: 280, radius: AppRadius.md) : _chart(),
          ),
        ],
      ),
    );
  }

  Widget _chart() {
    final TextStyle axisLabel = AppText.caption.copyWith(color: const Color(0xff98A2B3));
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      margin: EdgeInsets.zero,
      primaryXAxis: CategoryAxis(
        labelStyle: axisLabel,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(width: 0),
        majorGridLines: const MajorGridLines(width: 0),
        labelPlacement: LabelPlacement.onTicks,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: axisLabel,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(width: 0),
        majorGridLines: const MajorGridLines(
          width: 1,
          color: AppSurfaces.border,
          dashArray: <double>[4, 4],
        ),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        color: AppInk.base,
        textStyle: AppText.caption.copyWith(color: Colors.white),
        format: 'point.x · point.y orders',
        header: '',
      ),
      series: <CartesianSeries<ShopVisitorChartData, String>>[
        SplineAreaSeries<ShopVisitorChartData, String>(
          dataSource: data,
          xValueMapper: (ShopVisitorChartData d, _) => d.x,
          yValueMapper: (ShopVisitorChartData d, _) => d.y,
          name: 'Orders',
          animationDuration: 600,
          borderColor: AppColors.brand,
          borderWidth: 2.5,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.brand.withOpacity(0.28), AppColors.brand.withOpacity(0.0)],
          ),
          markerSettings: const MarkerSettings(
            isVisible: true,
            height: 7,
            width: 7,
            color: Colors.white,
            borderColor: AppColors.brand,
            borderWidth: 2,
          ),
        ),
      ],
    );
  }
}
