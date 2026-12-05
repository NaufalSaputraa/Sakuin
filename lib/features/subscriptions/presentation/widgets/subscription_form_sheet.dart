import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../categories/domain/category_model.dart';
import '../../../categories/providers/category_providers.dart';
import '../../domain/subscription_model.dart';
import '../../providers/subscription_providers.dart';

class SubscriptionFormSheet extends ConsumerStatefulWidget {
  final SubscriptionModel? subscription;

  const SubscriptionFormSheet({super.key, this.subscription});

  static Future<void> show(
    BuildContext context, {
    SubscriptionModel? subscription,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SubscriptionFormSheet(subscription: subscription),
    );
  }

  @override
  ConsumerState<SubscriptionFormSheet> createState() =>
      _SubscriptionFormSheetState();
}

class _SubscriptionFormSheetState extends ConsumerState<SubscriptionFormSheet> {
  late TextEditingController _merchantController;
  late TextEditingController _amountController;
  late String _period;
  late DateTime _lastPaidDate;
  int? _categoryId;
  bool _isSaving = false;

  bool get _isEdit => widget.subscription != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.subscription;
    _merchantController = TextEditingController(text: existing?.merchant ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? RupiahFormatter.formatWithoutSymbol(existing.amount)
          : '',
    );
    _period = existing?.period ?? 'monthly';
    _lastPaidDate = existing?.lastSeen ?? DateTime.now();
    _categoryId = existing?.categoryId;
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastPaidDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() => _lastPaidDate = picked);
    }
  }

  Future<void> _save() async {
    final merchant = _merchantController.text.trim();
    final cleaned = _amountController.text.replaceAll('.', '').trim();
    final amount = double.tryParse(cleaned) ?? 0.0;
    if (merchant.isEmpty || amount <= 0) return;

    setState(() => _isSaving = true);
    final notifier = ref.read(subscriptionsNotifierProvider.notifier);

    if (_isEdit) {
      await notifier.updateSubscription(
        widget.subscription!.copyWith(
          merchant: merchant,
          amount: amount,
          period: _period,
          lastSeen: _lastPaidDate,
          categoryId: _categoryId,
        ),
      );
    } else {
      await notifier.createManualSubscription(
        merchant: merchant,
        amount: amount,
        period: _period,
        lastPaidDate: _lastPaidDate,
        categoryId: _categoryId,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('subscription.saved_snack'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories =
        ref.watch(expenseCategoriesProvider).asData?.value ?? <CategoryModel>[];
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
              _isEdit
                  ? 'subscription.edit_manual'.tr()
                  : 'subscription.add_manual'.tr(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _merchantController,
              decoration: InputDecoration(
                labelText: 'subscription.merchant_label'.tr(),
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
                labelText: 'subscription.amount_label'.tr(),
                prefixText: _amountController.text.isEmpty ? null : 'Rp ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('subscription.period_label'.tr(),
                style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'weekly',
                  label: Text('subscription.period_weekly'.tr()),
                ),
                ButtonSegment(
                  value: 'monthly',
                  label: Text('subscription.period_monthly'.tr()),
                ),
                ButtonSegment(
                  value: 'yearly',
                  label: Text('subscription.period_yearly'.tr()),
                ),
              ],
              selected: {_period},
              onSelectionChanged: (s) => setState(() => _period = s.first),
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_rounded),
              title: Text('subscription.last_paid_date'.tr()),
              subtitle: Text(
                DateFormat('dd MMM yyyy', localeCode).format(_lastPaidDate),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _pickDate,
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'input.category'.tr(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text('tx_search.all_categories'.tr()),
                  ),
                  ...categories.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text('${c.icon} ${c.localizedName(localeCode)}'),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ],
            const SizedBox(height: 20),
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
