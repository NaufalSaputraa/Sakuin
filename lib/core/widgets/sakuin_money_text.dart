import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/privacy_provider.dart';
import '../theme/sakuin_theme_colors.dart';
import '../theme/typography.dart';
import '../utils/currency_formatter.dart';

/// Displays formatted currency with Ivy-inspired weight split between the
/// currency symbol (`w400`) and tabular digits (`w600`), plus privacy masking.
class SakuinMoneyText extends ConsumerWidget {
  final double amount;
  final String currencyCode;
  final double fontSize;
  final FontWeight amountWeight;
  final FontWeight symbolWeight;
  final Color? color;
  final Color? symbolColor;
  final bool compact;
  final bool showSign;
  final String? signPrefix;
  final bool respectPrivacy;
  final bool? isHidden;
  final bool displayFont;
  final TextAlign textAlign;
  final int maxLines;

  const SakuinMoneyText({
    super.key,
    required this.amount,
    this.currencyCode = 'IDR',
    this.fontSize = 16.0,
    this.amountWeight = FontWeight.w600,
    this.symbolWeight = FontWeight.w400,
    this.color,
    this.symbolColor,
    this.compact = false,
    this.showSign = false,
    this.signPrefix,
    this.respectPrivacy = true,
    this.isHidden,
    this.displayFont = false,
    this.textAlign = TextAlign.start,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hidden = isHidden ??
        (respectPrivacy ? ref.watch(hideBalanceProvider) : false);
    final colors = context.sakuinColors;
    final baseColor = color ?? colors.textPrimary;

    final digitStyle = SakuinTypography.numericStyle(
      fontSize: fontSize,
      fontWeight: amountWeight,
      color: baseColor,
      display: displayFont,
    );

    if (hidden) {
      return Text(
        '••••••••',
        style: digitStyle,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }

    final absAmount = amount.abs();
    final sign = signPrefix ??
        (amount < 0 ? '-' : (showSign && amount > 0 ? '+' : ''));

    if (compact) {
      final compactText = CurrencyFormatter.compact(absAmount, currencyCode);
      return Text(
        '$sign$compactText',
        style: digitStyle,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }

    final symbol = CurrencyFormatter.symbol(currencyCode);
    final formattedDigits = CurrencyFormatter.format(
      absAmount,
      currencyCode,
      showSymbol: false,
    );
    final symbolSize = (fontSize * 0.72).clamp(11.0, fontSize);
    final resolvedSymbolColor =
        symbolColor ?? baseColor.withValues(alpha: 0.75);

    return Text.rich(
      TextSpan(
        children: [
          if (sign.isNotEmpty)
            TextSpan(
              text: sign,
              style: digitStyle,
            ),
          TextSpan(
            text: symbol,
            style: SakuinTypography.numericStyle(
              fontSize: symbolSize,
              fontWeight: symbolWeight,
              color: resolvedSymbolColor,
              display: displayFont,
            ),
          ),
          TextSpan(
            text: formattedDigits,
            style: digitStyle,
          ),
        ],
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
