import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../domain/category_model.dart';
import '../../budget/providers/budget_providers.dart';
import '../../../core/utils/currency_formatter.dart';
import 'widgets/category_budget_dialog.dart';
import '../providers/category_providers.dart';
import '../../../core/utils/result.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _emojiPickerList = [
    '🍔', '☕', '🍜', '🍕', '🚗', '🛵', '⛽', '🚆',
    '📱', '💡', '💧', '🏠', '🛒', '🛍️', '👔', '👠',
    '🎮', '🎬', '🎧', '✈️', '💊', '🏥', '🏋️', '📚',
    '💰', '💼', '📈', '💻', '🎁', '🎓', '👶', '🐾',
  ];

  final List<String> _colorPalette = [
    '#6B5CE7', '#E74C3C', '#2ECC71', '#3498DB',
    '#E67E22', '#9B59B6', '#1ABC9C', '#F1C40F',
    '#E84393', '#00CEC9', '#0984E3', '#6C5CE7',
  ];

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

  void _showAddCategorySheet(BuildContext context, {bool isIncome = false}) {
    final theme = Theme.of(context);
    final scaffoldContext = context;
    final nameController = TextEditingController();
    final nameIdController = TextEditingController();
    String selectedEmoji = isIncome ? '💰' : '🛒';
    String selectedColor = isIncome ? '#2ECC71' : '#6B5CE7';
    bool currentIsIncome = isIncome;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (ctx, ref, _) {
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
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'categories.add_title'.tr(),
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),

                    // Type Toggle (Pengeluaran vs Pemasukan)
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: false, label: Text('categories.tab_expense'.tr())),
                        ButtonSegment(value: true, label: Text('categories.tab_income'.tr())),
                      ],
                      selected: {currentIsIncome},
                      onSelectionChanged: (set) {
                        setSheetState(() {
                          currentIsIncome = set.first;
                          if (currentIsIncome) {
                            selectedEmoji = '💰';
                            selectedColor = '#2ECC71';
                          } else {
                            selectedEmoji = '🛒';
                            selectedColor = '#6B5CE7';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Selected Emoji Avatar Preview
                    Center(
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: Color(int.parse(selectedColor.replaceAll('#', '0xFF'))),
                        child: Text(selectedEmoji, style: const TextStyle(fontSize: 30)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Name Fields
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'categories.name_label'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameIdController,
                      decoration: InputDecoration(
                        labelText: 'categories.name_id_label'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Emoji Picker Grid
                    Text('categories.pick_icon'.tr(), style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 110,
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: _emojiPickerList.length,
                        itemBuilder: (context, idx) {
                          final emoji = _emojiPickerList[idx];
                          final isSelected = emoji == selectedEmoji;
                          return GestureDetector(
                            onTap: () => setSheetState(() => selectedEmoji = emoji),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary.withValues(alpha: 0.2)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: isSelected
                                    ? Border.all(color: theme.colorScheme.primary, width: 2)
                                    : null,
                              ),
                              child: Center(
                                child: Text(emoji, style: const TextStyle(fontSize: 20)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Color Palette Selector
                    Text('categories.pick_color'.tr(), style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _colorPalette.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final hex = _colorPalette[idx];
                          final isSelected = hex == selectedColor;
                          final color = Color(int.parse(hex.replaceAll('#', '0xFF')));
                          return GestureDetector(
                            onTap: () => setSheetState(() => selectedColor = hex),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: color,
                              child: isSelected
                                  ? Icon(Icons.check, color: theme.colorScheme.onPrimary, size: 16)
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                              SnackBar(
                                content: Text('categories.name_empty'.tr()),
                              ),
                            );
                            return;
                          }

                          final key = name.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
                          final repo = ref.read(categoryRepositoryProvider);

                          try {
                            final result = await repo.createCategory(
                              key: key,
                              name: name,
                              nameId: nameIdController.text.trim().isNotEmpty
                                  ? nameIdController.text.trim()
                                  : name,
                              icon: selectedEmoji,
                              color: selectedColor,
                              isIncome: currentIsIncome,
                            );

                            if (result case Failure(:final error)) {
                              if (scaffoldContext.mounted) {
                                ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'categories.save_error'.tr(namedArgs: {'error': error.message}),
                                    ),
                                  ),
                                );
                              }
                              return;
                            }

                            ref.invalidate(expenseCategoriesProvider);
                            ref.invalidate(incomeCategoriesProvider);
                            ref.invalidate(allCategoriesProvider);

                            if (scaffoldContext.mounted) {
                              Navigator.of(scaffoldContext).pop();
                              ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                                SnackBar(
                                  content: Text('categories.saved_snack'.tr(namedArgs: {'name': name})),
                                ),
                              );
                            }
                          } catch (e) {
                            if (scaffoldContext.mounted) {
                              ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                                SnackBar(
                                  content: Text('categories.generic_error'.tr(namedArgs: {'error': e.toString()})),
                                ),
                              );
                            }
                          }
                        },
                        child: Text('categories.save_category'.tr()),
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
   },
);
   }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenseCategoriesAsync = ref.watch(expenseCategoriesProvider);
    final incomeCategoriesAsync = ref.watch(incomeCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('categories.manage_title'.tr()),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'categories.tab_expense'.tr()),
            Tab(text: 'categories.tab_income'.tr()),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Expense Categories Tab
          expenseCategoriesAsync.when(
            data: (categories) => _CategoryList(
              categories: categories,
              onDelete: (cat) async {
                final repo = ref.read(categoryRepositoryProvider);
                final res = await repo.deleteCategory(cat.id);
                if (res.isSuccess) {
                  ref.invalidate(expenseCategoriesProvider);
                  ref.invalidate(incomeCategoriesProvider);
                  ref.invalidate(allCategoriesProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('categories.deleted_snack'.tr(namedArgs: {'name': cat.name}))),
                    );
                  }
                }
              },
            ),
            loading: () => const ShimmerLoadingSection(section: ShimmerSection.categoriesList),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),

          // Income Categories Tab
          incomeCategoriesAsync.when(
            data: (categories) => _CategoryList(
              categories: categories,
              onDelete: (cat) async {
                final repo = ref.read(categoryRepositoryProvider);
                final res = await repo.deleteCategory(cat.id);
                if (res.isSuccess) {
                  ref.invalidate(expenseCategoriesProvider);
                  ref.invalidate(incomeCategoriesProvider);
                  ref.invalidate(allCategoriesProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('categories.deleted_snack'.tr(namedArgs: {'name': cat.name}))),
                    );
                  }
                }
              },
            ),
            loading: () => const ShimmerLoadingSection(section: ShimmerSection.categoriesList),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showAddCategorySheet(context, isIncome: _tabController.index == 1);
        },
        icon: Icon(Icons.add_rounded, color: theme.colorScheme.onPrimary),
        label: Text(
          'categories.new_category'.tr(),
          style: TextStyle(color: theme.colorScheme.onPrimary),
        ),
      ),
    );
  }
}

