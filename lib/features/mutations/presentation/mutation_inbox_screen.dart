import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/error_state_card.dart';
import '../../../core/widgets/sakuin_money_text.dart';
import '../../../core/widgets/sakuin_state_views.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/wallet_monogram_badge.dart';
import '../../../services/notifications/mutation_notification_listener_service.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/presentation/quick_entry_sheet.dart';
import '../domain/pending_mutation_model.dart';
import '../providers/pending_mutation_providers.dart';

class MutationInboxScreen extends ConsumerWidget {
  const MutationInboxScreen({super.key});

  Future<void> _confirmDismissAll(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('mutations.clear_all'.tr()),
        content: Text('mutations.clear_all_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('mutations.clear_all'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(pendingMutationActionsProvider.notifier).dismissAll();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final pendingAsync = ref.watch(watchPendingMutationsProvider);
    final detectorState = ref.watch(mutationDetectorProvider);
    final items = pendingAsync.asData?.value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('mutations.title'.tr()),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => _confirmDismissAll(context, ref),
              style: TextButton.styleFrom(foregroundColor: colors.expense),
              child: Text('mutations.clear_all'.tr()),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!detectorState.isPermissionGranted)
              Container(
                margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.accentContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      color: colors.accentOnContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'mutations.enable_listener_banner'.tr(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.accentOnContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await ref
                            .read(mutationNotificationServiceProvider)
                            .openPermissionSettings();
                        await ref
                            .read(mutationDetectorProvider.notifier)
                            .checkPermission();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.accentPrimary,
                        foregroundColor: colors.accentOnPrimary,
                        minimumSize: const Size(72, 36),
                      ),
                      child: Text('mutations.enable_btn'.tr()),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: pendingAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: ShimmerLoadingSection(
                    section: ShimmerSection.recentTransactions,
                  ),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: ErrorStateCard(
                    onRetry: () =>
                        ref.invalidate(watchPendingMutationsProvider),
                  ),
                ),
                data: (mutations) {
                  if (mutations.isEmpty) {
                    return SakuinEmptyState(
                      icon: Icons.mark_email_read_outlined,
                      title: 'mutations.empty_title'.tr(),
                      subtitle: 'mutations.empty_desc'.tr(),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: mutations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _MutationTile(mutation: mutations[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MutationTile extends ConsumerWidget {
  final PendingMutationModel mutation;

  const _MutationTile({required this.mutation});

  String _formatReceivedAt(String locale) {
    try {
      return DateFormat('dd MMM, HH:mm', locale).format(mutation.receivedAt);
    } catch (_) {
      return DateFormat('dd MMM, HH:mm').format(mutation.receivedAt);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final isIncome = mutation.parsedType == TransactionType.income;
    final amountColor = isIncome ? colors.income : colors.expense;
    final localeCode = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    final timeStr = _formatReceivedAt(localeCode);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderHairline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WalletMonogramBadge(
                name: mutation.sourceTitle,
                provider: mutation.parsedWalletProvider,
                size: 34,
                borderRadius: 9,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mutation.sourceTitle.isNotEmpty
                          ? mutation.sourceTitle
                          : mutation.packageName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.accentPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      timeStr,
                      style: SakuinTypography.microIndex(colors.textMuted),
                    ),
                  ],
                ),
              ),
              if (mutation.parsedAmount != null)
                SakuinMoneyText(
                  amount: mutation.parsedAmount!,
                  signPrefix: isIncome ? '+' : '-',
                  color: amountColor,
                  symbolColor: amountColor.withValues(alpha: 0.78),
                  fontSize: 14,
                  respectPrivacy: false,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            mutation.parsedTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            mutation.rawText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(pendingMutationActionsProvider.notifier)
                        .dismiss(mutation.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('mutations.dismissed_snack'.tr()),
                        ),
                      );
                    }
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                  ),
                  child: Text('mutations.dismiss'.tr()),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await QuickEntrySheet.show(
                      context,
                      initialParsed: mutation.toParsedTransaction(),
                    );
                    await ref
                        .read(pendingMutationActionsProvider.notifier)
                        .markRecorded(mutation.id);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.accentPrimary,
                    side: BorderSide(color: colors.borderStrong),
                  ),
                  child: Text('mutations.edit_record'.tr()),
                ),
                FilledButton(
                  onPressed: mutation.parsedAmount == null
                      ? null
                      : () async {
                          final res = await ref
                              .read(pendingMutationActionsProvider.notifier)
                              .recordNow(mutation);
                          if (res.isSuccess) {
                            await HapticFeedback.mediumImpact();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('mutations.recorded_snack'.tr()),
                                ),
                              );
                            }
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.accentPrimary,
                    foregroundColor: colors.accentOnPrimary,
                  ),
                  child: Text('mutations.record_now'.tr()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
