import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/balance_hero_card.dart';
import 'widgets/budget_progress_widget.dart';
import 'widgets/financial_pulse_card.dart';
import 'widgets/goals_section.dart';
import 'widgets/quick_hub_section.dart';
import 'widgets/recent_transactions_section.dart';
import 'widgets/wallet_list_section.dart';
import 'widgets/smart_input_bar.dart';
import '../../mutations/providers/pending_mutation_providers.dart';
import '../../../core/providers/navigation_providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../transactions/presentation/quick_entry_sheet.dart';
import '../../transactions/presentation/voice_input_sheet.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../../budget/providers/budget_providers.dart';
import '../../../services/notifications/notification_service.dart';
import '../../../services/ocr/receipt_scanner_service.dart';
import '../../../services/shortcuts/quick_actions_service.dart';
import '../../../services/widgets/home_widget_service.dart';
import '../../subscriptions/providers/subscription_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final QuickActionsService _quickActionsService = QuickActionsService();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initQuickActions();
    _initHomeWidgetInteractivity();
    _initNotifications();
    // Initial home-widget sync after first frame (providers may still be
    // loading). Subsequent syncs are driven by ref.listen below.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncWidgetData();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatPeriodHeader(String locale) {
    final now = DateTime.now();
    try {
      return DateFormat.yMMMM(locale).format(now);
    } catch (_) {
      return DateFormat.yMMMM().format(now);
    }
  }

  Future<void> _initNotifications() async {
    final notificationService = ref.read(notificationServiceProvider);
    await notificationService.init();
    final prefs = await SharedPreferences.getInstance();
    final dailyReviewEnabled = prefs.getBool('pref_daily_review') ?? true;
    if (dailyReviewEnabled && mounted) {
      await notificationService.scheduleDailyReview(
        localeCode: context.locale.languageCode,
      );
    }
  }

  void _initHomeWidgetInteractivity() {
    HomeWidgetService.registerInteractivityCallback((uri) async {
      if (!mounted) return;

      final action = uri.host.isNotEmpty ? uri.host : uri.path.replaceAll('/', '');
      switch (action) {
        case 'quick_entry':
          await QuickEntrySheet.show(context);
          break;
        case 'voice':
          final parsed = await VoiceInputSheet.show(context);
          if (parsed != null && mounted) {
            await QuickEntrySheet.show(
              context,
              initialParsed: parsed,
            );
          }
          break;
        case 'scan':
          _showScanOptions(context, ref);
          break;
        case 'home':
        default:
          break;
      }
    });
  }

  void _initQuickActions() {
    _quickActionsService.init((action) async {
      if (!mounted) return;

      switch (action) {
        case QuickActionType.quickEntry:
          await QuickEntrySheet.show(context);
          break;
        case QuickActionType.scanReceipt:
          final scanner = ref.read(receiptScannerServiceProvider);
          final result = await scanner.scanReceiptFromSource(source: ReceiptSource.camera);
          if (result != null && mounted) {
            await QuickEntrySheet.show(
              context,
              initialParsed: result,
            );
          }
          break;
        case QuickActionType.aiChat:
          context.go('/chat');
          break;
      }
    });
  }

  void _showScanOptions(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'home.scan_title'.tr(),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'home.scan_desc'.tr(),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(Icons.camera_alt_rounded, color: theme.colorScheme.primary),
                  ),
                  title: Text('home.scan_camera_title'.tr(), style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('home.scan_camera_desc'.tr()),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final scanner = ref.read(receiptScannerServiceProvider);
                    final result = await scanner.scanReceiptFromSource(source: ReceiptSource.camera);
                    if (result != null && context.mounted) {
                      await QuickEntrySheet.show(
                        context,
                        initialParsed: result,
                      );
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(Icons.photo_library_rounded, color: theme.colorScheme.primary),
                  ),
                  title: Text('home.scan_gallery_title'.tr(), style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('home.scan_gallery_desc'.tr()),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    final scanner = ref.read(receiptScannerServiceProvider);
                    final result = await scanner.scanReceiptFromSource(source: ReceiptSource.gallery);
                    if (result != null && context.mounted) {
                      await QuickEntrySheet.show(
                        context,
                        initialParsed: result,
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  void _syncWidgetData() {
    // Use ref.read (not ref.watch) — this is invoked from listeners /
    // post-frame callback, never during build.
    final balance = ref.read(totalBalanceProvider).asData?.value ?? 0.0;
    final expense = ref.read(currentMonthExpenseProvider).asData?.value ?? 0.0;
    final budget = ref.read(primaryBudgetProvider).asData?.value;
    final limit = budget?.amount ?? 3000000.0;
    final remaining = limit - expense;
    final recent = ref.read(recentTransactionsProvider).asData?.value;
    final latest = recent?.firstOrNull;

    HomeWidgetService.updateWidgetData(
      totalBalance: balance,
      remainingBudget: remaining,
      latestTransactionTitle: latest?.title,
      latestTransactionAmount: latest?.amount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    ref.listen<TabRetapEvent>(tabRetapProvider, (_, next) {
      if (next.tabIndex == 0 && _scrollController.hasClients) {
        if (disableAnimations) {
          _scrollController.jumpTo(0);
        } else {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });

    // Sync home-screen widget data reactively — only when the underlying
    // providers actually change — instead of running a side-effect on every
    // rebuild (which caused main-thread jank). This also decouples HomeScreen
    // rebuilds from balance/expense/budget changes.
    ref.listen(totalBalanceProvider, (_, _) => _syncWidgetData());
    ref.listen(currentMonthExpenseProvider, (_, _) => _syncWidgetData());
    ref.listen(primaryBudgetProvider, (_, _) => _syncWidgetData());
    ref.listen(recentTransactionsProvider, (_, _) => _syncWidgetData());
    ref.listen(watchActiveSubscriptionsProvider, (_, next) async {
      final subs = next.asData?.value;
      if (subs != null) {
        final prefs = await SharedPreferences.getInstance();
        final billRemindersEnabled = prefs.getBool('pref_bill_reminders') ?? true;
        if (billRemindersEnabled && context.mounted) {
          await ref.read(notificationServiceProvider).scheduleSubscriptionReminders(
                subs,
                localeCode: context.locale.languageCode,
              );
        }
      }
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Contextual Period Header
                        Consumer(
                          builder: (context, ref, _) {
                            final pendingCount =
                                ref.watch(pendingMutationsCountProvider);
                            final periodText = _formatPeriodHeader(
                              context.locale.languageCode,
                            );
                            final metaText = pendingCount > 0
                                ? '${'home.inbox_count'.tr(namedArgs: {'count': '$pendingCount'})} · ${'home.local_mode'.tr()}'
                                : 'home.local_mode'.tr();

                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        periodText,
                                        style: theme.textTheme.headlineMedium,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        metaText,
                                        style: SakuinTypography.microIndex(
                                          colors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'home.mutation_inbox_tooltip'.tr(),
                                      constraints: const BoxConstraints(
                                        minWidth: 44,
                                        minHeight: 44,
                                      ),
                                      icon: Badge(
                                        isLabelVisible: pendingCount > 0,
                                        backgroundColor: colors.expense,
                                        label: Text('$pendingCount'),
                                        child: Icon(
                                          Icons.inbox_rounded,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      onPressed: () =>
                                          context.push(AppRoutes.mutationInbox),
                                    ),
                                    IconButton(
                                      constraints: const BoxConstraints(
                                        minWidth: 44,
                                        minHeight: 44,
                                      ),
                                      icon: Icon(
                                        Icons.settings_outlined,
                                        color: colors.textPrimary,
                                      ),
                                      onPressed: () => context.push('/settings'),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Balance Hero Card (NumberFlow + SakuinIndexNotch)
                        const RepaintBoundary(child: BalanceHeroCard()),
                        const SizedBox(height: 16),

                        // Quick Hub Navigation
                        const RepaintBoundary(child: QuickHubSection()),
                        const SizedBox(height: 16),

                        // Budget Progress Widget (Today Pace Marker)
                        const RepaintBoundary(child: BudgetProgressWidget()),
                        const SizedBox(height: 20),

                        // Recent Transactions List
                        RepaintBoundary(
                          child: RecentTransactionsSection(
                            onViewAllTap: () => context.go(AppRoutes.transactions),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Wallets Carousel
                        const RepaintBoundary(child: WalletListSection()),
                        const SizedBox(height: 20),

                        // Saving Goals & Sinking Funds Section
                        const RepaintBoundary(child: GoalsSection()),
                        const SizedBox(height: 20),

                        // Unified Financial Pulse & AI Recommendation Card
                        const RepaintBoundary(child: FinancialPulseCard()),
                        const SizedBox(height: 164),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Unified Floating Liquid Glass Smart Capture Capsule
            if (!keyboardVisible)
              Positioned(
                left: 20,
                right: 20,
                bottom: floatingNavDockClearance,
                child: SafeArea(
                  top: false,
                  child: SmartInputBar(
                    onTap: () {
                      QuickEntrySheet.show(context);
                    },
                    onCameraTap: () {
                      _showScanOptions(context, ref);
                    },
                    onMicTap: () async {
                      final parsed = await VoiceInputSheet.show(context);
                      if (parsed != null && context.mounted) {
                        await QuickEntrySheet.show(
                          context,
                          initialParsed: parsed,
                        );
                      }
                    },
                    onNumpadTap: () {
                      QuickEntrySheet.show(context, startInNumpadMode: true);
                    },
                    useBlur: true,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
