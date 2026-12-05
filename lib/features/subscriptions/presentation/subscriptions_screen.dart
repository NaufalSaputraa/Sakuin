import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/error_state_card.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/domain/wallet_model.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../domain/subscription_model.dart';
import '../providers/subscription_providers.dart';
import 'widgets/subscription_form_sheet.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final detectedAsync = ref.watch(detectedSubscriptionsProvider);
    final savedAsync = ref.watch(watchSubscriptionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('subscription.list.title'.tr()),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(subscriptionsNotifierProvider.notifier).detectAndSave(),
            tooltip: 'subscription.refresh_tooltip'.tr(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => SubscriptionFormSheet.show(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('subscription.add_manual'.tr()),
      ),
      body: detectedAsync.when(
        data: (detected) {
          return savedAsync.when(
            data: (saved) {
              final savedKeys = saved.map((s) => s.normalizedKey).toSet();
              final newDetected = detected.where((d) => !savedKeys.contains(d.normalizedKey)).toList();
              final allSubscriptions = [...saved, ...newDetected.map((d) => SubscriptionModel(
                id: 0,
                merchant: d.merchant,
                normalizedKey: d.normalizedKey,
                amount: d.amount,
                period: d.period,
                categoryId: d.categoryId,
                firstSeen: d.firstSeen,
                lastSeen: d.lastSeen,
                occurrenceCount: d.occurrenceCount,
                confidence: d.confidence,
                isActive: true,
                isConfirmed: false,
                createdAt: DateTime.now(),
              ))];

              if (allSubscriptions.isEmpty) {
                return _buildEmptyState(context, theme);
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                itemCount: allSubscriptions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final sub = allSubscriptions[index];
                  final isDetected = sub.id == 0;
                  return _buildSubscriptionCard(context, theme, ref, sub, isDetected);
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: ErrorStateCard(),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: ErrorStateCard(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.subscriptions_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'subscription.empty'.tr(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'subscription.empty_description'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscriptionCard(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    SubscriptionModel sub,
    bool isDetected,
  ) {
    final confidencePercent = (sub.confidence * 100).round();
    final nextChargeFormat = DateFormat('dd MMM yyyy', context.locale.languageCode);
    final periodLabel = switch (sub.period) {
      'weekly' => 'subscription.period_weekly'.tr(),
      'yearly' => 'subscription.period_yearly'.tr(),
      _ => 'subscription.period_monthly'.tr(),
    };

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isDetected
            ? null
            : () => SubscriptionFormSheet.show(context, subscription: sub),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.merchant,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                periodLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getConfidenceColor(confidencePercent, theme).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${'subscription.confidence'.tr()}: $confidencePercent%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _getConfidenceColor(confidencePercent, theme),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Text(
                    RupiahFormatter.format(sub.amount),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${'subscription.nextCharge'.tr()}: ${nextChargeFormat.format(sub.nextChargeEstimate)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const Spacer(),
                  if (isDetected) ...[
                    TextButton.icon(
                      onPressed: () async {
                        final notifier = ref.read(subscriptionsNotifierProvider.notifier);
                        final model = SubscriptionModel(
                          id: 0,
                          merchant: sub.merchant,
                          normalizedKey: sub.normalizedKey,
                          amount: sub.amount,
                          period: sub.period,
                          categoryId: sub.categoryId,
                          firstSeen: sub.firstSeen,
                          lastSeen: sub.lastSeen,
                          occurrenceCount: sub.occurrenceCount,
                          confidence: sub.confidence,
                          isActive: true,
                          isConfirmed: true,
                          createdAt: DateTime.now(),
                        );
                        final repo = ref.read(subscriptionRepositoryProvider);
                        await repo.upsert(model);
                        await notifier.detectAndSave();
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text('subscription.confirm'.tr()),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await ref
                            .read(subscriptionsNotifierProvider.notifier)
                            .ignoreDetectedSubscription(sub);
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text('subscription.ignore'.tr()),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ] else if (!sub.isConfirmed) ...[
                    TextButton.icon(
                      onPressed: () => ref.read(subscriptionsNotifierProvider.notifier).confirmSubscription(sub.id),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text('subscription.confirm'.tr()),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _showIgnoreDialog(context, ref, sub),
                      icon: const Icon(Icons.block_rounded, size: 18),
                      label: Text('subscription.ignore'.tr()),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ] else if (!sub.isActive) ...[
                    TextButton.icon(
                      onPressed: () => ref
                          .read(subscriptionsNotifierProvider.notifier)
                          .restoreSubscription(sub.id),
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: Text('subscription.restore'.tr()),
                    ),
                  ] else ...[
                    FilledButton.tonalIcon(
                      onPressed: () => _markAsPaid(context, ref, sub),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                      label: Text('subscription.mark_paid'.tr()),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }

  Future<void> _markAsPaid(
    BuildContext context,
    WidgetRef ref,
    SubscriptionModel sub,
  ) async {
    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    if (wallets.isEmpty) return;

    int? selectedWalletId = wallets.first.id;
    if (wallets.length > 1) {
      selectedWalletId = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text('subscription.choose_wallet_pay'.tr()),
          children: wallets.map((w) {
            return SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(w.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${w.icon ?? '💳'} ${w.name} (${RupiahFormatter.format(w.balance)})'),
              ),
            );
          }).toList(),
        ),
      );
      if (selectedWalletId == null) return;
    }

    await ref.read(transactionActionsProvider.notifier).createTransaction(
          walletId: selectedWalletId,
          categoryId: sub.categoryId,
          amount: sub.amount,
          transactionType: TransactionType.expense,
          title: sub.merchant,
          merchant: sub.merchant,
          sourceInput: 'subscription',
        );

    await ref.read(subscriptionsNotifierProvider.notifier).updateSubscription(
          sub.copyWith(
            lastSeen: DateTime.now(),
            occurrenceCount: sub.occurrenceCount + 1,
          ),
        );

    await HapticFeedback.mediumImpact();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'subscription.marked_paid_snack'.tr(namedArgs: {'merchant': sub.merchant}),
          ),
        ),
      );
    }
  }

  Color _getConfidenceColor(int percent, ThemeData theme) {
    if (percent >= 80) return theme.colorScheme.tertiary;
    if (percent >= 60) return theme.colorScheme.secondary;
    return theme.colorScheme.error;
  }

  void _showIgnoreDialog(BuildContext context, WidgetRef ref, SubscriptionModel sub) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('subscription.ignore_confirm_title'.tr()),
        content: Text('subscription.ignore_confirm_message'.tr(namedArgs: {'merchant': sub.merchant})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () {
              ref.read(subscriptionsNotifierProvider.notifier).ignoreSubscription(sub.id);
              Navigator.of(ctx).pop();
            },
            style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
            child: Text('subscription.ignore'.tr()),
          ),
        ],
      ),
    );
  }
}