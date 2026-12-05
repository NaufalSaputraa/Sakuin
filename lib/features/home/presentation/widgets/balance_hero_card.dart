import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:number_flow_flutter/number_flow_flutter.dart';
import '../../../../core/providers/privacy_provider.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/sakuin_index_notch.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';
import '../../../transactions/providers/transaction_providers.dart';
import '../../../wallets/providers/wallet_providers.dart';

class BalanceHeroCard extends ConsumerWidget {
  const BalanceHeroCard({super.key});

  static const Color _heroIncomeColor = Color(0xFFA8F5CF);
  static const Color _heroExpenseColor = Color(0xFFFFB4AD);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final isDark = theme.brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final totalBalanceAsync = ref.watch(totalBalanceProvider);
    final physicalWalletAsync = ref.watch(physicalWalletProvider);
    final incomeAsync = ref.watch(currentMonthIncomeProvider);
    final expenseAsync = ref.watch(currentMonthExpenseProvider);
    final isBalanceHidden = ref.watch(hideBalanceProvider);

    final totalBalance = totalBalanceAsync.asData?.value ?? 0.0;
    final physicalBalance =
        (physicalWalletAsync.asData?.value?.balance ?? 0.0)
            .clamp(0.0, double.infinity);
    final digitalBalance =
        (totalBalance - physicalBalance).clamp(0.0, double.infinity);
    final income = incomeAsync.asData?.value ?? 0.0;
    final expense = expenseAsync.asData?.value ?? 0.0;

    final gradientColors = isDark
        ? const [Color(0xFF19306A), Color(0xFF101E42)]
        : const [Color(0xFF1E50E8), Color(0xFF133CC0)];

    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: colors.heroSurface,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.heroOnSurface.withValues(alpha: 0.14),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'home.total_balance'.tr(),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.heroOnSurface.withValues(alpha: 0.80),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SakuinPressScale(
                pressedScale: 0.90,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'home.toggle_privacy_tooltip'.tr(),
                  icon: AnimatedSwitcher(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: ScaleTransition(scale: anim, child: child)),
                    child: Icon(
                      isBalanceHidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      key: ValueKey(isBalanceHidden),
                      size: 18,
                      color: colors.heroOnSurface.withValues(alpha: 0.86),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    ref.read(hideBalanceProvider.notifier).toggle();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: isBalanceHidden
                ? Align(
                    key: const ValueKey('hidden_balance'),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '••••••••',
                      style: theme.textTheme.displayLarge?.copyWith(
                        color: colors.heroOnSurface,
                      ),
                    ),
                  )
                : Align(
                    key: const ValueKey('visible_balance'),
                    alignment: Alignment.centerLeft,
                    child: disableAnimations
                        ? SakuinMoneyText(
                            amount: totalBalance,
                            fontSize: 32,
                            displayFont: true,
                            color: colors.heroOnSurface,
                            respectPrivacy: false,
                          )
                        : NumberFlow(
                            value: totalBalance,
                            format: const NumberFlowFormat.currency(
                              currencyCode: 'IDR',
                              symbol: 'Rp ',
                            ),
                            locale: 'id_ID',
                            style: theme.textTheme.displayLarge?.copyWith(
                              color: colors.heroOnSurface,
                            ),
                            spinTiming: const TimingConfig(
                              duration: Duration(milliseconds: 600),
                              curve: NumberFlowCurve(),
                            ),
                          ),
                  ),
          ),
          const SizedBox(height: 16),
          SakuinIndexNotch(
            physicalBalance: physicalBalance,
            digitalBalance: digitalBalance,
            onHeroDark: true,
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            color: colors.heroOnSurface.withValues(alpha: 0.16),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _HeroInlineMetric(
                  label: 'home.income'.tr(),
                  amount: isBalanceHidden
                      ? '••••'
                      : '+${RupiahFormatter.compact(income)}',
                  color: _heroIncomeColor,
                  labelColor: colors.heroOnSurface.withValues(alpha: 0.72),
                  icon: Icons.south_west_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: colors.heroOnSurface.withValues(alpha: 0.18),
              ),
              Expanded(
                child: _HeroInlineMetric(
                  label: 'home.expense'.tr(),
                  amount: isBalanceHidden
                      ? '••••'
                      : '-${RupiahFormatter.compact(expense)}',
                  color: _heroExpenseColor,
                  labelColor: colors.heroOnSurface.withValues(alpha: 0.72),
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (disableAnimations) return card;
    return card
        .animate()
        .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.03, end: 0, duration: 280.ms, curve: Curves.easeOutCubic);
  }
}

class _HeroInlineMetric extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final Color labelColor;
  final IconData icon;

  const _HeroInlineMetric({
    required this.label,
    required this.amount,
    required this.color,
    required this.labelColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: labelColor,
                  ),
                ),
                TextSpan(
                  text: amount,
                  style: SakuinTypography.numericStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
