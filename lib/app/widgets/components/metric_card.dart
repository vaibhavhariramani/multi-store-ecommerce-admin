import 'package:flutter/material.dart';

import '../../../themes/app_theme.dart';

/// What a single dashboard metric is made of. Every field beyond
/// [label]/[value] is optional, because not every metric in this product
/// has a comparison or a trend to show - and inventing one would be
/// worse than leaving it out.
class MetricCardData {
  final String label;
  final String value;

  /// Period-over-period change, already computed. Positive is not
  /// automatically "good" (see [higherIsBetter]).
  final double? deltaPercent;
  final String? deltaContext;

  /// Whether a rise in this metric is a good thing. Orders going up is
  /// good; low-stock items going up is not, and colouring both green
  /// would make the colour meaningless.
  final bool higherIsBetter;

  /// Twelve-ish points of history for the sparkline, oldest first.
  final List<double>? trend;

  /// Set when the metric itself is the alert (items needing action),
  /// so the number carries the status colour rather than the card.
  final Color? emphasis;

  final String? footnote;
  final VoidCallback? onTap;

  const MetricCardData({
    required this.label,
    required this.value,
    this.deltaPercent,
    this.deltaContext,
    this.higherIsBetter = true,
    this.trend,
    this.emphasis,
    this.footnote,
    this.onTap,
  });
}

/// A dashboard metric: label, the number, how it moved, and a small
/// shape showing how it got there. Replaces the previous pastel-tinted
/// cards, where each metric got its own background colour purely for
/// decoration - so colour said nothing, and the numbers themselves had
/// no more weight than their labels.
class MetricCard extends StatefulWidget {
  final MetricCardData data;
  const MetricCard({required this.data, Key? key}) : super(key: key);

  @override
  State<MetricCard> createState() => _MetricCardState();
}

class _MetricCardState extends State<MetricCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final MetricCardData d = widget.data;
    final bool interactive = d.onTap != null;
    final Color valueColor = d.emphasis ?? AppColors.black;

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: d.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppSurfaces.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: _hover && interactive ? AppSurfaces.borderStrong : AppSurfaces.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                d.label,
                style: AppText.metricLabel.copyWith(color: AppColors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      d.value,
                      style: AppText.metricValue.copyWith(color: valueColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (d.trend != null && d.trend!.length > 1) ...[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: SizedBox(
                        height: 32,
                        child: CustomPaint(
                          painter: _SparklinePainter(
                            points: d.trend!,
                            color: (d.emphasis ?? Theme.of(context).primaryColor).withOpacity(0.85),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (d.deltaPercent != null || d.footnote != null) ...[
                const SizedBox(height: AppSpacing.md),
                _Footer(data: d),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The metric card's own shape, drawn empty. Matching the real card's
/// padding and line heights means the row doesn't reflow when data
/// arrives - a spinner in the same spot would collapse the layout and
/// then push everything down again a moment later.
class MetricCardSkeleton extends StatefulWidget {
  const MetricCardSkeleton({Key? key}) : super(key: key);

  @override
  State<MetricCardSkeleton> createState() => _MetricCardSkeletonState();
}

class _MetricCardSkeletonState extends State<MetricCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          final double opacity = 0.35 + (_controller.value * 0.35);
          return Opacity(opacity: opacity, child: child);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: const [
            _SkeletonBar(width: 88, height: 11),
            SizedBox(height: AppSpacing.md),
            _SkeletonBar(width: 120, height: 30),
            SizedBox(height: AppSpacing.md),
            _SkeletonBar(width: 104, height: 11),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  final double width;
  final double height;
  const _SkeletonBar({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppSurfaces.border,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final MetricCardData data;
  const _Footer({required this.data});

  @override
  Widget build(BuildContext context) {
    final double? delta = data.deltaPercent;
    if (delta == null) {
      return Text(
        data.footnote ?? '',
        style: AppText.caption.copyWith(color: AppColors.grey),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final bool flat = delta.abs() < 0.05;
    final bool rising = delta > 0;
    // Colour reflects whether the movement is good for this metric, not
    // merely whether the number went up.
    final Color color = flat
        ? AppColors.grey
        : (rising == data.higherIsBetter ? AppSemanticColors.success : AppSemanticColors.danger);

    return Row(
      children: [
        Icon(
          flat
              ? Icons.remove_rounded
              : (rising ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          flat ? 'No change' : '${delta.abs().toStringAsFixed(1)}%',
          style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
        if (data.deltaContext != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              data.deltaContext!,
              style: AppText.caption.copyWith(color: AppColors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}

/// A minimal trend shape - no axes, grid, labels or legend. It exists to
/// show the direction of travel next to the number, not to be read off.
class _SparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;

  _SparklinePainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0) return;

    final double maxY = points.reduce((a, b) => a > b ? a : b);
    final double minY = points.reduce((a, b) => a < b ? a : b);
    final double range = (maxY - minY).abs() < 0.0001 ? 1 : maxY - minY;
    final double stepX = size.width / (points.length - 1);

    final Path line = Path();
    for (int i = 0; i < points.length; i++) {
      final double x = stepX * i;
      // A flat series sits on the baseline rather than pinning to the
      // top of the box, which would read as "at maximum".
      final double normalized = (points[i] - minY) / range;
      final double y = size.height - (normalized * size.height);
      i == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
    }

    final Path fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.18), color.withOpacity(0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.points != points || old.color != color;
}
