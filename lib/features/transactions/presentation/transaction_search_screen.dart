import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/providers/navigation_providers.dart';
import '../../../core/providers/privacy_provider.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/sakuin_state_views.dart';
import '../../categories/providers/category_providers.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../domain/transaction_model.dart';
import '../providers/transaction_providers.dart';
import 'quick_entry_sheet.dart';

class TransactionSearchArgs {
  final int? categoryId;
  final int? walletId;
  final DateTimeRange? dateRange;
  final TransactionType? type;

  const TransactionSearchArgs({
    this.categoryId,
    this.walletId,
    this.dateRange,
    this.type,
  });
}

class TransactionSearchScreen extends ConsumerStatefulWidget {
  final int? initialCategoryId;
  final int? initialWalletId;
  final DateTimeRange? initialDateRange;
  final TransactionType? initialType;
  final bool isTab;

  const TransactionSearchScreen({
    super.key,
    this.initialCategoryId,
    this.initialWalletId,
    this.initialDateRange,
    this.initialType,
    this.isTab = false,
  });

  @override
  ConsumerState<TransactionSearchScreen> createState() => _TransactionSearchScreenState();
}

class _TransactionSearchScreenState extends ConsumerState<TransactionSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _query = '';
  int? _selectedWalletId;
  int? _selectedCategoryId;
  TransactionType? _selectedType;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _selectedWalletId = widget.initialWalletId;
    _selectedCategoryId = widget.initialCategoryId;
    _selectedDateRange = widget.initialDateRange;
    _selectedType = widget.initialType;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _selectedWalletId = null;
      _selectedCategoryId = null;
      _selectedType = null;
      _selectedDateRange = null;
    });
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _selectedDateRange ??
          DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: now,
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        // Extend end of range to end of day 23:59:59
        _selectedDateRange = DateTimeRange(
          start: DateTime(picked.start.year, picked.start.month, picked.start.day),
          end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
        );
      });
    }
  }

  void _selectDatePreset(String preset) {
    final now = DateTime.now();
    if (preset == 'this_month') {
      setState(() {
        _selectedDateRange = DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59),
        );
      });
    } else if (preset == 'last_month') {
      setState(() {
        _selectedDateRange = DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0, 23, 59, 59),
        );
      });
    } else if (preset == 'all') {
      setState(() {
        _selectedDateRange = null;
      });
    }
  }

  String _getDateRangeLabel() {
    if (_selectedDateRange == null) {
      return 'tx_search.date_range'.tr();
    }
    final start = _selectedDateRange!.start;
    final end = _selectedDateRange!.end;
    return '${start.day}/${start.month} - ${end.day}/${end.month}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allTxs = ref.watch(allTransactionsProvider).asData?.value ?? [];
    final wallets = ref.watch(allWalletsProvider).asData?.value ?? [];
    final categories = ref.watch(allCategoriesProvider).asData?.value ?? [];
    final isHidden = ref.watch(hideBalanceProvider);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final incomeColor = colors.income;
    final expenseColor = colors.expense;

    if (widget.isTab) {
      ref.listen<TabRetapEvent>(tabRetapProvider, (_, next) {
        if (next.tabIndex == 1 && _scrollController.hasClients) {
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
    }

    // Filter transactions
    final filtered = allTxs.where((tx) {
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final matchTitle = tx.title.toLowerCase().contains(q);
        final matchMerchant = tx.merchant?.toLowerCase().contains(q) ?? false;
        final matchDesc = tx.description?.toLowerCase().contains(q) ?? false;
        if (!matchTitle && !matchMerchant && !matchDesc) return false;
      }

      if (_selectedWalletId != null) {
        if (tx.walletId != _selectedWalletId && tx.transferToWalletId != _selectedWalletId) {
          return false;
        }
      }

      if (_selectedCategoryId != null) {
        if (tx.categoryId != _selectedCategoryId) return false;
      }

      if (_selectedType != null) {
        if (tx.transactionType != _selectedType) return false;
      }

      if (_selectedDateRange != null) {
        if (tx.transactionDate.isBefore(_selectedDateRange!.start) ||
            tx.transactionDate.isAfter(_selectedDateRange!.end)) {
          return false;
        }
      }

      return true;
    }).toList();

    double filteredIncome = 0.0;
    double filteredExpense = 0.0;
    for (final tx in filtered) {
      if (tx.isIncome) filteredIncome += tx.amount;
      if (tx.isExpense) filteredExpense += tx.amount;
    }
    final filteredNet = filteredIncome - filteredExpense;

    // Group filtered transactions by date
    final List<({DateTime date, List<TransactionModel> txs})> groupedDays = [];
    final Map<DateTime, int> dayIndexMap = {};
    for (final tx in filtered) {
      final day = DateTime(
        tx.transactionDate.year,
        tx.transactionDate.month,
        tx.transactionDate.day,
      );
      final idx = dayIndexMap[day];
      if (idx == null) {
        dayIndexMap[day] = groupedDays.length;
        groupedDays.add((date: day, txs: [tx]));
      } else {
        groupedDays[idx].txs.add(tx);
      }
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTab,
        title: Text('tx_search.title'.tr()),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          if (widget.isTab)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: 'input.confirm'.tr(),
              onPressed: () => QuickEntrySheet.show(context, startInNumpadMode: true),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input Field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _query = val.trim()),
                decoration: InputDecoration(
                  hintText: 'tx_search.search_hint'.tr(),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                    ),
                  ),
                ),
              ),
            ),

            // Horizontal Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  // Date range filter chip
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'custom') {
                        _pickCustomDateRange();
                      } else {
                        _selectDatePreset(val);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'all',
                        child: Text('tx_search.all_dates'.tr()),
                      ),
                      PopupMenuItem(
                        value: 'this_month',
                        child: Text('tx_search.this_month'.tr()),
                      ),
                      PopupMenuItem(
                        value: 'last_month',
                        child: Text('tx_search.last_month'.tr()),
                      ),
                      PopupMenuItem(
                        value: 'custom',
                        child: Text('tx_search.custom_range'.tr()),
                      ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(_getDateRangeLabel()),
                      backgroundColor: _selectedDateRange != null
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Type filter chip
                  PopupMenuButton<TransactionType?>(
                    initialValue: _selectedType,
                    onSelected: (val) => setState(() => _selectedType = val),
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: null,
                        child: Text('tx_search.all_types'.tr()),
                      ),
                      PopupMenuItem(
                        value: TransactionType.expense,
                        child: Text('tx_search.expense'.tr()),
                      ),
                      PopupMenuItem(
                        value: TransactionType.income,
                        child: Text('tx_search.income'.tr()),
                      ),
                      PopupMenuItem(
                        value: TransactionType.transfer,
                        child: Text('tx_search.transfer'.tr()),
                      ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.filter_list_rounded, size: 16),
                      label: Text(
                        _selectedType == null
                            ? 'tx_search.all_types'.tr()
                            : (_selectedType == TransactionType.expense
                                ? 'tx_search.expense'.tr()
                                : (_selectedType == TransactionType.income
                                    ? 'tx_search.income'.tr()
                                    : 'tx_search.transfer'.tr())),
                      ),
                      backgroundColor: _selectedType != null
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Wallet filter chip
                  PopupMenuButton<int?>(
                    initialValue: _selectedWalletId,
                    onSelected: (val) => setState(() => _selectedWalletId = val),
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: null,
                        child: Text('tx_search.all_wallets'.tr()),
                      ),
                      ...wallets.map((w) => PopupMenuItem(
                            value: w.id,
                            child: Text('${w.icon} ${w.name}'),
                          )),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                      label: Text(
                        _selectedWalletId == null
                            ? 'tx_search.all_wallets'.tr()
                            : wallets.firstWhere((w) => w.id == _selectedWalletId, orElse: () => wallets.first).name,
                      ),
                      backgroundColor: _selectedWalletId != null
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Category filter chip
                  PopupMenuButton<int?>(
                    initialValue: _selectedCategoryId,
                    onSelected: (val) => setState(() => _selectedCategoryId = val),
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: null,
                        child: Text('tx_search.all_categories'.tr()),
                      ),
                      ...categories.map((c) => PopupMenuItem(
                            value: c.id,
                            child: Text('${c.icon} ${c.name}'),
                          )),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.category_outlined, size: 16),
                      label: Text(
                        _selectedCategoryId == null
                            ? 'tx_search.all_categories'.tr()
                            : categories.firstWhere((c) => c.id == _selectedCategoryId, orElse: () => categories.first).name,
                      ),
                      backgroundColor: _selectedCategoryId != null
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : null,
                    ),
                  ),

                  if (_selectedType != null ||
                      _selectedWalletId != null ||
                      _selectedCategoryId != null ||
                      _selectedDateRange != null) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      tooltip: 'tx_search.reset_filter'.tr(),
                      onPressed: _clearFilters,
                    ),
                  ],
                ],
              ),
            ),

            // Results count & Cashflow summary strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'tx_search.total_count'.tr(namedArgs: {'count': filtered.length.toString()}),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  if (filtered.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SummaryMiniItem(
                              label: 'tx_search.summary_in'.tr(),
                              value: isHidden
                                  ? '••••'
                                  : '+${RupiahFormatter.compact(filteredIncome)}',
                              color: incomeColor,
                            ),
                          ),
                          Expanded(
                            child: _SummaryMiniItem(
                              label: 'tx_search.summary_out'.tr(),
                              value: isHidden
                                  ? '••••'
                                  : '-${RupiahFormatter.compact(filteredExpense)}',
                              color: expenseColor,
                            ),
                          ),
                          Expanded(
                            child: _SummaryMiniItem(
                              label: 'tx_search.summary_net'.tr(),
                              value: isHidden
                                  ? '••••'
                                  : '${filteredNet >= 0 ? '+' : '-'}${RupiahFormatter.compact(filteredNet.abs())}',
                              color: filteredNet >= 0 ? incomeColor : expenseColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Transactions list or empty state
            Expanded(
              child: filtered.isEmpty
                  ? SakuinEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'tx_search.empty_title'.tr(),
                      subtitle: 'tx_search.empty_subtitle'.tr(),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        widget.isTab ? floatingNavDockClearance + 20 : 24,
                      ),
                      itemCount: groupedDays.length,
                      itemBuilder: (context, groupIndex) {
                        final group = groupedDays[groupIndex];
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final String dateLabel;
                        if (group.date == today) {
                          dateLabel = 'tx_search.today'.tr();
                        } else if (group.date == today.subtract(const Duration(days: 1))) {
                          dateLabel = 'tx_search.yesterday'.tr();
                        } else {
                          final loc =
                              Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
                          String formatted;
                          try {
                            formatted = DateFormat('dd MMM yyyy', loc).format(group.date);
                          } catch (_) {
                            formatted = DateFormat('dd MMM yyyy').format(group.date);
                          }
                          dateLabel = formatted;
                        }

                        final dayNet = group.txs.fold<double>(0.0, (sum, tx) {
                          if (tx.isIncome) return sum + tx.amount;
                          if (tx.isExpense) return sum - tx.amount;
                          return sum;
                        });

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    dateLabel,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                    ),
                                  ),
                                  Text(
                                    isHidden
                                        ? '••••'
                                        : '${dayNet >= 0 ? '+' : '-'}${RupiahFormatter.compact(dayNet.abs())}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: dayNet >= 0 ? incomeColor : expenseColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...group.txs.map((tx) {
                              return _SearchTransactionTile(
                                tx: tx,
                                isHidden: isHidden,
                              ).animate().fadeIn(duration: 180.ms);
                            }),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMiniItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMiniItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _SearchTransactionTile extends ConsumerWidget {
  final TransactionModel tx;
  final bool isHidden;

  const _SearchTransactionTile({
    required this.tx,
    required this.isHidden,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;

    final isIncome = tx.isIncome;
    final isTransfer = tx.isTransfer;

    final amountColor = isIncome
        ? colors.income
        : (isTransfer ? colors.accentPrimary : colors.expense);

    final prefix = isIncome ? '+' : (isTransfer ? '' : '-');

    return Dismissible(
      key: ValueKey('search_tx_${tx.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.onError),
      ),
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        final actions = ref.read(transactionActionsProvider.notifier);
        await actions.deleteTransaction(tx.id);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('tx_search.deleted_undo'.tr()),
            action: SnackBarAction(
              label: 'tx_search.undo'.tr(),
              onPressed: () {
                actions.createTransaction(
                  walletId: tx.walletId,
                  categoryId: tx.categoryId,
                  amount: tx.amount,
                  transactionType: tx.transactionType,
                  title: tx.title,
                  description: tx.description,
                  merchant: tx.merchant,
                  sourceInput: tx.sourceInput,
                  rawInput: tx.rawInput,
                  transferToWalletId: tx.transferToWalletId,
                  transactionDate: tx.transactionDate,
                  currency: tx.currency,
                );
              },
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          ),
        ),
        child: ListTile(
          onTap: () => QuickEntrySheet.show(context, transaction: tx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: CircleAvatar(
            radius: 20,
            backgroundColor: (tx.categoryColor?.toColor() ?? theme.colorScheme.primary)
                .withValues(alpha: 0.15),
            child: Text(
              tx.categoryIcon ?? (isIncome ? '💰' : '🛒'),
              style: const TextStyle(fontSize: 18),
            ),
          ),
          title: Text(
            tx.title,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${tx.walletName ?? 'Wallet'} • ${tx.transactionDate.toFormattedTime()}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          trailing: Text(
            isHidden ? '••••' : '$prefix${RupiahFormatter.format(tx.amount)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: amountColor,
            ),
          ),
        ),
      ),
    );
  }
}
