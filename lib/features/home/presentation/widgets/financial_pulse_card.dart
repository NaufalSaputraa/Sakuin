import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/privacy_provider.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../analytics/providers/financial_health_provider.dart';
import '../../domain/spending_forecast.dart';
import '../../providers/spending_forecast_provider.dart';

/// Unified Home card merging Financial Pulse (Health Score) and AI Spending Forecast.
class FinancialPulseCard extends ConsumerWidget {
  const FinancialPulseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final isDark = theme.brightness == Brightness.dark;
    final locale = context.locale.languageCode;
    final isHidden = ref.watch(hideBalanceProvider);
    final health = ref.watch(financialHealthProvider);
    final forecastAsync = ref.watch(spendingForecastProvider);
    final adviceAsync = ref.watch(aiSpendingAdviceProvider(locale));
    final gradeColor = health.getGradeColor(isDark);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderHairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.go('/analytics'),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: gradeColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_rounded, color: gradeColor, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'health_score.pulse_badge'.tr(namedArgs: {
                          'score': '${health.overallScore}',
                          'grade': health.gradeLabelKey.tr(),
                        }),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'health_score.daily_burn'.tr(namedArgs: {
                          'amount': formatPrivateRupiah(
                            health.dailyBurnRate,
                            isHidden: isHidden,
                          ),
                        }),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          forecastAsync.when(
            data: (forecast) => _PulseForecastBody(
              forecast: forecast,
              adviceAsync: adviceAsync,
              isHidden: isHidden,
            ),
            loading: () => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerSkeleton(width: 160, height: 14, borderRadius: 6),
                SizedBox(height: 8),
                ShimmerSkeleton(width: double.infinity, height: 42, borderRadius: 12),
              ],
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _PulseForecastBody extends StatelessWidget {
  final SpendingForecast forecast;
  final AsyncValue<String?> adviceAsync;
  final bool isHidden;

  const _PulseForecastBody({
    required this.forecast,
    required this.adviceAsync,
    required this.isHidden,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final willBust = forecast.willBustBudget;
    final statusColor = willBust ? colors.expense : colors.income;
    final badgeBg = forecast.survivesUntilMonthEnd
        ? (willBust ? colors.expenseBg : colors.incomeBg)
        : colors.warningBg;
    final badgeFg = forecast.survivesUntilMonthEnd ? statusColor : colors.warning;

    final gemmaText = adviceAsync.when(
      data: (text) => text,
      loading: () => null,
      error: (_, _) => null,
    );

    final String adviceText;
    if (gemmaText != null && gemmaText.isNotEmpty) {
      adviceText = gemmaText;
    } else if (forecast.topCategory == null) {
      adviceText = willBust ? 'trend.willBust'.tr() : 'trend.safe'.tr();
    } else {
      final saved = forecast.topCategoryAmount * 0.2;
      adviceText = 'trend.adviceTemplate'.tr(namedArgs: {
        'category': forecast.topCategory!,
        'amount': RupiahFormatter.format(forecast.topCategoryAmount),
        'saved': RupiahFormatter.format(saved),
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'trend.projectedBalance'.tr(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                SakuinMoneyText(
                  amount: forecast.projectedBalance,
                  fontSize: 16,
                  color: willBust ? colors.expense : colors.textPrimary,
                  isHidden: isHidden,
                  respectPrivacy: false,
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'trend.runwayDays'.tr(namedArgs: {
                  'days': forecast.runwayDays >= 999 ? '99+' : '${forecast.runwayDays}',
                }),
                style: SakuinTypography.microIndex(badgeFg),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.accentContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: colors.accentOnContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  adviceText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.accentOnContainer,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
