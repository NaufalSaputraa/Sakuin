import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../theme/sakuin_theme_colors.dart';

class ErrorStateCard extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry padding;

  const ErrorStateCard({
    super.key,
    this.message,
    this.onRetry,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.expenseBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.expense.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colors.expense,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message ?? 'common.load_failed'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: colors.expense,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: Text(
                'common.retry'.tr(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
