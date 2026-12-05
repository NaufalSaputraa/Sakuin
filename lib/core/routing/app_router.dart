import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/home/presentation/widgets/main_scaffold.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/chat/presentation/ai_chat_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/ai_byok_config_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/wallets/presentation/wallets_screen.dart';
import '../../features/smart_rules/presentation/smart_rules_screen.dart';
import '../../features/subscriptions/presentation/subscriptions_screen.dart';
import '../../features/goals/presentation/goals_screen.dart';
import '../../features/transactions/presentation/transaction_search_screen.dart';
import '../../features/mutations/presentation/mutation_inbox_screen.dart';
import '../../features/debts/presentation/debts_screen.dart';

class AppRoutes {
  static const String home = '/';
  static const String transactions = '/transactions';
  static const String analytics = '/analytics';
  static const String chat = '/chat';
  static const String onboarding = '/onboarding';
  static const String settings = '/settings';
  static const String aiConfig = '/ai-config';
  static const String categories = '/categories';
  static const String wallets = '/wallets';
  static const String smartRules = '/smart-rules';
  static const String subscriptions = '/subscriptions';
  static const String goals = '/goals';
  static const String searchTransactions = '/search-transactions';
  static const String mutationInbox = '/mutation-inbox';
  static const String debts = '/debts';
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.home,
  redirect: (context, state) async {
    final prefs = await SharedPreferences.getInstance();
    final isDone = prefs.getBool(AppConstants.hasCompletedOnboardingKey) ?? false;

    final isOnboarding = state.uri.path == AppRoutes.onboarding;

    if (!isDone && !isOnboarding) {
      return AppRoutes.onboarding;
    }

    if (isDone && isOnboarding) {
      return AppRoutes.home;
    }

    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.onboarding,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.aiConfig,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const AiByokConfigScreen(),
    ),
    GoRoute(
      path: AppRoutes.categories,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: AppRoutes.wallets,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const WalletsScreen(),
    ),
    GoRoute(
      path: AppRoutes.smartRules,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SmartRulesScreen(),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return MainScaffold(child: child);
      },
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.transactions,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: TransactionSearchScreen(isTab: true),
          ),
        ),
        GoRoute(
          path: AppRoutes.analytics,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: AnalyticsScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.chat,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: AiChatScreen(),
          ),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.subscriptions,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SubscriptionsScreen(),
    ),
    GoRoute(
      path: AppRoutes.goals,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const GoalsScreen(),
    ),
    GoRoute(
      path: AppRoutes.mutationInbox,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const MutationInboxScreen(),
    ),
    GoRoute(
      path: AppRoutes.debts,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DebtsScreen(),
    ),
    GoRoute(
      path: AppRoutes.searchTransactions,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final args = state.extra is TransactionSearchArgs
            ? state.extra as TransactionSearchArgs
            : null;
        return TransactionSearchScreen(
          initialCategoryId: args?.categoryId,
          initialWalletId: args?.walletId,
          initialDateRange: args?.dateRange,
          initialType: args?.type,
        );
      },
    ),
  ],
);
