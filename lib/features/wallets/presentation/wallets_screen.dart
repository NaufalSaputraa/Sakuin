import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/thousands_separator_formatter.dart';
import '../../../core/widgets/error_state_card.dart';
import '../../../core/widgets/sakuin_index_notch.dart';
import '../../../core/widgets/sakuin_money_text.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/wallet_monogram_badge.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../domain/wallet_model.dart';
import '../providers/wallet_providers.dart';
import 'widgets/wallet_detail_sheet.dart';

class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  bool _physicalExpanded = true;
  bool _digitalExpanded = true;

  void _showAdjustBalanceDialog(BuildContext context, WalletModel wallet) {
    final controller = TextEditingController(
      text: RupiahFormatter.formatWithoutSymbol(wallet.balance),
    );
    const String selectedCurrency = 'IDR';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('wallets.adjust_balance_title'.tr(namedArgs: {'name': wallet.name})),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatefulBuilder(
              builder: (ctx, setDialogState) => TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                onChanged: (_) => setDialogState(() {}),
                decoration: InputDecoration(
                  prefixText: controller.text.isEmpty ? null : 'Rp ',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () async {
              final cleaned = controller.text.trim().replaceAll('.', '').replaceAll(',', '.');
              final newBal = double.tryParse(cleaned);
              if (newBal != null) {
                final repo = ref.read(walletRepositoryProvider);
                await repo.updateWallet(
                  wallet.copyWith(balance: newBal, currency: selectedCurrency),
                );
                ref.invalidate(allWalletsProvider);
                ref.invalidate(totalBalanceProvider);
              }
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    );
  }

  void _showAddWalletSheet(BuildContext context, int? digitalRootId) {
    final theme = Theme.of(context);
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    String selectedColor = '#3498DB';
    String selectedIcon = '📱';

    final ewalletPresets = [
      {'name': 'GoPay', 'color': '#00AED6', 'icon': '🟢'},
      {'name': 'OVO', 'color': '#9B59B6', 'icon': '🟣'},
      {'name': 'DANA', 'color': '#118EEA', 'icon': '🔵'},
      {'name': 'ShopeePay', 'color': '#E67E22', 'icon': '🟠'},
      {'name': 'LinkAja', 'color': '#E74C3C', 'icon': '🔴'},
    ];

    final List<String> colorList = [
      '#3498DB',
      '#9B59B6',
      '#1ABC9C',
      '#E67E22',
      '#E74C3C',
      '#2ECC71',
      '#00AED6',
      '#118EEA',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.2,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'wallets.add_new_title'.tr(),
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'wallets.quick_presets'.tr(),
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ewalletPresets.map((preset) {
                        final isChosen = nameController.text == preset['name'];
                        return ActionChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WalletMonogramBadge(
                                name: preset['name']!,
                                provider: preset['name']!.toLowerCase(),
                                size: 20,
                                borderRadius: 6,
                              ),
                              const SizedBox(width: 6),
                              Text(preset['name']!),
                            ],
                          ),
                          backgroundColor: isChosen
                              ? theme.colorScheme.primaryContainer
                              : null,
                          onPressed: () {
                            setSheetState(() {
                              nameController.text = preset['name']!;
                              selectedColor = preset['color']!;
                              selectedIcon = preset['icon']!;
                            });
                            HapticFeedback.selectionClick();
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        labelText: 'wallets.name_label'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: balanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        labelText: 'wallets.initial_balance_label'.tr(),
                        prefixText: balanceController.text.isEmpty ? null : 'Rp ',
                        hintText: balanceController.text.isEmpty ? '0' : null,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'wallets.pick_color'.tr(),
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: colorList.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final hex = colorList[idx];
                          final isSelected = hex == selectedColor;
                          final color = Color(
                            int.parse(hex.replaceAll('#', '0xFF')),
                          );
                          return GestureDetector(
                            onTap: () =>
                                setSheetState(() => selectedColor = hex),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: color,
                              child: isSelected
                                  ? Icon(
                                      Icons.check,
                                      color: theme.colorScheme.onPrimary,
                                      size: 16,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          final cleaned = balanceController.text
                              .trim()
                              .replaceAll('.', '')
                              .replaceAll(',', '.');
                          final bal = double.tryParse(cleaned) ?? 0.0;
                          if (name.isEmpty) return;

                          final provider = name.toLowerCase().replaceAll(
                            RegExp(r'\s+'),
                            '_',
                          );
                          final repo = ref.read(walletRepositoryProvider);

                          await repo.createWallet(
                            name: name,
                            walletType: 'digital',
                            parentId: digitalRootId,
                            provider: provider,
                            initialBalance: bal,
                            icon: selectedIcon,
                            color: selectedColor,
                            currency: 'IDR',
                          );

                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Text('wallets.save_wallet'.tr()),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showTransferSheet(BuildContext context, List<WalletModel> wallets) {
    final theme = Theme.of(context);
    if (wallets.length < 2) return;

    WalletModel sourceWallet = wallets.first;
    WalletModel targetWallet = wallets[1];
    final amountController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.2,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'wallets.transfer_title'.tr(),
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),

                  // From Wallet
                  Text('wallets.transfer_from'.tr(), style: theme.textTheme.titleSmall),
                  DropdownButton<int>(
                    value: sourceWallet.id,
                    isExpanded: true,
                    items: wallets.map((w) {
                      return DropdownMenuItem(
                        value: w.id,
                        child: Text(
                          '${w.name} (${RupiahFormatter.format(w.balance)})',
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setSheetState(() {
                        sourceWallet = wallets.firstWhere((w) => w.id == val);
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // To Wallet
                  Text('wallets.transfer_to'.tr(), style: theme.textTheme.titleSmall),
                  DropdownButton<int>(
                    value: targetWallet.id,
                    isExpanded: true,
                    items: wallets.map((w) {
                      return DropdownMenuItem(
                        value: w.id,
                        child: Text(
                          '${w.name} (${RupiahFormatter.format(w.balance)})',
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setSheetState(() {
                        targetWallet = wallets.firstWhere((w) => w.id == val);
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      labelText: 'wallets.transfer_amount'.tr(),
                      prefixText: amountController.text.isEmpty ? null : 'Rp ',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final cleaned = amountController.text.trim().replaceAll('.', '').replaceAll(',', '.');
                        final amount = double.tryParse(cleaned);
                        if (amount == null ||
                            amount <= 0 ||
                            sourceWallet.id == targetWallet.id) {
                          return;
                        }

                        final txRepo = ref.read(transactionRepositoryProvider);
                        await txRepo.createTransaction(
                          walletId: sourceWallet.id,
                          transferToWalletId: targetWallet.id,
                          amount: amount,
                          transactionType: TransactionType.transfer,
                          title: 'Transfer ${sourceWallet.name} -> ${targetWallet.name}',
                          sourceInput: 'manual',
                          currency: 'IDR',
                        );

                        ref.invalidate(allWalletsProvider);
                        ref.invalidate(totalBalanceProvider);
                        ref.invalidate(recentTransactionsProvider);
                        ref.invalidate(allTransactionsProvider);

                        await HapticFeedback.mediumImpact();
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('wallets.transfer_success'.tr())),
                          );
                        }
                      },
                      child: Text('wallets.send_transfer'.tr()),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteConfirmDialog(
    BuildContext context,
    WalletModel wallet,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('wallets.delete_title'.tr()),
        content: Text(
          'wallets.delete_message'.tr(namedArgs: {'name': wallet.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _deleteWallet(context, wallet);
    }
  }

  Future<void> _deleteWallet(BuildContext context, WalletModel wallet) async {
    final repo = ref.read(walletRepositoryProvider);
    final result = await repo.deleteWallet(wallet.id);
    if (!context.mounted) return;

    result.when(
      success: (_) {
        ref.invalidate(allWalletsProvider);
        ref.invalidate(digitalSubWalletsProvider);
        ref.invalidate(physicalWalletProvider);
        ref.invalidate(digitalRootWalletProvider);
        ref.invalidate(totalBalanceProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('wallets.deleted_snack'.tr(namedArgs: {'name': wallet.name}))),
        );
      },
      failure: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final totalBalance = ref.watch(totalBalanceProvider).asData?.value ?? 0.0;
    final physicalWalletAsync = ref.watch(physicalWalletProvider);
    final digitalRootAsync = ref.watch(digitalRootWalletProvider);
    final subWalletsAsync = ref.watch(digitalSubWalletsProvider);
    final allWalletsAsync = ref.watch(allWalletsProvider);

    final physicalBal =
        (physicalWalletAsync.asData?.value?.balance ?? 0.0).clamp(0.0, double.infinity);
    final digitalBal = (totalBalance - physicalBal).clamp(0.0, double.infinity);

    final sections = <Widget>[
      // 0. Net Worth & SakuinIndexNotch Header Card
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.borderHairline, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'home.total_balance'.tr(),
              style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 4),
            SakuinMoneyText(
              amount: totalBalance,
              fontSize: 26,
              displayFont: true,
              respectPrivacy: true,
            ),
            const SizedBox(height: 12),
            SakuinIndexNotch(
              physicalBalance: physicalBal,
              digitalBalance: digitalBal,
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),

      // 1. Collapsible Kas Fisik Section
      _CollapsibleGroupHeader(
        title: 'wallets.physical_title'.tr(),
        totalAmount: physicalBal,
        expanded: _physicalExpanded,
        onTap: () => setState(() => _physicalExpanded = !_physicalExpanded),
      ),
      if (_physicalExpanded) ...[
        const SizedBox(height: 8),
        physicalWalletAsync.when(
          data: (wallet) {
            if (wallet == null) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: WalletMonogramBadge(
                  name: wallet.name,
                  provider: wallet.provider,
                  isPhysical: true,
                ),
                title: Text(
                  wallet.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('wallets.physical_desc'.tr()),
                trailing: SakuinMoneyText(
                  amount: wallet.balance,
                  fontSize: 15,
                  respectPrivacy: true,
                ),
                onTap: () => WalletDetailSheet.show(
                  context,
                  wallet: wallet,
                  onAdjustBalance: () => _showAdjustBalanceDialog(context, wallet),
                ),
              ),
            );
          },
          loading: () =>
              const ShimmerLoadingSection(section: ShimmerSection.recentTransactions),
          error: (e, _) => const ErrorStateCard(),
        ),
      ],
      const SizedBox(height: 20),

      // 2. Collapsible Dompet Digital Section
      _CollapsibleGroupHeader(
        title: 'wallets.digital_root_title'.tr(),
        totalAmount: digitalBal,
        expanded: _digitalExpanded,
        onTap: () => setState(() => _digitalExpanded = !_digitalExpanded),
      ),
      if (_digitalExpanded) ...[
        const SizedBox(height: 8),
        digitalRootAsync.when(
          data: (rootWallet) {
            if (rootWallet == null) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: WalletMonogramBadge(
                  name: rootWallet.name,
                  provider: rootWallet.provider,
                ),
                title: Text(
                  rootWallet.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('wallets.digital_root_desc'.tr()),
                trailing: SakuinMoneyText(
                  amount: rootWallet.balance,
                  fontSize: 15,
                  respectPrivacy: true,
                ),
                onTap: () => WalletDetailSheet.show(
                  context,
                  wallet: rootWallet,
                  onAdjustBalance: () =>
                      _showAdjustBalanceDialog(context, rootWallet),
                ),
              ),
            );
          },
          loading: () =>
              const ShimmerLoadingSection(section: ShimmerSection.recentTransactions),
          error: (e, _) => const ErrorStateCard(),
        ),
        const SizedBox(height: 16),

        // 3. Sub-Wallets Section
        Text(
          'wallets.sub_wallets_title'.tr(),
          style: theme.textTheme.titleSmall?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 8),
        subWalletsAsync.when(
          data: (subWallets) {
            if (subWallets.isEmpty) {
              final root = digitalRootAsync.asData?.value;
              return Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                decoration: BoxDecoration(
                  color: colors.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.borderHairline, width: 1),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 36,
                      color: colors.accentPrimary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'wallets.no_sub_wallets'.tr(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showAddWalletSheet(context, root?.id),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text('wallets.add_sub_wallet'.tr()),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: subWallets.map((wallet) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: WalletMonogramBadge(
                      name: wallet.name,
                      provider: wallet.provider,
                    ),
                    title: Text(
                      wallet.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Provider: ${wallet.provider ?? "Custom"}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SakuinMoneyText(
                          amount: wallet.balance,
                          fontSize: 15,
                          respectPrivacy: true,
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          color: colors.expense,
                          tooltip: 'common.delete'.tr(),
                          onPressed: () =>
                              _showDeleteConfirmDialog(context, wallet),
                        ),
                      ],
                    ),
                    onTap: () => WalletDetailSheet.show(
                      context,
                      wallet: wallet,
                      onAdjustBalance: () =>
                          _showAdjustBalanceDialog(context, wallet),
                    ),
                  ),
                );
              }).toList(),
            );
          },
          loading: () =>
              const ShimmerLoadingSection(section: ShimmerSection.recentTransactions),
          error: (e, _) => const ErrorStateCard(),
        ),
      ],
      const SizedBox(height: 84),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('wallets.manage_title'.tr()),
        actions: [
          IconButton(
            icon: Icon(Icons.swap_horiz_rounded, color: colors.textPrimary),
            tooltip: 'wallets.transfer_title'.tr(),
            onPressed: () {
              final wallets = allWalletsAsync.asData?.value ?? [];
              _showTransferSheet(context, wallets);
            },
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: sections.length,
        itemBuilder: (context, index) => sections[index],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final root = digitalRootAsync.asData?.value;
          _showAddWalletSheet(context, root?.id);
        },
        icon: Icon(Icons.add_rounded, color: colors.accentOnPrimary),
        label: Text(
          'wallets.add_sub_wallet'.tr(),
          style: TextStyle(color: colors.accentOnPrimary),
        ),
        backgroundColor: colors.accentPrimary,
        foregroundColor: colors.accentOnPrimary,
      ),
    );
  }
}

class _CollapsibleGroupHeader extends StatelessWidget {
  final String title;
  final double totalAmount;
  final bool expanded;
  final VoidCallback onTap;

  const _CollapsibleGroupHeader({
    required this.title,
    required this.totalAmount,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            SakuinMoneyText(
              amount: totalAmount,
              fontSize: 13,
              color: colors.textSecondary,
              respectPrivacy: true,
            ),
            const SizedBox(width: 6),
            Icon(
              expanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              size: 20,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
