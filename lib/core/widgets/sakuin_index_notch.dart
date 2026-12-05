import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../theme/sakuin_theme_colors.dart';
import '../theme/typography.dart';

/// Signature Sakuin dual-wallet ratio motif (`FISIK 18% · DIGITAL 82%`) paired
/// with a proportional two-segment indicator bar.
class SakuinIndexNotch extends StatelessWidget {
  final double physicalBalance;
  final double digitalBalance;
  final String? physicalLabel;
  final String? digitalLabel;
  final bool onHeroDark;
  final bool showLabels;
  final double barHeight;

  const SakuinIndexNotch({
    super.key,
    required this.physicalBalance,
    required this.digitalBalance,
    this.physicalLabel,
    this.digitalLabel,
    this.onHeroDark = false,
    this.showLabels = true,
    this.barHeight = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    final safePhysical = physicalBalance > 0 ? physicalBalance : 0.0;
    final safeDigital = digitalBalance > 0 ? digitalBalance : 0.0;
    final total = safePhysical + safeDigital;

    final physicalPct = total > 0 ? ((safePhysical / total) * 100).round() : 0;
    final digitalPct = total > 0 ? (100 - physicalPct) : 0;

    final pLabel = physicalLabel ?? 'common.physical_short'.tr();
    final dLabel = digitalLabel ?? 'common.digital_short'.tr();

    final labelColor = onHeroDark
        ? colors.heroOnSurface.withValues(alpha: 0.78)
        : colors.textMuted;
    final trackColor = onHeroDark
        ? colors.heroOnSurface.withValues(alpha: 0.14)
        : colors.bgSubtle;
    final physicalBarColor = onHeroDark
        ? colors.heroOnSurface.withValues(alpha: 0.36)
        : colors.textSecondary;
    final digitalBarColor =
        onHeroDark ? colors.heroOnSurface.withValues(alpha: 0.94) : colors.accentPrimary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLabels) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$pLabel $physicalPct%',
                style: SakuinTypography.microIndex(labelColor),
              ),
              Text(
                '$dLabel $digitalPct%',
                style: SakuinTypography.microIndex(labelColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        _buildBar(
          context: context,
          total: total,
          physicalFraction: total > 0 ? (safePhysical / total).clamp(0.0, 1.0) : 0.0,
          trackColor: trackColor,
          physicalBarColor: physicalBarColor,
          digitalBarColor: digitalBarColor,
        ),
      ],
    );
  }

  Widget _buildBar({
    required BuildContext context,
    required double total,
    required double physicalFraction,
    required Color trackColor,
    required Color physicalBarColor,
    required Color digitalBarColor,
  }) {
    final radius = BorderRadius.circular(barHeight / 2);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (total <= 0) {
      return Container(
        height: barHeight,
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: radius,
        ),
      );
    }

    return SizedBox(
      height: barHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: physicalFraction),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            builder: (context, animatedPhysical, _) {
              final animatedDigital = (1.0 - animatedPhysical).clamp(0.0, 1.0);
              if (animatedPhysical <= 0.005) {
                return Container(
                  width: maxWidth,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: digitalBarColor,
                    borderRadius: radius,
                  ),
                );
              }
              if (animatedDigital <= 0.005) {
                return Container(
                  width: maxWidth,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: physicalBarColor,
                    borderRadius: radius,
                  ),
                );
              }

              const gap = 4.0;
              final usableWidth = (maxWidth - gap).clamp(0.0, maxWidth);
              final physicalWidth = usableWidth * animatedPhysical;
              final digitalWidth = usableWidth * animatedDigital;

              return Row(
                children: [
                  Container(
                    width: physicalWidth,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: physicalBarColor,
                      borderRadius: radius,
                    ),
                  ),
                  const SizedBox(width: gap),
                  Container(
                    width: digitalWidth,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: digitalBarColor,
                      borderRadius: radius,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
