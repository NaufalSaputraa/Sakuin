import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/color_schemes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../budget/providers/budget_providers.dart';
import '../../../chat/providers/gemma_chat_provider.dart';
import '../../../home/providers/spending_forecast_provider.dart';
import '../../../transactions/providers/transaction_providers.dart';
import '../../domain/financial_health_model.dart';
import '../../providers/financial_health_provider.dart';

class FinancialHealthCard extends ConsumerStatefulWidget {
  const FinancialHealthCard({super.key});

  @override
  ConsumerState<FinancialHealthCard> createState() => _FinancialHealthCardState();
}

class _FinancialHealthCardState extends ConsumerState<FinancialHealthCard> {
  bool _isGeneratingAdvice = false;
  String? _aiAdvice;

  Future<void> _generateAdvice(FinancialHealthModel health) async {
    setState(() {
      _isGeneratingAdvice = true;
    });

    try {
      final gemmaNotifier = ref.read(gemmaChatNotifierProvider.notifier);
      final budget = ref.read(primaryBudgetProvider).asData?.value;
      final spent = ref.read(currentMonthExpenseProvider).asData?.value ?? 0.0;
      final limit = budget?.amount ?? 3000000.0;

      final prompt = 'Berikan analisis finansial singkat dan 1 saran taktis praktis (maksimal 2 kalimat) '
          'berdasarkan profil berikut: Skor Kesehatan: ${health.overallScore}/100 (${health.grade.name}). '
          'Pengeluaran bulan ini: Rp ${RupiahFormatter.formatWithoutSymbol(spent)} dari batas Rp ${RupiahFormatter.formatWithoutSymbol(limit)}. '
          'Laju bakar harian: Rp ${RupiahFormatter.formatWithoutSymbol(health.dailyBurnRate)}/hari.';

      final response = await gemmaNotifier.generate(userPrompt: prompt, financialContext: 'Konteks Kesehatan Finansial');
      if (mounted) {
        setState(() {
          final trimmed = response.trim();
          _aiAdvice = trimmed.isNotEmpty
              ? trimmed
              : 'health_score.fallback_advice_good'.tr();
          _isGeneratingAdvice = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _aiAdvice = health.overallScore >= 75
              ? 'health_score.fallback_advice_good'.tr()
              : 'health_score.fallback_advice_warn'.tr();
          _isGeneratingAdvice = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final health = ref.watch(financialHealthProvider);
    final forecast = ref.watch(spendingForecastProvider).asData?.value;
    final gradeColor = health.getGradeColor(isDark);
    final incomeColor = isDark ? SakuinColors.darkIncome : SakuinColors.lightIncome;
    final expenseColor = isDark ? SakuinColors.darkExpense : SakuinColors.lightExpense;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Grade Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: gradeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.favorite_rounded, color: gradeColor, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'health_score.title'.tr(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: gradeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  health.gradeLabelKey.tr(),
                  style: TextStyle(
                    color: gradeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Center Gauge & Main Metric
          Row(
            children: [
              // Circular progress indicator
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: CircularProgressIndicator(
                      value: health.overallScore / 100,
                      strokeWidth: 8,
                      backgroundColor: isDark
                          ? theme.colorScheme.outline.withValues(alpha: 0.2)
                          : theme.colorScheme.primary.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(gradeColor),
                    ),
                  ),
                  Text(
                    '${health.overallScore}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: gradeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      health.descriptionKey.tr(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'health_score.daily_burn'.tr(namedArgs: {
                        'amount': RupiahFormatter.format(health.dailyBurnRate),
                      }),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    if (forecast != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${'health_score.runway_label'.tr()}: ${'health_score.runway_days'.tr(namedArgs: {
                              'days': forecast.runwayDays >= 999 ? '99+' : '${forecast.runwayDays}',
                            })}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Burn Rate & Depletion Forecast Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: (health.isSafeUntilMonthEnd ? incomeColor : expenseColor)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  health.isSafeUntilMonthEnd
                      ? Icons.check_circle_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: health.isSafeUntilMonthEnd ? incomeColor : expenseColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        health.isSafeUntilMonthEnd
                            ? 'health_score.safe_until_end'.tr(namedArgs: {
                                'amount': RupiahFormatter.format(health.projectedRemainingBudget),
                              })
                            : 'health_score.depletion_warning'.tr(namedArgs: {
                                'rate': RupiahFormatter.format(health.dailyBurnRate),
                                'date': health.estimatedDepletionDate != null
                                    ? '${health.estimatedDepletionDate!.day}/${health.estimatedDepletionDate!.month}'
                                    : '-',
                              }),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: health.isSafeUntilMonthEnd ? incomeColor : expenseColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (forecast != null && !forecast.survivesUntilMonthEnd) ...[
                        const SizedBox(height: 2),
                        Text(
                          'health_score.daily_pace'.tr(namedArgs: {
                            'amount': RupiahFormatter.format(forecast.suggestedDailyPace),
                          }),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3-Pillar Progress Breakdown
          _PillarRow(
            label: 'health_score.budget_discipline'.tr(),
            score: health.budgetScore,
            maxScore: 40,
            color: gradeColor,
            theme: theme,
          ),
          const SizedBox(height: 8),
          _PillarRow(
            label: 'health_score.savings_momentum'.tr(),
            score: health.savingsScore,
            maxScore: 30,
            color: const Color(0xFF3498DB),
            theme: theme,
          ),
          const SizedBox(height: 8),
          _PillarRow(
            label: 'health_score.burn_stability'.tr(),
            score: health.velocityScore,
            maxScore: 30,
            color: const Color(0xFFE67E22),
            theme: theme,
          ),
          const SizedBox(height: 16),

          // AI Advice Expansion Box
          if (_aiAdvice != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'health_score.ai_insight_title'.tr(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _aiAdvice!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.4,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 250.ms),
            const SizedBox(height: 12),
          ],

          // Trigger AI advice button
          Center(
            child: TextButton.icon(
              onPressed: _isGeneratingAdvice ? null : () => _generateAdvice(health),
              icon: _isGeneratingAdvice
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 16),
              label: Text(
                _isGeneratingAdvice
                    ? 'health_score.ai_thinking'.tr()
                    : 'health_score.ai_insight_btn'.tr(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillarRow extends StatelessWidget {
  final String label;
  final double score;
  final double maxScore;
  final Color color;
  final ThemeData theme;

  const _PillarRow({
    required this.label,
    required this.score,
    required this.maxScore,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (score / maxScore).clamp(0.0, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 46,
          child: Text(
            '${score.toInt()}/${maxScore.toInt()}',
            textAlign: TextAlign.end,
            maxLines: 1,
            softWrap: false,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}
