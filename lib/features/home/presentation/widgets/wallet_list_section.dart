import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/widgets/error_state_card.dart';
import '../../../../core/widgets/sakuin_money_text.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../core/widgets/wallet_monogram_badge.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/providers/wallet_providers.dart';

class WalletListSection extends ConsumerWidget {
  const WalletListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final walletsAsync = ref.watch(allWalletsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'home.wallets'.tr(),
              style: theme.textTheme.titleLarge,
            ),
            TextButton(
              onPressed: () => context.push('/wallets'),
              style: TextButton.styleFrom(
                foregroundColor: colors.accentPrimary,
              ),
              child: Text('home.manage'.tr()),
            ),
          ],
        ),
        const SizedBox(height: 8),
        walletsAsync.when(
          data: (wallets) {
            return SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: wallets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final card = _WalletCard(wallet: wallets[index]);
                  if (disableAnimations) return card;
                  return card
                      .animate()
                      .fadeIn(
                        delay: Duration(milliseconds: index * 40),
                        duration: 240.ms,
                        curve: Curves.easeOutCubic,
                      )
                      .slideX(
                        begin: 0.06,
                        end: 0,
                        delay: Duration(milliseconds: index * 40),
                        duration: 240.ms,
                        curve: Curves.easeOutCubic,
                      );
                },
              ),
            );
          },
          loading: () =>
              const ShimmerLoadingSection(section: ShimmerSection.walletCarousel),
          error: (_, _) => ErrorStateCard(
            onRetry: () => ref.invalidate(allWalletsProvider),
          ),
        ),
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletModel wallet;

  const _WalletCard({required this.wallet});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;

    return SakuinPressScale(
      pressedScale: 0.96,
      child: Material(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            context.push('/wallets');
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 154,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.borderHairline, width: 1),
            ),
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              WalletMonogramBadge(
                name: wallet.name,
                provider: wallet.provider,
                isPhysical: wallet.isPhysical,
                size: 32,
                borderRadius: 8,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  wallet.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'wallets.balance'.tr(),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              SakuinMoneyText(
                amount: wallet.balance,
                currencyCode: wallet.currency,
                fontSize: 14,
                respectPrivacy: true,
              ),
            ],
          ),
        ],
      ),
          ),
        ),
      ),
    );
  }
}
