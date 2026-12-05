import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../features/goals/providers/goal_providers.dart';
import '../../../../features/goals/presentation/widgets/goal_card.dart';
import '../../../../features/goals/presentation/widgets/goal_form_sheet.dart';
import '../../../../features/goals/presentation/widgets/add_funds_dialog.dart';
import '../../../../features/goals/presentation/widgets/goal_celebration_dialog.dart';
import '../../../../features/transactions/domain/transaction_model.dart';
import '../../../../features/transactions/providers/transaction_providers.dart';

class GoalsSection extends ConsumerWidget {
  const GoalsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final goalsAsync = ref.watch(watchGoalsProvider);

    return goalsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (goals) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 18,
                      color: colors.accentPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'goals.title'.tr(),
                      style: theme.textTheme.titleLarge,
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => context.push('/goals'),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.accentPrimary,
                  ),
                  child: Text(
                    goals.isEmpty ? 'goals.add_goal'.tr() : 'home.view_all'.tr(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (goals.isEmpty)
              _buildEmptyBanner(context, theme, colors)
            else
              Column(
                children: goals.take(3).map((goal) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GoalCard(
                      goal: goal,
                      onTap: () => GoalFormSheet.show(context, goal: goal),
                      onAddFunds: () async {
                        final res = await AddFundsDialog.show(
                          context,
                          goal: goal,
                          actionType: FundActionType.add,
                        );
                        if (res != null) {
                          final wasCompleted = goal.isCompleted || goal.progress >= 1.0;
                          await ref.read(goalNotifierProvider.notifier).addFunds(
                                goalId: goal.id,
                                amount: res.amount,
                              );
                          if (res.syncToWallet && res.walletId != null) {
                            await ref.read(transactionActionsProvider.notifier).createTransaction(
                                  walletId: res.walletId!,
                                  amount: res.amount,
                                  transactionType: TransactionType.expense,
                                  title: '${goal.icon} ${goal.name}',
                                  sourceInput: 'goal_sync',
                                );
                          }
                          final updated = goal.copyWith(
                            currentAmount: goal.currentAmount + res.amount,
                          );
                          final isNowCompleted = (goal.currentAmount + res.amount) >= goal.targetAmount;
                          if (context.mounted) {
                            if (!wasCompleted && isNowCompleted) {
                              await GoalCelebrationDialog.show(context, updated);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('goals.funds_added'.tr()),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        }
                      },
                      onWithdraw: () async {
                        final res = await AddFundsDialog.show(
                          context,
                          goal: goal,
                          actionType: FundActionType.withdraw,
                        );
                        if (res != null) {
                          await ref.read(goalNotifierProvider.notifier).withdrawFunds(
                                goalId: goal.id,
                                amount: res.amount,
                              );
                          if (res.syncToWallet && res.walletId != null) {
                            await ref.read(transactionActionsProvider.notifier).createTransaction(
                                  walletId: res.walletId!,
                                  amount: res.amount,
                                  transactionType: TransactionType.income,
                                  title: '${goal.icon} ${goal.name}',
                                  sourceInput: 'goal_sync',
                                );
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('goals.funds_withdrawn'.tr()),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyBanner(
    BuildContext context,
    ThemeData theme,
    SakuinThemeColors colors,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderHairline, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.accentContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.savings_outlined,
              size: 22,
              color: colors.accentOnContainer,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'goals.empty_title'.tr(),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'goals.empty_desc'.tr(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            icon: const Icon(Icons.add_rounded),
            style: IconButton.styleFrom(
              backgroundColor: colors.accentContainer,
              foregroundColor: colors.accentOnContainer,
            ),
            onPressed: () => GoalFormSheet.show(context),
            tooltip: 'goals.add_goal'.tr(),
          ),
        ],
      ),
    );
  }
}
