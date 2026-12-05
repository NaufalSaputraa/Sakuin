import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/ml/parsed_transaction.dart';
import '../../../categories/domain/category_model.dart';
import '../../../wallets/domain/wallet_model.dart';

class ChatBatchPreviewCard extends StatelessWidget {
  final List<ParsedTransaction> items;
  final List<WalletModel> wallets;
  final List<CategoryModel> categories;
  final String localeCode;
  final bool isSaving;
  final VoidCallback onSaveAll;
  final VoidCallback onCancel;
  final ValueChanged<int> onEditItem;

  const ChatBatchPreviewCard({
    super.key,
    required this.items,
    this.wallets = const [],
    this.categories = const [],
    this.localeCode = 'id',
    required this.isSaving,
    required this.onSaveAll,
    required this.onCancel,
    required this.onEditItem,
  });

  String _resolveWalletLabel(String? provider) {
    if (provider == null || provider.trim().isEmpty) return '';
    final target = provider.trim().toLowerCase();
    if (target == 'physical') {
      return wallets.where((w) => w.isPhysical).firstOrNull?.name ??
          'wallets.physical'.tr();
    }
    if (target == 'digital') {
      return wallets
              .where((w) => w.walletType == 'digital' && w.parentId == null)
              .firstOrNull
              ?.name ??
          'wallets.digital'.tr();
    }
    final match = wallets
        .where((w) =>
            w.provider?.toLowerCase() == target ||
            w.name.toLowerCase() == target)
        .firstOrNull;
    if (match != null) return match.name;
    return target[0].toUpperCase() + target.substring(1);
  }

  String _resolveCategoryLabel(String? key) {
    if (key == null || key.trim().isEmpty) return '';
    final target = key.trim().toLowerCase();
    final match = categories
        .where((c) => c.key.toLowerCase() == target)
        .firstOrNull;
    if (match != null) return match.localizedName(localeCode);
    return target.replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = items.fold<double>(0.0, (sum, item) => sum + (item.amount ?? 0.0));

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.playlist_add_check_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'chat.preview_title'.tr(namedArgs: {'count': '${items.length}'}),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'chat.preview_subtitle'.tr(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                RupiahFormatter.format(total),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 165),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = items[index];
                return InkWell(
                  onTap: isSaving ? null : () => onEditItem(index),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (item.walletProvider != null || item.categoryKey != null)
                                Text(
                                  [
                                    if (item.walletProvider != null)
                                      _resolveWalletLabel(item.walletProvider),
                                    if (item.categoryKey != null)
                                      _resolveCategoryLabel(item.categoryKey),
                                  ].where((s) => s.isNotEmpty).join(' • '),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          RupiahFormatter.format(item.amount ?? 0),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: isSaving ? null : onCancel,
                child: Text('common.cancel'.tr()),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: isSaving ? null : onSaveAll,
                icon: isSaving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text('chat.save_all'.tr()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
