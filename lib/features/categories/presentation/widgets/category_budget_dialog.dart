import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/thousands_separator_formatter.dart';
import '../../../budget/domain/budget_model.dart';
import '../../../budget/providers/budget_providers.dart';
import '../../domain/category_model.dart';

class CategoryBudgetDialog extends ConsumerStatefulWidget {
  final CategoryModel category;
  final BudgetModel? currentBudget;

  const CategoryBudgetDialog({
    super.key,
    required this.category,
    this.currentBudget,
  });

  static Future<void> show(
    BuildContext context, {
    required CategoryModel category,
    BudgetModel? currentBudget,
  }) {
    return showDialog(
      context: context,
      builder: (context) => CategoryBudgetDialog(
        category: category,
        currentBudget: currentBudget,
      ),
    );
  }

  @override
  ConsumerState<CategoryBudgetDialog> createState() => _CategoryBudgetDialogState();
}

class _CategoryBudgetDialogState extends ConsumerState<CategoryBudgetDialog> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final initial = widget.currentBudget?.amount;
    _amountController = TextEditingController(
      text: initial != null && initial > 0
          ? RupiahFormatter.formatWithoutSymbol(initial)
          : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setPreset(double val) {
    _amountController.text = RupiahFormatter.formatWithoutSymbol(val);
    setState(() {});
  }

  Future<void> _save() async {
    final raw = _amountController.text.replaceAll('.', '').replaceAll(',', '');
    final amount = double.tryParse(raw);
    if (amount == null || amount <= 0) return;

    final repo = ref.read(budgetRepositoryProvider);
    if (widget.currentBudget != null) {
      await repo.updateBudget(widget.currentBudget!.copyWith(amount: amount));
    } else {
      await repo.createBudget(
        name: '${widget.category.name} Budget',
        budgetType: BudgetType.limit,
        amount: amount,
        categoryId: widget.category.id,
        period: 'monthly',
      );
    }

    ref.invalidate(activeBudgetsProvider);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    if (widget.currentBudget == null) return;
    final repo = ref.read(budgetRepositoryProvider);
    await repo.deleteBudget(widget.currentBudget!.id);
    ref.invalidate(activeBudgetsProvider);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasBudget = widget.currentBudget != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(int.parse(widget.category.color.replaceAll('#', '0xFF')))
                  .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(widget.category.icon, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasBudget
                      ? 'category_budget.edit_budget'.tr()
                      : 'category_budget.set_budget'.tr(),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.category.name,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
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
              'category_budget.budget_label'.tr(namedArgs: {'category': widget.category.name}),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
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
                hintText: 'Contoh: 1.000.000',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Rp 500.000'),
                  onPressed: () => _setPreset(500000),
                ),
                ActionChip(
                  label: const Text('Rp 1.000.000'),
                  onPressed: () => _setPreset(1000000),
                ),
                ActionChip(
                  label: const Text('Rp 2.000.000'),
                  onPressed: () => _setPreset(2000000),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (hasBudget)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            onPressed: _delete,
            child: Text('category_budget.delete_budget'.tr()),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.tr()),
        ),
        FilledButton(
          onPressed: _amountController.text.isNotEmpty ? _save : null,
          child: Text('common.save'.tr()),
        ),
      ],
    );
  }
}

