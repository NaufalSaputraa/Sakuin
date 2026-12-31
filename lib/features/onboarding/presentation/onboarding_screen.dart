import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/user_profile_provider.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/thousands_separator_formatter.dart';
import '../../../core/widgets/wallet_monogram_badge.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../../budget/domain/budget_model.dart';
import '../../budget/providers/budget_providers.dart';

/// Riverpod 3 removed [StateProvider]; use a [Notifier] instead.
class OnboardingStateNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final onboardingStateProvider =
    NotifierProvider<OnboardingStateNotifier, bool>(
  () => OnboardingStateNotifier(),
);

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Step 1: Profile
  final TextEditingController _nameController = TextEditingController();

  // Step 2: Initial Balances - Simplified to 1 wallet (Dompet Fisik + Dompet Digital)
  final TextEditingController _cashBalanceController = TextEditingController(
    text: RupiahFormatter.formatWithoutSymbol(100000),
  );
  final TextEditingController _digitalBalanceController = TextEditingController(
    text: RupiahFormatter.formatWithoutSymbol(50000),
  );
  final Set<String> _selectedSubWallets = {};
  final List<({String name, double balance})> _customWallets = [];

  static const _eWalletPresets = [
    {'provider': 'gopay', 'name': 'GoPay', 'icon': '🟢', 'color': '#00AED6'},
    {'provider': 'ovo', 'name': 'OVO', 'icon': '🟣', 'color': '#9B59B6'},
    {'provider': 'dana', 'name': 'DANA', 'icon': '🔵', 'color': '#118EEA'},
    {'provider': 'shopeepay', 'name': 'ShopeePay', 'icon': '🟠', 'color': '#E67E22'},
    {'provider': 'bca', 'name': 'Bank BCA', 'icon': '🏦', 'color': '#0984E3'},
  ];

  // Step 3: Monthly Budget
  double _monthlyBudget = 3000000.0;
  final TextEditingController _budgetController = TextEditingController(
    text: RupiahFormatter.formatWithoutSymbol(3000000),
  );

  @override
  void initState() {
    super.initState();
    // Load persisted name if exists (fix: nama tidak berganti)
    SharedPreferences.getInstance().then((prefs) {
      final savedName = prefs.getString(AppConstants.userNameKey);
      if (savedName != null && savedName.isNotEmpty && mounted) {
        setState(() => _nameController.text = savedName);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _cashBalanceController.dispose();
    _digitalBalanceController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.hasCompletedOnboardingKey, true);
    final enteredName = _nameController.text.trim();
    await ref.read(userNameProvider.notifier).setName(
          enteredName.isEmpty ? 'settings.default_user_name'.tr() : enteredName,
        );

    // Update initial wallet balances if entered
    final walletRepo = ref.read(walletRepositoryProvider);

    final cashAmount = double.tryParse(_cashBalanceController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0.0;
    final digitalAmount = double.tryParse(_digitalBalanceController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0.0;
    final singleSubSelected = _selectedSubWallets.length == 1;
    final rootDigitalInitial = singleSubSelected ? 0.0 : digitalAmount;

    final walletsResult = await walletRepo.getAll();
    final wallets = walletsResult.valueOrNull ?? [];
    if (wallets.isEmpty) {
      await walletRepo.createWallet(
        name: 'wallets.physical'.tr(),
        walletType: 'physical',
        initialBalance: cashAmount,
        currency: 'IDR',
        icon: '💵',
        color: '#2ECC71',
      );
      await walletRepo.createWallet(
        name: 'wallets.digital'.tr(),
        walletType: 'digital',
        initialBalance: rootDigitalInitial,
        currency: 'IDR',
        icon: '📱',
        color: '#3B82C4',
      );
    } else {
      for (final w in wallets) {
        if (w.isPhysical) {
          await walletRepo.updateWallet(w.copyWith(balance: cashAmount));
        } else if (w.walletType == 'digital' && w.parentId == null) {
          await walletRepo.updateWallet(w.copyWith(balance: rootDigitalInitial));
        }
      }
    }

    // Create selected e-wallet sub-wallets and custom wallets under digital root
    if (_selectedSubWallets.isNotEmpty || _customWallets.isNotEmpty) {
      final updatedWalletsResult = await walletRepo.getAll();
      final updatedWallets = updatedWalletsResult.valueOrNull ?? [];
      final digitalRoot = updatedWallets
          .where((w) => w.walletType == 'digital' && w.parentId == null)
          .firstOrNull;
      final existingProviders = updatedWallets
          .map((w) => w.provider?.toLowerCase())
          .whereType<String>()
          .toSet();

      for (final preset in _eWalletPresets) {
        final provider = preset['provider']!;
        if (_selectedSubWallets.contains(provider) &&
            !existingProviders.contains(provider)) {
          await walletRepo.createWallet(
            name: preset['name']!,
            walletType: 'digital',
            parentId: digitalRoot?.id,
            provider: provider,
            initialBalance: singleSubSelected ? digitalAmount : 0.0,
            icon: preset['icon']!,
            color: preset['color']!,
            currency: 'IDR',
          );
        }
      }

      for (final custom in _customWallets) {
        await walletRepo.createWallet(
          name: custom.name,
          walletType: 'digital',
          parentId: digitalRoot?.id,
          provider: 'custom',
          initialBalance: custom.balance,
          currency: 'IDR',
        );
      }
    }

    // Invalidate wallet providers so home screen reads updated balances immediately
    ref.invalidate(allWalletsProvider);
    ref.invalidate(physicalWalletProvider);
    ref.invalidate(digitalRootWalletProvider);
    ref.invalidate(digitalSubWalletsProvider);
    ref.invalidate(totalBalanceProvider);

    // Create or update initial global monthly budget without duplicates
    if (_monthlyBudget > 0) {
      final budgetRepo = ref.read(budgetRepositoryProvider);
      final existingBudgets = await budgetRepo.watchActiveBudgets().first;
      final existingGlobal = existingBudgets
          .where((b) => b.categoryId == null)
          .firstOrNull;
      if (existingGlobal != null) {
        await budgetRepo.updateBudget(
          existingGlobal.copyWith(amount: _monthlyBudget),
        );
      } else {
        await budgetRepo.createBudget(
          name: 'settings.monthly_budget_name'.tr(),
          budgetType: BudgetType.limit,
          amount: _monthlyBudget,
          period: 'monthly',
        );
      }
      ref.invalidate(activeBudgetsProvider);
      ref.invalidate(primaryBudgetProvider);
    }

    if (mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation & Step Indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _currentPage > 0
                          ? IconButton(
                              icon: const Icon(Icons.arrow_back_rounded),
                              onPressed: _prevPage,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: List.generate(3, (index) {
                        final isActive = index <= _currentPage;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            final cur = context.locale.languageCode;
                            context.setLocale(
                              cur == 'en' ? const Locale('id') : const Locale('en'),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.language_rounded,
                                  size: 15,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  (Localizations.maybeLocaleOf(context)?.languageCode ?? 'en').toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page View Content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildStep1Welcome(theme),
                  _buildStep2Wallets(theme),
                  _buildStep3Budget(theme),
                ],
              ),
            ),

            // Bottom Action Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: FilledButton(
                onPressed: _nextPage,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  _currentPage == 2 ? 'onboarding.btn_start'.tr() : 'onboarding.btn_next'.tr(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1Welcome(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 44,
                color: theme.colorScheme.primary,
              ),
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 24),
          Text(
            'onboarding.title'.tr(),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
          const SizedBox(height: 8),
          Text(
            'onboarding.subtitle'.tr(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              height: 1.4,
            ),
          ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: 24),

          // Highlights card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              children: [
                _featureRow(
                  Icons.account_balance_wallet_rounded,
                  'onboarding.feature_dual_wallet_title'.tr(),
                  'onboarding.feature_dual_wallet_desc'.tr(),
                  theme,
                ),
                const Divider(height: 18),
                _featureRow(
                  Icons.mic_rounded,
                  'onboarding.feature_smart_input_title'.tr(),
                  'onboarding.feature_smart_input_desc'.tr(),
                  theme,
                ),
                const Divider(height: 18),
                _featureRow(
                  Icons.security_rounded,
                  'onboarding.feature_offline_title'.tr(),
                  'onboarding.feature_offline_desc'.tr(),
                  theme,
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 350.ms).slideY(begin: 0.08, end: 0),
          const SizedBox(height: 24),

          Text(
            'onboarding.nickname_question'.tr(),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              filled: true,
              fillColor: theme.colorScheme.surface,
              hintText: 'onboarding.nickname_hint'.tr(),
              prefixIcon: const Icon(Icons.person_outline_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _featureRow(IconData icon, String title, String subtitle, ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showAddCustomWalletDialog() async {
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController();

    final created = await showDialog<({String name, double balance})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('onboarding.add_custom_wallet'.tr()),
        content: SizedBox(
          width: 300,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'onboarding.custom_wallet_name'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: InputDecoration(
                    labelText: 'onboarding.custom_wallet_balance'.tr(),
                    prefixText: 'Rp ',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () {
              final n = nameCtrl.text.trim();
              if (n.isEmpty) return;
              final b = double.tryParse(
                    balanceCtrl.text.replaceAll('.', '').replaceAll(',', ''),
                  ) ??
                  0.0;
              Navigator.of(ctx).pop((name: n, balance: b));
            },
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      nameCtrl.dispose();
      balanceCtrl.dispose();
    });

    if (created != null && mounted) {
      setState(() => _customWallets.add(created));
    }
  }

  Widget _buildStep2Wallets(ThemeData theme) {
    final colors = context.sakuinColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Text(
            'onboarding.wallet_setup_title'.tr(),
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 6),
          Text(
            'onboarding.wallet_setup_subtitle'.tr(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: 14),

          // Cash
          _WalletInputRow(
            icon: Icons.payments_rounded,
            name: 'onboarding.physical_wallet_name'.tr(),
            subtitle: 'onboarding.physical_wallet_desc'.tr(),
            controller: _cashBalanceController,
            accentColor: colors.income,
            theme: theme,
          ).animate().fadeIn(delay: 150.ms, duration: 350.ms).slideY(begin: 0.08, end: 0),
          const SizedBox(height: 12),

          // Dompet Digital
          _WalletInputRow(
            icon: Icons.smartphone_rounded,
            name: 'onboarding.digital_wallet_name'.tr(),
            subtitle: 'onboarding.digital_wallet_desc'.tr(),
            controller: _digitalBalanceController,
            accentColor: colors.accentPrimary,
            theme: theme,
          ).animate().fadeIn(delay: 250.ms, duration: 350.ms).slideY(begin: 0.08, end: 0),
          const SizedBox(height: 14),

          // Popular E-Wallet Quick-Select
          Text(
            'onboarding.ewallets_title'.tr(),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            'onboarding.ewallets_subtitle'.tr(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._eWalletPresets.map((preset) {
                final provider = preset['provider']!;
                final isSelected = _selectedSubWallets.contains(provider);
                return FilterChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      WalletMonogramBadge(
                        name: preset['name']!,
                        provider: provider,
                        size: 20,
                        borderRadius: 6,
                      ),
                      const SizedBox(width: 6),
                      Text(preset['name']!),
                    ],
                  ),
                  visualDensity: VisualDensity.compact,
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedSubWallets.add(provider);
                      } else {
                        _selectedSubWallets.remove(provider);
                      }
                    });
                  },
                );
              }),
              ..._customWallets.asMap().entries.map((entry) {
                final idx = entry.key;
                final w = entry.value;
                return InputChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      WalletMonogramBadge(
                        name: w.name,
                        size: 20,
                        borderRadius: 6,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        w.balance > 0
                            ? '${w.name} (${RupiahFormatter.compact(w.balance)})'
                            : w.name,
                      ),
                    ],
                  ),
                  onDeleted: () => setState(() => _customWallets.removeAt(idx)),
                );
              }),
              ActionChip(
                key: const Key('onboarding_add_custom_wallet_btn'),
                avatar: Icon(Icons.add_rounded, size: 16, color: colors.accentPrimary),
                label: Text('onboarding.add_custom_wallet'.tr()),
                onPressed: _showAddCustomWalletDialog,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStep3Budget(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Text(
            'onboarding.budget_setup_title'.tr(),
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 8),
          Text(
            'onboarding.budget_setup_subtitle'.tr(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: 24),

          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                RupiahFormatter.format(_monthlyBudget),
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ).animate().scale(delay: 150.ms, duration: 350.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 24),

          // Quick Presets
          Center(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _BudgetChip(
                  amount: 1500000,
                  isSelected: _monthlyBudget == 1500000,
                  onTap: (val) => setState(() {
                    _monthlyBudget = val;
                    _budgetController.text = RupiahFormatter.formatWithoutSymbol(val);
                  }),
                ),
                _BudgetChip(
                  amount: 3000000,
                  isSelected: _monthlyBudget == 3000000,
                  onTap: (val) => setState(() {
                    _monthlyBudget = val;
                    _budgetController.text = RupiahFormatter.formatWithoutSymbol(val);
                  }),
                ),
                _BudgetChip(
                  amount: 5000000,
                  isSelected: _monthlyBudget == 5000000,
                  onTap: (val) => setState(() {
                    _monthlyBudget = val;
                    _budgetController.text = RupiahFormatter.formatWithoutSymbol(val);
                  }),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
          const SizedBox(height: 20),

          TextField(
            controller: _budgetController,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: InputDecoration(
              labelText: 'onboarding.manual_budget_label'.tr(),
              hintText: 'onboarding.manual_budget_hint'.tr(),
              prefixText: _budgetController.text.isEmpty ? null : 'Rp ',
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ),
            ),
            onChanged: (val) {
              final digits = val.replaceAll('.', '').replaceAll(',', '');
              final parsed = double.tryParse(digits);
              setState(() => _monthlyBudget = parsed ?? 0.0);
            },
          ).animate().fadeIn(delay: 250.ms, duration: 300.ms),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _WalletInputRow extends StatelessWidget {
  final IconData icon;
  final String name;
  final String subtitle;
  final TextEditingController controller;
  final Color accentColor;
  final ThemeData theme;

  const _WalletInputRow({
    required this.icon,
    required this.name,
    required this.subtitle,
    required this.controller,
    required this.accentColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              prefixText: 'Rp ',
              prefixStyle: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                fontWeight: FontWeight.bold,
              ),
              filled: true,
              fillColor: theme.colorScheme.surface.withValues(alpha: 0.6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetChip extends StatelessWidget {
  final double amount;
  final bool isSelected;
  final ValueChanged<double> onTap;

  const _BudgetChip({
    required this.amount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      visualDensity: VisualDensity.compact,
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
      label: Text(
        RupiahFormatter.format(amount),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (_) => onTap(amount),
    );
  }
}
