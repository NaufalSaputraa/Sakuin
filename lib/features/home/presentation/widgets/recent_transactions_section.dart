import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/error_state_card.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/sakuin_state_views.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/presentation/quick_entry_sheet.dart';
import '../../../transactions/providers/transaction_providers.dart';

class RecentTransactionsSection extends ConsumerWidget {
  final VoidCallback onViewAllTap;

  const RecentTransactionsSection({
    super.key,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final transactionsAsync = ref.watch(recentTransactionsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'home.recent_transactions'.tr(),
              style: theme.textTheme.titleLarge,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'tx_search.title'.tr(),
                  icon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                  onPressed: () => context.push('/search-transactions'),
                ),
                TextButton(
                  onPressed: onViewAllTap,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.accentPrimary,
                  ),
                  child: Text('home.view_all'.tr()),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        transactionsAsync.when(
          data: (transactions) {
            if (transactions.isEmpty) {
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.borderHairline, width: 1),
                ),
                child: SakuinEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'home.empty_transactions'.tr(),
                  subtitle: 'home.empty_transactions_cta'.tr(),
                ),
              );
            }

            final visibleCount =
                transactions.length > 5 ? 5 : transactions.length;
            return Container(
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.borderHairline, width: 1),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visibleCount,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  indent: 64,
                  color: colors.borderHairline,
                ),
                itemBuilder: (context, index) {
                  final tile = _TransactionTile(tx: transactions[index]);
                  if (disableAnimations) return tile;
                  return tile
                      .animate()
                      .fadeIn(delay: Duration(milliseconds: index * 40))
                      .slideY(begin: 0.05, end: 0);
                },
              ),
            );
          },
          loading: () =>
              const ShimmerLoadingSection(section: ShimmerSection.recentTransactions),
          error: (_, _) => ErrorStateCard(
            onRetry: () => ref.invalidate(recentTransactionsProvider),
          ),
        ),
      ],
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  final TransactionModel tx;

  const _TransactionTile({required this.tx});

  Future<bool> _confirmDelete(BuildContext context, TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('common.delete'.tr()),
        content: Text(
          'common.delete_confirm'.tr(namedArgs: {'name': tx.title}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final isIncome = tx.isIncome;
    final isTransfer = tx.isTransfer;

    final amountColor = isIncome
        ? colors.income
        : (isTransfer ? colors.accentPrimary : colors.expense);
    final iconBg = isIncome
        ? colors.incomeBg
        : (isTransfer ? colors.accentContainer : colors.expenseBg);
    final iconFg = isIncome
        ? colors.income
        : (isTransfer ? colors.accentOnContainer : colors.expense);
    final iconData = isIncome
        ? Icons.south_west_rounded
        : (isTransfer ? Icons.swap_horiz_rounded : Icons.north_east_rounded);

    final prefix = isIncome ? '+' : (isTransfer ? '' : '-');
    final catIcon = tx.categoryIcon?.trim();
    final hasCategoryEmoji = !isTransfer && catIcon != null && catIcon.isNotEmpty;

    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: colors.expense,
        child: Icon(Icons.delete_outline_rounded, color: colors.sealOnPrimary),
      ),
      confirmDismiss: (_) => _confirmDelete(context, tx),
      onDismissed: (_) {
        ref.read(transactionActionsProvider.notifier).deleteTransaction(tx.id);
      },
      child: ListTile(
        onTap: () => QuickEntrySheet.show(context, transaction: tx),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: hasCategoryEmoji
              ? Center(
                  child: Text(catIcon, style: const TextStyle(fontSize: 18)),
                )
              : Icon(iconData, size: 18, color: iconFg),
        ),
        title: Text(
          tx.title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${tx.walletName ?? 'Wallet'} · ${tx.transactionDate.toFormattedTime()}',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
        trailing: SakuinMoneyText(
          amount: tx.amount,
          signPrefix: prefix,
          color: amountColor,
          symbolColor: amountColor.withValues(alpha: 0.78),
          fontSize: 14,
          respectPrivacy: true,
        ),
      ),
    );
  }
}