class _CategoryList extends ConsumerWidget {
  final List<CategoryModel> categories;
  final Function(CategoryModel) onDelete;

  const _CategoryList({required this.categories, required this.onDelete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    if (categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.category_outlined,
                size: 48,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
              ),
              const SizedBox(height: 12),
              Text(
                'categories.empty'.tr(),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final cat = categories[index];
        final color = Color(int.parse(cat.color.replaceAll('#', '0xFF')));
        final localeCode = context.locale.languageCode;
        final primaryName = cat.localizedName(localeCode);
        final secondaryName = localeCode == 'id'
            ? (cat.name != primaryName ? cat.name : null)
            : (cat.nameId != null && cat.nameId != primaryName ? cat.nameId : null);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Text(cat.icon, style: const TextStyle(fontSize: 18)),
          ),
          title: Text(primaryName, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Builder(
            builder: (ctx) {
              final budgetMap = ref.watch(categoryBudgetsMapProvider);
              final spendingMap = ref.watch(currentMonthCategorySpendingProvider);
              final budget = budgetMap[cat.id];
              final spent = spendingMap[cat.id] ?? 0.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (secondaryName != null)
                    Text(secondaryName, style: theme.textTheme.bodySmall),
                  if (!cat.isIncome) ...[
                    const SizedBox(height: 4),
                    if (budget != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: budget.amount > 0 ? (spent / budget.amount).clamp(0.0, 1.0) : 0.0,
                                minHeight: 4,
                                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  spent > budget.amount ? theme.colorScheme.error : color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${RupiahFormatter.format(spent)} / ${RupiahFormatter.format(budget.amount)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: spent > budget.amount ? theme.colorScheme.error : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Text(
                        'category_budget.no_budget'.tr(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!cat.isIncome)
                IconButton(
                  tooltip: 'category_budget.set_budget'.tr(),
                  icon: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: ref.watch(categoryBudgetsMapProvider).containsKey(cat.id)
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    size: 20,
                  ),
                  onPressed: () {
                    final budget = ref.read(categoryBudgetsMapProvider)[cat.id];
                    CategoryBudgetDialog.show(context, category: cat, currentBudget: budget);
                  },
                ),
              if (cat.isDefault)
                Chip(
                  label: Text('categories.default_badge'.tr(), style: const TextStyle(fontSize: 11)),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                )
              else
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error, size: 20),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text('categories.delete_title'.tr()),
                        content: Text('categories.delete_message'.tr(namedArgs: {'name': cat.name})),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: Text('common.cancel'.tr()),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              onDelete(cat);
                            },
                            child: Text('common.delete'.tr()),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
        );
      },
    );
  }
}
