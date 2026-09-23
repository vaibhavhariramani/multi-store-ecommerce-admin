import 'package:flutter/material.dart';

import '../../../themes/app_theme.dart';

class CommonCard extends StatelessWidget {
  final double elevation;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final ShapeBorder? shape;
  final Clip? clipBehavior;
  final VoidCallback? onTap;
  final double? height;
  final double? width;
  final Gradient? gradient;

  /// Defaults changed from `elevation: 6, radius: 15` to a flat surface
  /// with a hairline border. Material 3 tints a surface more heavily as
  /// its elevation rises, so every card in the panel was rendering as a
  /// grey-lavender box with a drop shadow - which is what made screens
  /// read as a pile of floating tiles rather than one page. Depth now
  /// comes from the card sitting on the canvas (see AppSurfaces); pass
  /// an explicit elevation for the rare surface that genuinely floats.
  const CommonCard({
    Key? key,
    this.elevation = 0,
    this.radius = AppRadius.lg,
    required this.child,
    this.padding,
    this.color,
    this.margin,
    this.shape,
    this.clipBehavior,
    this.onTap,
    this.height,
    this.width,
    this.gradient,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Widget _buildChild() {
      return AnimatedContainer(
        height: height,
        width: width,
        duration: kThemeAnimationDuration,
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
        ),
        child: padding == null || padding == EdgeInsets.zero
            ? child
            : Padding(
                padding: padding ?? EdgeInsets.zero,
                child: child,
              ),
      );
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: gradient != null ? Colors.transparent : color,
      margin: margin ?? EdgeInsets.zero,
      elevation: elevation,
      // Without this, Material 3 re-tints the surface by elevation even
      // when a colour was given explicitly.
      surfaceTintColor: Colors.transparent,
      shape: shape ??
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            // A flat card needs an edge to read as a surface; an
            // elevated one already has its shadow doing that job.
            side: elevation == 0
                ? BorderSide(color: isDark ? AppSurfaces.borderDark : AppSurfaces.border)
                : BorderSide.none,
          ),
      clipBehavior: clipBehavior ?? Clip.hardEdge,
      child: onTap == null
          ? _buildChild()
          : InkWell(
              onTap: onTap,
              child: _buildChild(),
            ),
    );
  }
}
