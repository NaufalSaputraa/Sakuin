import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';

class QuickHubSection extends StatelessWidget {
  const QuickHubSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final items = <_HubItem>[
      _HubItem(
        icon: Icons.account_balance_wallet_outlined,
        label: 'home.hub_wallets'.tr(),
        route: '/wallets',
      ),
      _HubItem(
        icon: Icons.savings_outlined,
        label: 'home.hub_goals'.tr(),
        route: '/goals',
      ),
      _HubItem(
        icon: Icons.receipt_outlined,
        label: 'home.hub_bills'.tr(),
        route: '/subscriptions',
      ),
      _HubItem(
        icon: Icons.grid_view_rounded,
        label: 'home.hub_categories'.tr(),
        route: '/categories',
      ),
      _HubItem(
        icon: Icons.handshake_outlined,
        label: 'home.hub_debts'.tr(),
        route: '/debts',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'home.quick_hub'.tr(),
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: items.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            final tile = SakuinPressScale(
              pressedScale: 0.94,
              child: Material(
                color: colors.bgSurface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(item.route);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.borderHairline,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colors.accentContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.icon,
                            size: 18,
                            color: colors.accentOnContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 10.5,
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx == items.length - 1 ? 0 : 6),
                child: disableAnimations
                    ? tile
                    : tile
                        .animate()
                        .fadeIn(
                          delay: Duration(milliseconds: idx * 35),
                          duration: 240.ms,
                          curve: Curves.easeOutCubic,
                        )
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          delay: Duration(milliseconds: idx * 35),
                          duration: 240.ms,
                          curve: Curves.easeOutCubic,
                        ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _HubItem {
  final IconData icon;
  final String label;
  final String route;

  const _HubItem({
    required this.icon,
    required this.label,
    required this.route,
  });
}
