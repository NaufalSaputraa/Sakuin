import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/providers/wallet_providers.dart';
import '../../domain/goal_model.dart';

enum FundActionType { add, withdraw }

class FundActionResult {
  final double amount;
  final bool syncToWallet;
  final int? walletId;

  const FundActionResult({
    required this.amount,
    required this.syncToWallet,
    this.walletId,
  });
}

class AddFundsDialog extends ConsumerStatefulWidget {
  final GoalModel goal;
  final FundActionType actionType;

  const AddFundsDialog({
    super.key,
    required this.goal,
    this.actionType = FundActionType.add,
  });

  static Future<FundActionResult?> show(
    BuildContext context, {
    required GoalModel goal,
    FundActionType actionType = FundActionType.add,
  }) {
    return showDialog<FundActionResult>(
      context: context,
      builder: (context) => AddFundsDialog(
        goal: goal,
        actionType: actionType,
      ),
    );
  }

  @override
  ConsumerState<AddFundsDialog> createState() => _AddFundsDialogState();
}

class _AddFundsDialogState extends ConsumerState<AddFundsDialog> {
  final TextEditingController _amountController = TextEditingController();
  bool _syncToWallet = false;
  int? _selectedWalletId;

  @override
  void initState() {
    super.initState();
    _selectedWalletId = widget.goal.walletId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setAmount(double amount) {
    _amountController.text = RupiahFormatter.formatWithoutSymbol(amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAdd = widget.actionType == FundActionType.add;
    final wallets = ref.watch(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final activeWalletId = _selectedWalletId ?? (wallets.isNotEmpty ? wallets.first.id : null);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Text(widget.goal.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isAdd ? 'goals.add_funds'.tr() : 'goals.withdraw_funds'.tr(),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.goal.name,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              autofocus: true,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixText: _amountController.text.isEmpty ? null : 'Rp ',
                hintText: '0',
                labelText: isAdd
                    ? 'goals.amount_to_add'.tr()
                    : 'goals.amount_to_withdraw'.tr(),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _QuickChip(label: '+Rp 50.000', onTap: () => _setAmount(50000)),
                _QuickChip(label: '+Rp 100.000', onTap: () => _setAmount(100000)),
                _QuickChip(label: '+Rp 500.000', onTap: () => _setAmount(500000)),
                _QuickChip(label: '+Rp 1.000.000', onTap: () => _setAmount(1000000)),
              ],
            ),
            if (wallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'goals.sync_wallet_toggle'.tr(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'goals.sync_wallet_desc'.tr(),
                  style: theme.textTheme.bodySmall,
                ),
                value: _syncToWallet,
                onChanged: (v) => setState(() => _syncToWallet = v),
              ),
              if (_syncToWallet) ...[
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  initialValue: activeWalletId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'goals.select_wallet'.tr(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: wallets
                      .map((w) => DropdownMenuItem(
                            value: w.id,
                            child: Text('${w.icon ?? '💳'} ${w.name}'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedWalletId = v),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.tr()),
        ),
        FilledButton(
          onPressed: () {
            final raw = _amountController.text.replaceAll('.', '').trim();
            final val = double.tryParse(raw);
            if (val != null && val > 0) {
              Navigator.of(context).pop(
                FundActionResult(
                  amount: val,
                  syncToWallet: _syncToWallet && activeWalletId != null,
                  walletId: activeWalletId,
                ),
              );
            }
          },
          child: Text('common.save'.tr()),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
