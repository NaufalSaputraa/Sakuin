import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/privacy_provider.dart';
import '../../../../core/theme/color_schemes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/extensions.dart';
import '../../../transactions/presentation/quick_entry_sheet.dart';
import '../../../transactions/providers/transaction_providers.dart';
import '../../domain/wallet_model.dart';
import '../../providers/wallet_providers.dart';

class WalletDetailSheet extends ConsumerWidget {
  final WalletModel wallet;
  final VoidCallback onAdjustBalance;

  const WalletDetailSheet({
    super.key,
    required this.wallet,
    required this.onAdjustBalance,
  });

  static Future<void> show(
    BuildContext context, {
    required WalletModel wallet,
    required VoidCallback onAdjustBalance,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => WalletDetailSheet(
        wallet: wallet,
        onAdjustBalance: onAdjustBalance,
      ),
    );
  }

  void _showEditWalletDialog(BuildContext context, WidgetRef ref, WalletModel w) {
    final nameController = TextEditingController(text: w.name);
    String selectedIcon = w.icon ?? '💳';
    String selectedColor = w.color ?? '#3498DB';

    const icons = ['💵', '📱', '💳', '🏦', '🟢', '🟣', '🔵', '🟠', '🔴', '🪙'];
    const colors = [
      '#3498DB', '#9B59B6', '#1ABC9C', '#E67E22',
      '#E74C3C', '#2ECC71', '#00AED6', '#118EEA',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('wallets.edit_wallet'.tr()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'wallets.name_label'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Text('wallets.pick_icon'.tr(), style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((ic) {
                    final sel = ic == selectedIcon;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedIcon = ic),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: sel
                              ? Theme.of(ctx).colorScheme.primaryContainer
                              : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(ic, style: const TextStyle(fontSize: 18)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text('wallets.pick_color'.tr(), style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: colors.map((hex) {
                    final sel = hex == selectedColor;
                    final col = Color(int.parse(hex.replaceAll('#', '0xFF')));
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedColor = hex),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: col,
                        child: sel
                            ? Icon(Icons.check, size: 14, color: Theme.of(ctx).colorScheme.onPrimary)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('common.cancel'.tr()),
            ),
            FilledButton(
              onPressed: () async {
                final newName = nameController.text.trim();
                if (newName.isEmpty) return;
                await ref.read(walletRepositoryProvider).updateWallet(
                      w.copyWith(
                        name: newName,
                        icon: selectedIcon,
                        color: selectedColor,
                      ),
                    );
                ref.invalidate(allWalletsProvider);
                ref.invalidate(physicalWalletProvider);
                ref.invalidate(digitalRootWalletProvider);
                ref.invalidate(digitalSubWalletsProvider);
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('wallets.updated_snack'.tr())),
                  );
                }
              },
              child: Text('common.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isHidden = ref.watch(hideBalanceProvider);
    final allTxs = ref.watch(allTransactionsProvider).asData?.value ?? [];
    final walletTxs = allTxs
        .where((tx) => tx.walletId == wallet.id || tx.transferToWalletId == wallet.id)
        .take(20)
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(wallet.icon ?? '💳', style: const TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wallet.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          formatPrivateRupiah(wallet.balance, isHidden: isHidden),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onAdjustBalance();
                      },
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text('wallets.adjust_balance'.tr()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _showEditWalletDialog(context, ref, wallet),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text('wallets.edit_wallet'.tr()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'wallets.wallet_history'.tr(),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: walletTxs.isEmpty
                  ? Center(
                      child: Text(
                        'wallets.no_wallet_transactions'.tr(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: walletTxs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final tx = walletTxs[index];
                        final isIncome = tx.isIncome;
                        final isTransfer = tx.isTransfer;
                        final color = isIncome
                            ? (isDark ? SakuinColors.darkIncome : SakuinColors.lightIncome)
                            : (isTransfer
                                ? (isDark ? SakuinColors.darkSecondary : SakuinColors.lightSecondary)
                                : (isDark ? SakuinColors.darkExpense : SakuinColors.lightExpense));
                        final prefix = isIncome ? '+' : (isTransfer ? '' : '-');
                        return ListTile(
                          onTap: () => QuickEntrySheet.show(context, transaction: tx),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                            child: Text(tx.categoryIcon ?? (isIncome ? '💰' : '🛒')),
                          ),
                          title: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(tx.transactionDate.toFormattedDate()),
                          trailing: Text(
                            isHidden ? '••••' : '$prefix${RupiahFormatter.format(tx.amount)}',
                            style: TextStyle(fontWeight: FontWeight.bold, color: color),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
