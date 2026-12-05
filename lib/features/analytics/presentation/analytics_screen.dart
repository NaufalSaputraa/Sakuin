import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/navigation_providers.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../categories/providers/category_providers.dart';
import 'widgets/activity_heatmap_card.dart';
import 'widgets/financial_health_card.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/presentation/transaction_search_screen.dart';
import '../../transactions/providers/transaction_providers.dart';

enum TimeFilter {
  thisMonth,
  lastMonth,
  thisYear,
  allTime;

  String get labelKey {
    switch (this) {
      case TimeFilter.thisMonth:
        return 'analytics.this_month';
      case TimeFilter.lastMonth:
        return 'analytics.last_month';
      case TimeFilter.thisYear:
        return 'analytics.this_year';
      case TimeFilter.allTime:
        return 'analytics.all_time';
    }
  }
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

const _fallbackPalette = [
  Color(0xFF1A2B49), // Indigo Ink
  Color(0xFFC83E24), // Vermilion Seal
  Color(0xFF157A4B), // Income Green
  Color(0xFFA65E08), // Amber Ochre
  Color(0xFF3B6CB7), // Slate Cobalt
  Color(0xFF8C3B66), // Plum Ink
  Color(0xFF2A7B76), // Deep Teal
  Color(0xFF6A5B8E), // Muted Indigo
];

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  final ScrollController _scrollController = ScrollController();
  TimeFilter _selectedFilter = TimeFilter.thisMonth;
  int _touchedPieIndex = -1;
  int _touchedBarIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showCategorySliceDetailSheet(
    BuildContext context, {
    required String name,
    required Color color,
    required double amount,
    required double totalSpent,
    required int? categoryId,
    required List<TransactionModel> categoryTxs,
  }) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final pct = totalSpent > 0 ? ((amount / totalSpent) * 100).round() : 0;
    final avg = categoryTxs.isNotEmpty ? amount / categoryTxs.length : 0.0;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: colors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: theme.textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$pct%',
                          style: SakuinTypography.microIndex(
                            colors.accentOnContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SakuinMoneyText(
                    amount: amount,
                    fontSize: 24,
                    displayFont: true,
                    color: colors.expense,
                    respectPrivacy: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${'analytics.slice_detail_tx_count'.tr(namedArgs: {'count': '${categoryTxs.length}'})} · ${'analytics.slice_detail_avg'.tr(namedArgs: {'amount': RupiahFormatter.compact(avg)})}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: categoryTxs.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: colors.borderHairline),
                      itemBuilder: (_, idx) {
                        final tx = categoryTxs[idx];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            tx.title,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            tx.walletName ?? 'Wallet',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          trailing: SakuinMoneyText(
                            amount: tx.amount,
                            signPrefix: '-',
                            color: colors.expense,
                            fontSize: 13.5,
                            respectPrivacy: true,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push(
                        '/search-transactions',
                        extra: TransactionSearchArgs(
                          categoryId: categoryId,
                          dateRange: _activeDateRangeForFilter(),
                          type: TransactionType.expense,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.accentPrimary,
                      foregroundColor: colors.accentOnPrimary,
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text('analytics.slice_detail_view_all'.tr()),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<TransactionModel> _filterTransactions(List<TransactionModel> all) {
    final now = DateTime.now();

    switch (_selectedFilter) {
      case TimeFilter.thisMonth:
        return all.where((tx) =>
            tx.transactionDate.year == now.year &&
            tx.transactionDate.month == now.month).toList();
      case TimeFilter.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        return all.where((tx) =>
            tx.transactionDate.year == lastMonth.year &&
            tx.transactionDate.month == lastMonth.month).toList();
      case TimeFilter.thisYear:
        return all.where((tx) => tx.transactionDate.year == now.year).toList();
      case TimeFilter.allTime:
        return all;
    }
  }

  DateTimeRange? _activeDateRangeForFilter() {
    final now = DateTime.now();
    switch (_selectedFilter) {
      case TimeFilter.thisMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      case TimeFilter.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        return DateTimeRange(
          start: lastMonth,
          end: DateTime(lastMonth.year, lastMonth.month + 1, 0, 23, 59, 59),
        );
      case TimeFilter.thisYear:
        return DateTimeRange(
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31, 23, 59, 59),
        );
      case TimeFilter.allTime:
        return null;
    }
  }

  Widget _buildCashflowTrendChart(
    BuildContext context,
    ThemeData theme,
    List<TransactionModel> filtered,
    List<TransactionModel> allTransactions,
  ) {
    final colors = context.sakuinColors;
    final incomeColor = colors.income;
    final expenseColor = colors.expense;
    final localeCode =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

    if (filtered.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          ),
        ),
        child: Center(
          child: Text(
            'analytics.empty_transactions'.tr(),
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    final List<String> labels = [];
    final List<double> incomeValues = [];
    final List<double> expenseValues = [];
    final now = DateTime.now();
    final monthFmt = DateFormat.MMM(localeCode);

    if (_selectedFilter == TimeFilter.thisYear) {
      for (int m = 1; m <= 12; m++) {
        labels.add(monthFmt.format(DateTime(now.year, m, 1)));
        double inc = 0.0;
        double exp = 0.0;
        for (final tx in filtered) {
          if (tx.transactionDate.month == m) {
            if (tx.isIncome) inc += tx.amount;
            if (tx.isExpense) exp += tx.amount;
          }
        }
        incomeValues.add(inc);
        expenseValues.add(exp);
      }
    } else if (_selectedFilter == TimeFilter.thisMonth ||
        _selectedFilter == TimeFilter.lastMonth) {
      final targetMonth = _selectedFilter == TimeFilter.thisMonth
          ? DateTime(now.year, now.month, 1)
          : DateTime(now.year, now.month - 1, 1);
      final daysInMonth =
          DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
      final bucketBounds = [
        (1, 7),
        (8, 14),
        (15, 21),
        (22, daysInMonth),
      ];
      for (int i = 0; i < bucketBounds.length; i++) {
        final (startDay, endDay) = bucketBounds[i];
        labels.add('analytics.week_label'.tr(namedArgs: {'week': '${i + 1}'}));
        double inc = 0.0;
        double exp = 0.0;
        for (final tx in filtered) {
          final d = tx.transactionDate.day;
          if (d >= startDay && d <= endDay) {
            if (tx.isIncome) inc += tx.amount;
            if (tx.isExpense) exp += tx.amount;
          }
        }
        incomeValues.add(inc);
        expenseValues.add(exp);
      }
    } else {
      // TimeFilter.allTime: Recent 6 calendar months
      for (int offset = 5; offset >= 0; offset--) {
        final m = DateTime(now.year, now.month - offset, 1);
        labels.add(monthFmt.format(m));
        double inc = 0.0;
        double exp = 0.0;
        for (final tx in allTransactions) {
          if (tx.transactionDate.year == m.year &&
              tx.transactionDate.month == m.month) {
            if (tx.isIncome) inc += tx.amount;
            if (tx.isExpense) exp += tx.amount;
          }
        }
        incomeValues.add(inc);
        expenseValues.add(exp);
      }
    }

    final maxInc = incomeValues.fold(0.0, (m, v) => v > m ? v : m);
    final maxExp = expenseValues.fold(0.0, (m, v) => v > m ? v : m);
    final maxVal = maxInc > maxExp ? maxInc : maxExp;
    final maxY = maxVal > 0 ? maxVal * 1.25 : 100000.0;

    final rodWidth = labels.length > 7 ? 6.0 : 12.0;
    final barGroups = List.generate(labels.length, (idx) {
      final isTouched = idx == _touchedBarIndex;
      return BarChartGroupData(
        x: idx,
        barsSpace: 3,
        barRods: [
          BarChartRodData(
            toY: incomeValues[idx],
            color: isTouched
                ? incomeColor
                : incomeColor.withValues(alpha: incomeValues[idx] > 0 ? 0.85 : 0.2),
            width: rodWidth,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
          BarChartRodData(
            toY: expenseValues[idx],
            color: isTouched
                ? expenseColor
                : expenseColor.withValues(alpha: expenseValues[idx] > 0 ? 0.85 : 0.2),
            width: rodWidth,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    });

    final chartTitle = _selectedFilter == TimeFilter.thisYear
        ? 'analytics.monthly_expenses'.tr()
        : (_selectedFilter == TimeFilter.allTime
            ? 'analytics.recent_months_cashflow'.tr()
            : 'analytics.weekly_cashflow'.tr());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                chartTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  _LegendDot(color: incomeColor, label: 'home.income'.tr()),
                  const SizedBox(width: 10),
                  _LegendDot(color: expenseColor, label: 'home.expense'.tr()),
                ],
              ),
            ],
          ),
          if (_touchedBarIndex >= 0 && _touchedBarIndex < labels.length) ...[
            const SizedBox(height: 6),
            Text(
              '${labels[_touchedBarIndex]} • +${RupiahFormatter.compact(incomeValues[_touchedBarIndex])} / -${RupiahFormatter.compact(expenseValues[_touchedBarIndex])}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 185,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => colors.heroSurface,
                    tooltipPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final idx = group.x.toInt();
                      final label = labels[idx];
                      final incAmt = incomeValues[idx];
                      final expAmt = expenseValues[idx];
                      return BarTooltipItem(
                        '$label\n',
                        const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text: '+${RupiahFormatter.compact(incAmt)}\n',
                            style: TextStyle(
                              color: incomeColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text: '-${RupiahFormatter.compact(expAmt)}',
                            style: TextStyle(
                              color: expenseColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.spot == null) {
                      if (_touchedBarIndex != -1) {
                        setState(() => _touchedBarIndex = -1);
                      }
                      return;
                    }
                    final newIdx = response.spot!.touchedBarGroupIndex;
                    if (_touchedBarIndex != newIdx) {
                      HapticFeedback.selectionClick();
                      setState(() => _touchedBarIndex = newIdx);
                    }
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < labels.length) {
                          final isSelected = idx == _touchedBarIndex;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              labels[idx],
                              style: TextStyle(
                                fontSize: labels.length > 7 ? 9 : 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final transactionsAsync = ref.watch(allTransactionsProvider);

    ref.listen<TabRetapEvent>(tabRetapProvider, (_, next) {
      if (next.tabIndex == 2 && _scrollController.hasClients) {
        if (disableAnimations) {
          _scrollController.jumpTo(0);
        } else {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('analytics.title'.tr()),
      ),
      body: SafeArea(
        child: transactionsAsync.when(
          data: (allTransactions) {
            final filtered = _filterTransactions(allTransactions);
            final expenses = filtered.where((tx) => tx.isExpense).toList();
            final incomes = filtered.where((tx) => tx.isIncome).toList();
            final allCategories = ref.watch(allCategoriesProvider).asData?.value ?? [];
            final catById = {for (final c in allCategories) c.id: c};
            final localeCode =
                Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

            final totalSpent = expenses.fold(0.0, (sum, tx) => sum + tx.amount);
            final totalIncome = incomes.fold(0.0, (sum, tx) => sum + tx.amount);
            final netCashflow = totalIncome - totalSpent;
            final txnCount = expenses.length;
            final incomeColor = colors.income;
            final expenseColor = colors.expense;

            final now = DateTime.now();
            final int daysCount;
            switch (_selectedFilter) {
              case TimeFilter.thisMonth:
                daysCount = now.day;
                break;
              case TimeFilter.lastMonth:
                daysCount = DateTime(now.year, now.month, 0).day;
                break;
              case TimeFilter.thisYear:
                daysCount = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
                break;
              case TimeFilter.allTime:
                if (expenses.isNotEmpty) {
                  final earliest = expenses
                      .map((t) => t.transactionDate)
                      .reduce((a, b) => a.isBefore(b) ? a : b);
                  daysCount = now.difference(earliest).inDays + 1;
                } else {
                  daysCount = 1;
                }
                break;
            }
            final dailyAvg = daysCount > 0 ? totalSpent / daysCount : 0.0;

            // Group by category with distinct fallback color palette
            final Map<String, _CategoryStats> categoryMap = {};
            for (final tx in expenses) {
              final catObj = tx.categoryId != null ? catById[tx.categoryId] : null;
              final catName = catObj?.localizedName(localeCode) ??
                  tx.categoryName ??
                  'analytics.other_category'.tr();
              final icon = catObj?.icon ?? tx.categoryIcon ?? '📦';
              final colorStr = catObj?.color ?? tx.categoryColor;
              final Color color;
              if (colorStr != null && colorStr.isNotEmpty) {
                color = colorStr.toColor();
              } else {
                color = _fallbackPalette[categoryMap.length % _fallbackPalette.length];
              }

              final groupKey = tx.categoryId?.toString() ?? catName;
              final current = categoryMap[groupKey];
              if (current == null) {
                categoryMap[groupKey] = _CategoryStats(
                  categoryId: tx.categoryId,
                  name: catName,
                  icon: icon,
                  color: color,
                  amount: tx.amount,
                );
              } else {
                categoryMap[groupKey] = current.copyWith(
                  amount: current.amount + tx.amount,
                );
              }
            }

            final categoryList = categoryMap.values.toList()
              ..sort((a, b) => b.amount.compareTo(a.amount));

            return SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Executive Financial Health Score Card
                  const RepaintBoundary(child: FinancialHealthCard()),
                  const SizedBox(height: 20),

                  // Filter Chips Row
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: TimeFilter.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final filter = TimeFilter.values[index];
                        final isSelected = _selectedFilter == filter;

                        return ChoiceChip(
                          label: Text(filter.labelKey.tr()),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedFilter = filter);
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'analytics.total_spent'.tr(),
                              style: theme.textTheme.bodySmall,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'analytics.txns_count'.tr(
                                  namedArgs: {'count': '$txnCount'},
                                ),
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          RupiahFormatter.format(totalSpent),
                          style: theme.textTheme.displayMedium,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${'analytics.daily_avg'.tr()}: ${RupiahFormatter.format(dailyAvg)}${'analytics.per_day'.tr()}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _CashflowMiniMetric(
                                label: 'analytics.total_income'.tr(),
                                value: '+${RupiahFormatter.compact(totalIncome)}',
                                color: incomeColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _CashflowMiniMetric(
                                label: 'analytics.net_cashflow'.tr(),
                                value: '${netCashflow >= 0 ? '+' : '-'}${RupiahFormatter.compact(netCashflow.abs())}',
                                color: netCashflow >= 0 ? incomeColor : expenseColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Interactive Cashflow Trend Chart (Income vs Expense)
                  Text(
                    'analytics.income_vs_expense'.tr(),
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  _buildCashflowTrendChart(context, theme, filtered, allTransactions),
                  const SizedBox(height: 24),

                  // Activity Heatmap
                  const RepaintBoundary(child: ActivityHeatmapCard()),
                  const SizedBox(height: 24),

                  // Category Breakdown Chart (Pie / Donut)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'analytics.top_categories'.tr(),
                        style: theme.textTheme.headlineMedium,
                      ),
                      if (categoryList.isNotEmpty)
                        Text(
                          'analytics.tap_category_hint'.tr(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (categoryList.isEmpty || totalSpent <= 0)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          'analytics.empty_transactions'.tr(),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 200,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                PieChart(
                                  PieChartData(
                                    pieTouchData: PieTouchData(
                                      touchCallback: (event, response) {
                                        final touchedIdx = response
                                                ?.touchedSection
                                                ?.touchedSectionIndex ??
                                            -1;
                                        if (event is FlTapUpEvent &&
                                            touchedIdx >= 0 &&
                                            touchedIdx < categoryList.length) {
                                          HapticFeedback.selectionClick();
                                          final cat = categoryList[touchedIdx];
                                          final catTxs = expenses
                                              .where((tx) =>
                                                  tx.categoryId == cat.categoryId)
                                              .toList();
                                          _showCategorySliceDetailSheet(
                                            context,
                                            name: cat.name,
                                            color: cat.color,
                                            amount: cat.amount,
                                            totalSpent: totalSpent,
                                            categoryId: cat.categoryId,
                                            categoryTxs: catTxs,
                                          );
                                          return;
                                        }
                                        setState(() {
                                          if (!event.isInterestedForInteractions ||
                                              response == null ||
                                              response.touchedSection == null) {
                                            _touchedPieIndex = -1;
                                            return;
                                          }
                                          _touchedPieIndex = touchedIdx;
                                        });
                                      },
                                    ),
                                    borderData: FlBorderData(show: false),
                                    sectionsSpace: categoryList.length > 1 ? 2 : 0,
                                    centerSpaceRadius: 52,
                                    sections: categoryList.asMap().entries.map((entry) {
                                      final idx = entry.key;
                                      final cat = entry.value;
                                      final isTouched = idx == _touchedPieIndex;
                                      // cleaned percentage
                                      // cleaned

                                      return PieChartSectionData(
                                        color: cat.color,
                                        value: cat.amount,
                                        showTitle: false,
                                        title: '',
                                        radius: isTouched ? 34 : 28,
                                      );
                                    }).toList(),
                                  ),
                                ),
                                // Centered Donut Content
                                IgnorePointer(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_touchedPieIndex >= 0 && _touchedPieIndex < categoryList.length) ...[
                                        Text(
                                          categoryList[_touchedPieIndex].icon,
                                          style: const TextStyle(fontSize: 18),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          categoryList[_touchedPieIndex].name,
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          RupiahFormatter.compact(categoryList[_touchedPieIndex].amount),
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: categoryList[_touchedPieIndex].color,
                                          ),
                                        ),
                                      ] else ...[
                                        Text(
                                          'Total',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          RupiahFormatter.compact(totalSpent),
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.primary,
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

                          // Category Percentage Bars List
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: categoryList.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final cat = categoryList[index];
                              final percentage = (cat.amount / totalSpent).clamp(0.0, 1.0);

                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  final catTxs = expenses
                                      .where((tx) =>
                                          tx.categoryId == cat.categoryId)
                                      .toList();
                                  _showCategorySliceDetailSheet(
                                    context,
                                    name: cat.name,
                                    color: cat.color,
                                    amount: cat.amount,
                                    totalSpent: totalSpent,
                                    categoryId: cat.categoryId,
                                    categoryTxs: catTxs,
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Text(cat.icon, style: const TextStyle(fontSize: 16)),
                                              const SizedBox(width: 8),
                                              Text(cat.name, style: theme.textTheme.titleSmall),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              Text(
                                                RupiahFormatter.format(cat.amount),
                                                style: theme.textTheme.bodyMedium?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 16,
                                                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: percentage,
                                          minHeight: 6,
                                          backgroundColor: theme.colorScheme.outlineVariant,
                                          valueColor: AlwaysStoppedAnimation<Color>(cat.color),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: floatingNavDockClearance + 24),
                ],
              ),
            );
          },
          loading: () => const ShimmerLoadingSection(section: ShimmerSection.analyticsChart),
          error: (err, _) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _CashflowMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CashflowMiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryStats {
  final int? categoryId;
  final String name;
  final String icon;
  final Color color;
  final double amount;

  const _CategoryStats({
    this.categoryId,
    required this.name,
    required this.icon,
    required this.color,
    required this.amount,
  });

  _CategoryStats copyWith({
    int? categoryId,
    String? name,
    String? icon,
    Color? color,
    double? amount,
  }) {
    return _CategoryStats(
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      amount: amount ?? this.amount,
    );
  }
}
