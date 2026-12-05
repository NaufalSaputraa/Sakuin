import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/navigation_providers.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/sakuin_glass_container.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';
import '../../../../services/notifications/mutation_notification_listener_service.dart';
import '../../../share/providers/share_import_provider.dart';
import '../../../transactions/presentation/quick_entry_sheet.dart';

class MainScaffold extends ConsumerStatefulWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openSharedEntry(ref.read(shareImportProvider));
      ref.read(mutationDetectorProvider.notifier).init();
    });
  }

  void _openSharedEntry(ShareImportState shareState) {
    if (!shareState.hasPending) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('share.received'.tr()),
        duration: const Duration(seconds: 2),
      ),
    );
    QuickEntrySheet.show(context, initialText: shareState.sharedText);
  }

  void _showMutationPrompt(IncomingMutationNotification mutation) {
    final parsed = mutation.parsedTransaction;
    final amountText = (parsed != null && parsed.hasAmount)
        ? RupiahFormatter.format(parsed.amount!)
        : '';
    final sourceName =
        mutation.title.isNotEmpty ? mutation.title : mutation.packageName;
    final detailText = (parsed != null && parsed.title.isNotEmpty)
        ? '${parsed.title} ($amountText)'
        : (amountText.isNotEmpty ? amountText : mutation.text);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_rounded,
                  size: 18,
                  color: context.sakuinColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'settings.mutation_detected_title'.tr(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'settings.mutation_detected_body'.tr(namedArgs: {
                'source': sourceName,
                'detail': detailText,
              }),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'settings.mutation_record_now'.tr(),
          onPressed: () {
            ref.read(mutationDetectorProvider.notifier).dismissPending();
            QuickEntrySheet.show(
              context,
              initialParsed: parsed,
              initialText: (parsed == null || !parsed.hasAmount)
                  ? mutation.text
                  : null,
            );
          },
        ),
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/transactions')) return 1;
    if (location.startsWith('/analytics')) return 2;
    if (location.startsWith('/chat')) return 3;
    return 0;
  }

  void _onItemTapped(int index, int selectedIndex, BuildContext context) {
    HapticFeedback.selectionClick();
    if (index == selectedIndex) {
      ref.read(tabRetapProvider.notifier).trigger(index);
      return;
    }
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/transactions');
      case 2:
        context.go('/analytics');
      case 3:
        context.go('/chat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    ref.listen<ShareImportState>(shareImportProvider, (prev, next) {
      if (next.hasPending && next.sharedText != prev?.sharedText) {
        _openSharedEntry(next);
      }
    });

    ref.listen<MutationDetectorState>(mutationDetectorProvider, (prev, next) {
      final mutation = next.pendingMutation;
      if (mutation != null && mutation != prev?.pendingMutation) {
        _showMutationPrompt(mutation);
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: widget.child),
          if (!keyboardVisible)
            Positioned(
              left: 20,
              right: 20,
              bottom: floatingNavDockBottomMargin,
              child: SafeArea(
                top: false,
                child: SakuinGlassContainer(
                  key: const Key('floating_nav_dock'),
                  borderRadius: 28,
                  height: floatingNavDockHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _NavBarItem(
                        icon: Icons.home_rounded,
                        label: 'nav.home'.tr(),
                        isSelected: selectedIndex == 0,
                        onTap: () => _onItemTapped(0, selectedIndex, context),
                      ),
                      _NavBarItem(
                        icon: Icons.receipt_long_rounded,
                        label: 'nav.transactions'.tr(),
                        isSelected: selectedIndex == 1,
                        onTap: () => _onItemTapped(1, selectedIndex, context),
                      ),
                      _NavBarItem(
                        icon: Icons.bar_chart_rounded,
                        label: 'nav.analytics'.tr(),
                        isSelected: selectedIndex == 2,
                        onTap: () => _onItemTapped(2, selectedIndex, context),
                      ),
                      _NavBarItem(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'nav.chat'.tr(),
                        isSelected: selectedIndex == 3,
                        onTap: () => _onItemTapped(3, selectedIndex, context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final activeColor = colors.accentPrimary;
    final inactiveColor = colors.textMuted;

    return Semantics(
      label: label,
      selected: isSelected,
      button: true,
      child: SakuinPressScale(
        pressedScale: 0.94,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? colors.glassPillActive : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                  AnimatedSize(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(
                              label,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: activeColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
