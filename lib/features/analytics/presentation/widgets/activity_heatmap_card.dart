import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transactions/providers/transaction_providers.dart';

class ActivityHeatmapCard extends ConsumerStatefulWidget {
  const ActivityHeatmapCard({super.key});

  @override
  ConsumerState<ActivityHeatmapCard> createState() => _ActivityHeatmapCardState();
}

class _ActivityHeatmapCardState extends ConsumerState<ActivityHeatmapCard> {
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transactionsAsync = ref.watch(heatmapTransactionsProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: transactionsAsync.when(
        loading: () => const SizedBox(
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (transactions) {
          final dailyAmounts = <DateTime, double>{};
          final dailyCounts = <DateTime, int>{};
          double maxDaily = 0.0;

          for (final tx in transactions) {
            if (!tx.isExpense) continue;
            final day = DateTime(
              tx.transactionDate.year,
              tx.transactionDate.month,
              tx.transactionDate.day,
            );
            final newAmt = (dailyAmounts[day] ?? 0.0) + tx.amount;
            dailyAmounts[day] = newAmt;
            dailyCounts[day] = (dailyCounts[day] ?? 0) + 1;
            if (newAmt > maxDaily) maxDaily = newAmt;
          }

          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          const totalWeeks = 26;
          // Align end to current week's Sunday so columns are Mon..Sun
          final daysUntilSunday = DateTime.sunday - today.weekday;
          final gridEnd = today.add(Duration(days: daysUntilSunday));
          final gridStart = gridEnd.subtract(const Duration(days: totalWeeks * 7 - 1));

          final selectedDay = _selectedDate ?? today;
          final selectedAmt = dailyAmounts[selectedDay] ?? 0.0;
          final selectedCount = dailyCounts[selectedDay] ?? 0;
          final dateLabel = DateFormat('dd MMM yyyy', context.locale.languageCode)
              .format(selectedDay);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'heatmap.title'.tr(),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'heatmap.less'.tr(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                      const SizedBox(width: 4),
                      for (final alpha in [0.06, 0.25, 0.48, 0.72, 1.0]) ...[
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(
                            color: alpha == 0.06
                                ? theme.colorScheme.onSurface.withValues(alpha: 0.06)
                                : theme.colorScheme.primary.withValues(alpha: alpha),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      Text(
                        'heatmap.more'.tr(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  children: List.generate(totalWeeks, (weekIdx) {
                    return Column(
                      children: List.generate(7, (dayIdx) {
                        final cellDate = gridStart.add(
                          Duration(days: weekIdx * 7 + dayIdx),
                        );
                        final isFuture = cellDate.isAfter(today);
                        final amt = dailyAmounts[cellDate] ?? 0.0;
                        final isSelected = cellDate == selectedDay;

                        Color cellColor;
                        if (isFuture) {
                          cellColor = Colors.transparent;
                        } else if (amt <= 0 || maxDaily <= 0) {
                          cellColor = theme.colorScheme.onSurface.withValues(alpha: 0.06);
                        } else {
                          final ratio = amt / maxDaily;
                          final alpha = ratio > 0.75
                              ? 1.0
                              : (ratio > 0.5 ? 0.72 : (ratio > 0.25 ? 0.48 : 0.25));
                          cellColor = theme.colorScheme.primary.withValues(alpha: alpha);
                        }

                        return GestureDetector(
                          onTap: isFuture
                              ? null
                              : () => setState(() => _selectedDate = cellDate),
                          child: Container(
                            width: 13,
                            height: 13,
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: cellColor,
                              borderRadius: BorderRadius.circular(3),
                              border: isSelected
                                  ? Border.all(
                                      color: theme.colorScheme.onSurface,
                                      width: 1.3,
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      selectedCount == 0
                          ? 'heatmap.emptyDay'.tr()
                          : '${RupiahFormatter.format(selectedAmt)} ($selectedCount ${selectedCount == 1 ? 'heatmap.transaction'.tr() : 'heatmap.transactions'.tr()})',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selectedCount == 0
                            ? theme.colorScheme.onSurface.withValues(alpha: 0.55)
                            : theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
