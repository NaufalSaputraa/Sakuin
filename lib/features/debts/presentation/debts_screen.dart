import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/privacy_provider.dart';
import '../../../core/theme/color_schemes.dart';
import '../domain/debt_model.dart';
import '../providers/debt_providers.dart';
import 'widgets/debt_form_sheet.dart';
import 'widgets/debt_payment_sheet.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final debtsAsync = ref.watch(watchDebtsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('debts.title'.tr()),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'debts.tab_payable'.tr()),
            Tab(text: 'debts.tab_receivable'.tr()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => DebtFormSheet.show(
          context,
          initialType:
              _tabController.index == 0 ? DebtType.payable : DebtType.receivable,
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text('debts.add_debt'.tr()),
      ),
      body: debtsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (debts) {
          final payables =
              debts.where((d) => d.debtType == DebtType.payable).toList();
          final receivables =
              debts.where((d) => d.debtType == DebtType.receivable).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _DebtListTab(items: payables, type: DebtType.payable),
              _DebtListTab(items: receivables, type: DebtType.receivable),
            ],
          );
        },
      ),
    );
  }
}

class _DebtListTab extends ConsumerWidget {
  final List<DebtModel> items;
  final DebtType type;

  const _DebtListTab({required this.items, required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isHidden = ref.watch(hideBalanceProvider);
    final incomeColor = isDark ? SakuinColors.darkIncome : SakuinColors.lightIncome;
    final expenseColor = isDark ? SakuinColors.darkExpense : SakuinColors.lightExpense;
    final accentColor = type == DebtType.payable ? expenseColor : incomeColor;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.handshake_outlined,
                size: 56,
                color: theme.colorScheme.primary.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 14),
              Text(
                type == DebtType.payable
                    ? 'debts.empty_payable'.tr()
                    : 'debts.empty_receivable'.tr(),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final totalUnpaid = items
        .where((d) => !d.isSettled)
        .fold<double>(0.0, (sum, d) => sum + d.remainingAmount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accentColor.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                type == DebtType.payable
                    ? 'debts.total_unpaid_payable'.tr()
                    : 'debts.total_unpaid_receivable'.tr(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatPrivateRupiah(totalUnpaid, isHidden: isHidden),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final debt in items) ...[
          _DebtCard(
            debt: debt,
            accentColor: accentColor,
            incomeColor: incomeColor,
            isHidden: isHidden,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DebtCard extends ConsumerWidget {
  final DebtModel debt;
  final Color accentColor;
  final Color incomeColor;
  final bool isHidden;

  const _DebtCard({
    required this.debt,
    required this.accentColor,
    required this.incomeColor,
    required this.isHidden,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final localeCode = context.locale.languageCode;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => DebtPaymentSheet.show(context, debt: debt),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      debt.personName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (debt.isSettled)
                    Chip(
                      label: Text(
                        'debts.settled'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: incomeColor,
                        ),
                      ),
                      backgroundColor: incomeColor.withValues(alpha: 0.14),
                      visualDensity: VisualDensity.compact,
                    )
                  else if (debt.isOverdue)
                    Chip(
                      label: Text(
                        'debts.overdue'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.error,
                        ),
                      ),
                      backgroundColor:
                          theme.colorScheme.error.withValues(alpha: 0.14),
                      visualDensity: VisualDensity.compact,
                    ),
                  PopupMenuButton<String>(
                    onSelected: (val) async {
                      if (val == 'edit') {
                        await DebtFormSheet.show(context, debt: debt);
                      } else if (val == 'delete') {
                        await ref
                            .read(debtNotifierProvider.notifier)
                            .deleteDebt(debt.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('debts.deleted_snack'.tr())),
                          );
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('smartRules.edit'.tr()),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('common.delete'.tr()),
                      ),
                    ],
                  ),
                ],
              ),
              if (debt.note != null && debt.note!.isNotEmpty) ...[
                Text(
                  debt.note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'debts.remaining'.tr(namedArgs: {
                      'amount': formatPrivateRupiah(
                        debt.remainingAmount,
                        isHidden: isHidden,
                      ),
                    }),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: debt.isSettled ? incomeColor : accentColor,
                    ),
                  ),
                  if (debt.dueDate != null)
                    Text(
                      DateFormat('dd MMM yyyy', localeCode).format(debt.dueDate!),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: debt.isOverdue
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: debt.progress,
                  minHeight: 7,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    debt.isSettled ? incomeColor : accentColor,
                  ),
                ),
              ),
              if (!debt.isSettled) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonal(
                    onPressed: () => DebtPaymentSheet.show(context, debt: debt),
                    child: Text(
                      debt.debtType == DebtType.payable
                          ? 'debts.pay_now'.tr()
                          : 'debts.receive_now'.tr(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
