import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/providers/transaction_providers.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/providers/wallet_providers.dart';
import '../../domain/debt_model.dart';
import '../../providers/debt_providers.dart';

class DebtPaymentSheet extends ConsumerStatefulWidget {
  final DebtModel debt;

  const DebtPaymentSheet({super.key, required this.debt});

  static Future<void> show(BuildContext context, {required DebtModel debt}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DebtPaymentSheet(debt: debt),
    );
  }

  @override
  ConsumerState<DebtPaymentSheet> createState() => _DebtPaymentSheetState();
}

class _DebtPaymentSheetState extends ConsumerState<DebtPaymentSheet> {
  final TextEditingController _amountController = TextEditingController();
  bool _syncToWallet = true;
  int? _walletId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _walletId = widget.debt.walletId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submitPayment() async {
    final cleaned = _amountController.text.replaceAll('.', '').trim();
    final amount = double.tryParse(cleaned) ?? 0.0;
    if (amount <= 0) return;

    setState(() => _isSaving = true);
    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final effectiveWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final doSync = _syncToWallet && effectiveWalletId != null;

    await ref.read(debtNotifierProvider.notifier).recordPayment(
          debtId: widget.debt.id,
          amount: amount,
          walletId: effectiveWalletId,
          syncedToWallet: doSync,
        );

    if (doSync) {
      await ref.read(transactionActionsProvider.notifier).createTransaction(
            walletId: effectiveWalletId,
            amount: amount,
            transactionType: widget.debt.debtType == DebtType.payable
                ? TransactionType.expense
                : TransactionType.income,
            title: '${widget.debt.debtType == DebtType.payable ? 'debts.pay_now'.tr() : 'debts.receive_now'.tr()}: ${widget.debt.personName}',
            sourceInput: 'debt_payment',
          );
    }

    await HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('debts.payment_saved_snack'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wallets = ref.watch(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final activeWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final paymentsAsync = ref.watch(watchDebtPaymentsProvider(widget.debt.id));
    final localeCode = context.locale.languageCode;
    final remaining = widget.debt.remainingAmount;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.debt.personName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'debts.paid_of'.tr(namedArgs: {
                'paid': RupiahFormatter.format(widget.debt.paidAmount),
                'total': RupiahFormatter.format(widget.debt.totalAmount),
              }),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 14),
            if (!widget.debt.isSettled) ...[
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'debts.payment_amount'.tr(),
                  prefixText: _amountController.text.isEmpty ? null : 'Rp ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ActionChip(
                label: Text(
                  '${'debts.pay_full'.tr()} (${RupiahFormatter.format(remaining)})',
                ),
                onPressed: () {
                  setState(() {
                    _amountController.text =
                        RupiahFormatter.formatWithoutSymbol(remaining);
                  });
                },
              ),
              if (wallets.isNotEmpty) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'debts.sync_wallet'.tr(),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text('debts.sync_wallet_pay_desc'.tr()),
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
                    ),
                    items: wallets
                        .map((w) => DropdownMenuItem(
                              value: w.id,
                              child: Text('${w.icon ?? '💳'} ${w.name}'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _walletId = v),
                  ),
                ],
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submitPayment,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    widget.debt.debtType == DebtType.payable
                        ? 'debts.pay_now'.tr()
                        : 'debts.receive_now'.tr(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Text(
              'debts.payment_history'.tr(),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            paymentsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
              data: (payments) {
                if (payments.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'debts.no_payments'.tr(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  );
                }
                return Column(
                  children: payments.map((p) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.check_circle_outline_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        RupiahFormatter.format(p.amount),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        DateFormat('dd MMM yyyy, HH:mm', localeCode).format(p.paidAt),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
