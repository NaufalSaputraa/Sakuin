import 'package:flutter/material.dart';
import '../theme/sakuin_theme_colors.dart';
import '../theme/typography.dart';

/// Emoji-free geometric rounded square monogram badge for physical & digital
/// wallets (`GP`, `OV`, `DN`, `SP`, `KF`, etc.).
class WalletMonogramBadge extends StatelessWidget {
  final String name;
  final String? provider;
  final bool isPhysical;
  final double size;
  final double borderRadius;

  const WalletMonogramBadge({
    super.key,
    required this.name,
    this.provider,
    this.isPhysical = false,
    this.size = 36.0,
    this.borderRadius = 10.0,
  });

  static const Map<String, String> _providerMonograms = {
    'gopay': 'GP',
    'ovo': 'OV',
    'dana': 'DN',
    'shopeepay': 'SP',
    'bca': 'BC',
    'mandiri': 'MD',
    'bni': 'BN',
    'bri': 'BR',
    'jago': 'JG',
    'seabank': 'SB',
    'linkaja': 'LA',
    'bsi': 'BS',
    'physical': 'KF',
    'cash': 'KF',
    'tunai': 'KF',
    'kas fisik': 'KF',
  };

  /// Resolves a 2-letter uppercase monogram from [provider] or [name].
  static String resolveMonogram({
    required String name,
    String? provider,
    bool isPhysical = false,
  }) {
    if (isPhysical) return 'KF';

    final normalizedProvider = provider?.trim().toLowerCase() ?? '';
    if (normalizedProvider.isNotEmpty) {
      final mapped = _providerMonograms[normalizedProvider];
      if (mapped != null) return mapped;
    }

    final normalizedName = name.trim().toLowerCase();
    for (final entry in _providerMonograms.entries) {
      if (normalizedName == entry.key || normalizedName.contains(entry.key)) {
        return entry.value;
      }
    }

    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'DW';
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    final single = words[0];
    if (single.length >= 2) {
      return single.substring(0, 2).toUpperCase();
    }
    return single.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    final monogram = resolveMonogram(
      name: name,
      provider: provider,
      isPhysical: isPhysical,
    );
    final (bg, fg) = _resolveTone(colors, monogram);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: colors.borderHairline, width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            monogram,
            maxLines: 1,
            softWrap: false,
            style: SakuinTypography.numericStyle(
              fontSize: (size * 0.42).clamp(8.0, 15.0),
              fontWeight: FontWeight.w600,
              color: fg,
              display: true,
            ),
          ),
        ),
      ),
    );
  }

  (Color, Color) _resolveTone(SakuinThemeColors colors, String monogram) {
    if (isPhysical || monogram == 'KF') {
      return (colors.bgSubtle, colors.textPrimary);
    }
    switch (monogram) {
      case 'GP':
      case 'JG':
        return (colors.incomeBg, colors.income);
      case 'SP':
      case 'SB':
        return (colors.catFoodBg, colors.catFood);
      case 'OV':
      case 'LA':
        return (colors.warningBg, colors.warning);
      case 'DN':
      case 'BC':
      case 'MD':
      case 'BN':
      case 'BR':
      case 'BS':
      default:
        return (colors.accentContainer, colors.accentOnContainer);
    }
  }
}
