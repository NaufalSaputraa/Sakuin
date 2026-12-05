import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../../services/notifications/notification_service.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/providers/transaction_providers.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/providers/wallet_providers.dart';
import '../../domain/debt_model.dart';
import '../../providers/debt_providers.dart';

class DebtFormSheet extends ConsumerStatefulWidget {
  final DebtModel? debt;
  final DebtType initialType;

  const DebtFormSheet({
    super.key,
    this.debt,
    this.initialType = DebtType.payable,
  });

  static Future<void> show(
    BuildContext context, {
    DebtModel? debt,
    DebtType initialType = DebtType.payable,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DebtFormSheet(debt: debt, initialType: initialType),
    );
  }

  @override
  ConsumerState<DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends ConsumerState<DebtFormSheet> {
  late TextEditingController _personController;
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late DebtType _type;
  DateTime? _dueDate;
  bool _syncToWallet = false;
  int? _walletId;
  bool _isSaving = false;

  bool get _isEdit => widget.debt != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.debt;
    _personController = TextEditingController(text: existing?.personName ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? RupiahFormatter.formatWithoutSymbol(existing.totalAmount)
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _type = existing?.debtType ?? widget.initialType;
    _dueDate = existing?.dueDate;
    _walletId = existing?.walletId;
  }

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    final person = _personController.text.trim();
    final cleaned = _amountController.text.replaceAll('.', '').trim();
    final amount = double.tryParse(cleaned) ?? 0.0;
    if (person.isEmpty || amount <= 0) return;

    setState(() => _isSaving = true);
    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final effectiveWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final note = _noteController.text.trim();
    final now = DateTime.now();

    final notifier = ref.read(debtNotifierProvider.notifier);
    int debtId;

    if (_isEdit) {
      final existing = widget.debt!;
      debtId = existing.id;
      await notifier.updateDebt(
        existing.copyWith(
          personName: person,
          debtType: _type,
          totalAmount: amount,
          walletId: effectiveWalletId,
          note: note.isEmpty ? null : note,
          dueDate: _dueDate,
          clearDueDate: _dueDate == null,
          isSettled: existing.paidAmount >= amount,
        ),
      );
    } else {
      debtId = await notifier.createDebt(
        DebtModel(
          id: 0,
          personName: person,
          debtType: _type,
          totalAmount: amount,
          paidAmount: 0.0,
          walletId: effectiveWalletId,
          note: note.isEmpty ? null : note,
          dueDate: _dueDate,
          isSettled: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      if (_syncToWallet && effectiveWalletId != null) {
        await ref.read(transactionActionsProvider.notifier).createTransaction(
              walletId: effectiveWalletId,
              amount: amount,
              transactionType: _type == DebtType.payable
                  ? TransactionType.income
                  : TransactionType.expense,
              title: _type == DebtType.payable
                  ? '${'debts.tab_payable'.tr()}: $person'
                  : '${'debts.tab_receivable'.tr()}: $person',
              description: note.isEmpty ? null : note,
              sourceInput: 'debt_sync',
            );
      }
    }

    if (_dueDate != null && mounted) {
      await ref.read(notificationServiceProvider).scheduleDebtReminder(
            debtId: debtId,
            personName: person,
            remainingAmount: amount - (widget.debt?.paidAmount ?? 0.0),
            dueDate: _dueDate!,
            isReceivable: _type == DebtType.receivable,
            localeCode: context.locale.languageCode,
          );
    }

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('debts.saved_snack'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wallets = ref.watch(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final activeWalletId = _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final localeCode = context.locale.languageCode;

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
              _isEdit ? 'debts.edit_debt'.tr() : 'debts.add_debt'.tr(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            SegmentedButton<DebtType>(
              segments: [
                ButtonSegment(
                  value: DebtType.payable,
                  label: Text('debts.tab_payable'.tr()),
                ),
                ButtonSegment(
                  value: DebtType.receivable,
                  label: Text('debts.tab_receivable'.tr()),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _personController,
              decoration: InputDecoration(
                labelText: 'debts.person_name'.tr(),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'debts.amount_label'.tr(),
                prefixText: _amountController.text.isEmpty ? null : 'Rp ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'debts.note_label'.tr(),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_rounded),
              title: Text('debts.due_date'.tr()),
              subtitle: Text(
                _dueDate != null
                    ? DateFormat('dd MMM yyyy', localeCode).format(_dueDate!)
                    : 'debts.no_due_date'.tr(),
              ),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _pickDueDate,
            ),
            if (!_isEdit && wallets.isNotEmpty) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'debts.sync_wallet'.tr(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('debts.sync_wallet_create_desc'.tr()),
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
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text('common.save'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
