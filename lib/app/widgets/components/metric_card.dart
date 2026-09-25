import 'package:flutter/material.dart';

import '../../../themes/app_theme.dart';

/// What a single dashboard metric is made of. Every field beyond
/// [label]/[value] is optional, because not every metric in this product
/// has a comparison or a trend to show - and inventing one would be
/// worse than leaving it out.
class MetricCardData {
  final String label;
  final String value;

  /// Identifies the metric at a glance. Drawn in a tinted chip that
  /// takes the [emphasis] colour when the metric is the alert.
  final IconData? icon;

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
    this.icon,
    this.deltaPercent,
    this.deltaContext,
    this.higherIsBetter = true,
    this.trend,
    this.emphasis,
    this.footnote,
    this.onTap,
  });
}

/// A dashboard metric: what it is, the number, how it moved, and a small
/// shape showing how it got there.
///
///   [icon]                 [+12.5%]
///   Orders this month
///   128         ~~~sparkline~~~
///   vs last month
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
    final Color accent = d.emphasis ?? AppColors.brandDeep;
    final Color accentBg = d.emphasis?.withOpacity(0.10) ?? AppColors.brandSoft;

    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: d.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppSurfaces.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: _hover ? AppSurfaces.borderStrong : AppSurfaces.border,
            ),
            boxShadow: _hover ? AppSurfaces.cardShadowHover : AppSurfaces.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (d.icon != null)
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(d.icon, size: 18, color: accent),
                    ),
                  const Spacer(),
                  if (d.deltaPercent != null) _DeltaPill(data: d),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                d.label,
                style: AppText.metricLabel.copyWith(color: AppColors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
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
                        height: 34,
                        child: CustomPaint(
                          painter: _SparklinePainter(
                            points: d.trend!,
                            color: d.emphasis ?? AppColors.brand,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                d.deltaPercent != null ? (d.deltaContext ?? '') : (d.footnote ?? ''),
                style: AppText.caption.copyWith(color: AppColors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppSurfaces.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppSurfaces.border),
        boxShadow: AppSurfaces.cardShadow,
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          final double opacity = 0.45 + (_controller.value * 0.4);
          return Opacity(opacity: opacity, child: child);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: const [
            SkeletonBar(width: 36, height: 36, radius: 10),
            SizedBox(height: AppSpacing.lg),
            SkeletonBar(width: 96, height: 13),
            SizedBox(height: 6),
            SkeletonBar(width: 120, height: 33),
            SizedBox(height: AppSpacing.sm),
            SkeletonBar(width: 104, height: 12),
          ],
        ),
      ),
    );
  }
}

/// A plain placeholder block, for skeletons shaped like their content.
class SkeletonBar extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBar({Key? key, this.width, required this.height, this.radius = 6})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xffEDEFF3),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  final MetricCardData data;
  const _DeltaPill({required this.data});

  @override
  Widget build(BuildContext context) {
    final double delta = data.deltaPercent!;
    final bool flat = delta.abs() < 0.05;
    final bool rising = delta > 0;
    // Colour reflects whether the movement is good for this metric, not
    // merely whether the number went up.
    final Color color = flat
        ? AppColors.grey
        : (rising == data.higherIsBetter ? AppSemanticColors.success : AppSemanticColors.danger);
    final Color bg = flat
        ? AppSurfaces.subtle
        : (rising == data.higherIsBetter ? AppSemanticColors.successBg : AppSemanticColors.dangerBg);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            flat
                ? Icons.remove_rounded
                : (rising ? Icons.trending_up_rounded : Icons.trending_down_rounded),
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            flat ? 'No change' : '${delta.abs().toStringAsFixed(1)}%',
            style: AppText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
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

    // Smoothed with midpoint quadratic curves: a jagged polyline at this
    // size reads as noise rather than as a direction.
    final List<Offset> pts = [
      for (int i = 0; i < points.length; i++)
        Offset(
          stepX * i,
          // A flat series sits on the baseline rather than pinning to the
          // top of the box, which would read as "at maximum".
          size.height - ((points[i] - minY) / range) * (size.height - 2) - 1,
        ),
    ];
    final Path line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      final Offset mid = Offset((pts[i - 1].dx + pts[i].dx) / 2, (pts[i - 1].dy + pts[i].dy) / 2);
      line.quadraticBezierTo(pts[i - 1].dx, pts[i - 1].dy, mid.dx, mid.dy);
    }
    line.lineTo(pts.last.dx, pts.last.dy);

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
          colors: [color.withOpacity(0.22), color.withOpacity(0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawCircle(pts.last, 3, Paint()..color = color);
    canvas.drawCircle(pts.last, 6, Paint()..color = color.withOpacity(0.18));
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.points != points || old.color != color;
}
