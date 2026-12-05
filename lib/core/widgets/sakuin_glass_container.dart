import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/sakuin_theme_colors.dart';

/// Selective Liquid Glass container (`R-10`) for floating foreground controls
/// such as the Smart Capture Capsule, 4-Tab Nav Dock, and Glass PIN Keypad.
///
/// Automatically falls back to a solid matte surface when
/// [MediaQuery.disableAnimationsOf] is enabled.
class SakuinGlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final bool showShadow;
  final Color? fillColor;
  final Color? borderColor;

  const SakuinGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 28.0,
    this.blurSigma = 14.0,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.showShadow = true,
    this.fillColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(borderRadius);

    final shadows = showShadow
        ? [
            BoxShadow(
              color: colors.glassShadow,
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ]
        : null;

    if (disableAnimations) {
      return Container(
        width: width,
        height: height,
        margin: margin,
        padding: padding,
        constraints: constraints,
        decoration: BoxDecoration(
          color: fillColor ?? colors.bgSurface.withValues(alpha: 0.94),
          borderRadius: radius,
          border: Border.all(
            color: borderColor ?? colors.borderStrong,
            width: 1,
          ),
          boxShadow: shadows,
        ),
        child: child,
      );
    }

    return Container(
      width: width,
      height: height,
      margin: margin,
      constraints: constraints,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fillColor ?? colors.glassFill,
              borderRadius: radius,
              border: Border.all(
                color: borderColor ?? colors.glassStroke,
                width: 1,
              ),
            ),
            child: padding != null
                ? Padding(padding: padding!, child: child)
                : child,
          ),
        ),
      ),
    );
  }
}
