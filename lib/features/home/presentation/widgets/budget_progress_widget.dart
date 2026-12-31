import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:number_flow_flutter/number_flow_flutter.dart';
import '../../../../core/providers/privacy_provider.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../budget/providers/budget_providers.dart';
import '../../../transactions/providers/transaction_providers.dart';

class BudgetProgressWidget extends ConsumerWidget {
  const BudgetProgressWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final budgetAsync = ref.watch(primaryBudgetProvider);
    final expenseAsync = ref.watch(currentMonthExpenseProvider);
    final isHidden = ref.watch(hideBalanceProvider);

    if (budgetAsync is AsyncLoading || expenseAsync is AsyncLoading) {
      return const ShimmerLoadingSection(section: ShimmerSection.budgetProgress);
    }

    final budget = budgetAsync.asData?.value;
    final spent = expenseAsync.asData?.value ?? 0.0;
    final limit = budget?.amount ?? 3000000.0;
    final progress = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = spent > limit;

    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysRemaining = daysInMonth - now.day;
    final dayFraction = (now.day / daysInMonth).clamp(0.0, 1.0);

    final remaining = (limit - spent).clamp(0.0, double.infinity);
    final percentageInt = (progress * 100).toInt();

    final statusColor = isOverBudget
        ? colors.expense
        : (progress > 0.8 ? colors.warning : colors.income);
    final statusBg = isOverBudget
        ? colors.expenseBg
        : (progress > 0.8 ? colors.warningBg : colors.incomeBg);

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  budget?.name ?? 'home.budget'.tr(),
                  style: theme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isOverBudget ? 'home.over_budget'.tr() : 'home.on_track'.tr(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$percentageInt%',
                      style: SakuinTypography.microIndex(colors.accentOnContainer),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (isHidden)
                  Text(
                    '••••••••',
                    style: SakuinTypography.numericStyle(
                      fontSize: 16,
                      color: colors.textPrimary,
                    ),
                  )
                else ...[
                  if (disableAnimations)
                    SakuinMoneyText(
                      amount: spent,
                      fontSize: 16,
                      respectPrivacy: false,
                    )
                  else
                    NumberFlow(
                      value: spent,
                      format: const NumberFlowFormat.currency(
                        currencyCode: 'IDR',
                        symbol: 'Rp ',
                      ),
                      locale: 'id_ID',
                      style: SakuinTypography.numericStyle(
                        fontSize: 16,
                        color: colors.textPrimary,
                      ),
                      spinTiming: const TimingConfig(
                        duration: Duration(milliseconds: 400),
                        curve: NumberFlowCurve(),
                      ),
                    ),
                  Text(
                    ' / ${RupiahFormatter.format(limit)}',
                    style: SakuinTypography.numericStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          _BudgetPaceBar(
            progress: progress,
            dayFraction: dayFraction,
            fillColor: statusColor,
            trackColor: colors.bgSubtle,
            markerColor: colors.textPrimary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isOverBudget
                        ? 'home.budget_exceeded'.tr()
                        : 'home.budget_remaining'.tr(namedArgs: {
                            'amount': formatPrivateRupiah(remaining, isHidden: isHidden),
                          }),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isOverBudget ? colors.expense : colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    () {
                      final raw = 'home.days_remaining'.tr();
                      final unit = daysRemaining == 1
                          ? raw.replaceFirst(RegExp(r'\bdays\b'), 'day')
                          : raw;
                      return '$daysRemaining $unit';
                    }(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                    maxLines: 1,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetPaceBar extends StatelessWidget {
  final double progress;
  final double dayFraction;
  final Color fillColor;
  final Color trackColor;
  final Color markerColor;

  const _BudgetPaceBar({
    required this.progress,
    required this.dayFraction,
    required this.fillColor,
    required this.trackColor,
    required this.markerColor,
  });

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final markerLeft = (maxWidth * dayFraction - 1.25).clamp(
            0.0,
            (maxWidth - 2.5).clamp(0.0, maxWidth),
          );

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                width: maxWidth,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                builder: (context, animatedProgress, _) {
                  return AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    height: 8,
                    width: (maxWidth * animatedProgress).clamp(0.0, maxWidth),
                    decoration: BoxDecoration(
                      color: fillColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                },
              ),
              Positioned(
                left: markerLeft,
                child: Container(
                  key: const Key('budget_today_pace_marker'),
                  width: 2.5,
                  height: 14,
                  decoration: BoxDecoration(
                    color: markerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
