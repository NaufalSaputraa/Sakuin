import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/user_profile_provider.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../services/notifications/notification_service.dart';
import '../../../services/update/app_update_service.dart';
import '../../budget/domain/budget_model.dart';
import '../../budget/providers/budget_providers.dart';
import '../../chat/providers/chat_providers.dart';
import '../../security/presentation/pin_lock_screen.dart';
import '../../security/providers/app_lock_provider.dart';
import '../../subscriptions/providers/subscription_providers.dart';
import '../domain/ai_provider_config.dart';
import '../providers/ai_config_provider.dart';
import 'ai_model_section.dart';
import '../providers/export_import_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _userName = 'settings.default_user_name'.tr();
  String _versionNumber = '';
  String _buildNumber = '';
  bool _billRemindersEnabled = true;
  bool _dailyReviewEnabled = true;
  bool _budgetAlertsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadAppVersion();
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _billRemindersEnabled = prefs.getBool('pref_bill_reminders') ?? true;
        _dailyReviewEnabled = prefs.getBool('pref_daily_review') ?? true;
        _budgetAlertsEnabled = prefs.getBool(AppConstants.budgetAlertsKey) ?? true;
      });
    }
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(AppConstants.userNameKey);
    if (name != null && name.isNotEmpty && mounted) {
      setState(() => _userName = name);
    }
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _versionNumber = info.version;
        _buildNumber = info.buildNumber;
      });
    }
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _userName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('settings.edit_profile_name'.tr()),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'settings.nickname_label'.tr(),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('settings.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await ref.read(userNameProvider.notifier).setName(newName);
                setState(() => _userName = newName);
              }
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: Text('settings.save'.tr()),
          ),
        ],
      ),
    );
  }

  void _showEditBudgetDialog() {
    final budget = ref.read(primaryBudgetProvider).asData?.value;
    final currentAmount = budget?.amount ?? 3000000.0;
    final controller = TextEditingController(
      text: currentAmount.toInt().toString(),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('settings.edit_monthly_budget'.tr()),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'settings.budget_limit_label'.tr(),
            prefixText: 'Rp ',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('settings.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val > 0) {
                final repo = ref.read(budgetRepositoryProvider);
                if (budget != null) {
                  await repo.updateBudget(budget.copyWith(amount: val));
                } else {
                  await repo.createBudget(
                    name: 'settings.monthly_budget_name'.tr(),
                    budgetType: BudgetType.limit,
                    amount: val,
                  );
                }
              }
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: Text('settings.save'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budgetAsync = ref.watch(primaryBudgetProvider);
    final budgetAmount = budgetAsync.asData?.value?.amount ?? 3000000.0;
    final providerName = ref.watch(userNameProvider);
    final displayName = (providerName != null && providerName.isNotEmpty)
        ? providerName
        : _userName;

    final sections = <Widget>[
      // 1. Profile Header Card
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'settings.data_local_subtitle'.tr(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: _showEditNameDialog,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),

      // 2. Financial Management Section
      Text(
        'settings.section_financial'.tr(),
        style: theme.textTheme.titleSmall,
      ),
      const SizedBox(height: 8),

      ListTile(
        leading: const Icon(Icons.account_balance_wallet_outlined),
        title: Text('settings.manage_wallets'.tr()),
        subtitle: Text('settings.manage_wallets_desc'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/wallets'),
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.category_outlined),
        title: Text('settings.manage_categories'.tr()),
        subtitle: Text('settings.manage_categories_desc'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/categories'),
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.savings_outlined),
        title: Text('goals.title'.tr()),
        subtitle: Text('goals.subtitle'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/goals'),
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.handshake_outlined),
        title: Text('settings.manage_debts'.tr()),
        subtitle: Text('settings.manage_debts_desc'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/debts'),
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.track_changes_outlined),
        title: Text('settings.monthly_budget_limit'.tr()),
        subtitle: Text(
          'settings.budget_limit_per_month'.tr(
            namedArgs: {'amount': RupiahFormatter.format(budgetAmount)},
          ),
        ),
        trailing: const Icon(Icons.edit_outlined, size: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: _showEditBudgetDialog,
      ),
      const SizedBox(height: 24),


      // 3. AI & OCR Engine Section
      Text('settings.section_ai'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),

      Consumer(
        builder: (context, ref, _) {
          final aiCfg = ref.watch(aiConfigProvider);
          final colors = context.sakuinColors;
          final isByok = aiCfg.engineMode == AiEngineMode.byok;
          final subtitle = isByok
              ? 'ai_config.settings_tile_byok'.tr(
                  namedArgs: {'model': aiCfg.selectedModelId},
                )
              : 'ai_config.settings_tile_local'.tr(
                  namedArgs: {'model': aiCfg.selectedLocalModelId},
                );

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.borderHairline, width: 1),
            ),
            child: ListTile(
              leading: Icon(
                isByok ? Icons.cloud_outlined : Icons.memory_rounded,
                color: colors.accentPrimary,
              ),
              title: Text('ai_config.settings_tile_title'.tr()),
              subtitle: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onTap: () => context.push(AppRoutes.aiConfig),
            ),
          );
        },
      ),

      const AiModelSection(),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.document_scanner_outlined),
        title: Text('settings.ocr_engine'.tr()),
        subtitle: Text('settings.ocr_engine_desc'.tr()),
        trailing: Chip(
          label: Text('ocr.ready'.tr(), style: const TextStyle(fontSize: 11)),
          backgroundColor: theme.colorScheme.secondaryContainer,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.cleaning_services_outlined),
        title: Text('settings.clear_chat_history'.tr()),
        subtitle: Text('settings.clear_chat_history_desc'.tr()),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () async {
          final chatRepo = ref.read(chatRepositoryProvider);
          await chatRepo.clearHistory();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('settings.chat_cleared_snackbar'.tr())),
            );
          }
        },
      ),
      const SizedBox(height: 4),

      ListTile(
        leading: const Icon(Icons.auto_fix_high_rounded),
        title: Text('settings.smart_rules'.tr()),
        subtitle: Text('settings.smart_rules_desc'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/smart-rules'),
      ),
      const SizedBox(height: 4),
      ListTile(
        leading: const Icon(Icons.subscriptions_rounded),
        title: Text('settings.subscriptions'.tr()),
        subtitle: Text('settings.subscriptions_desc'.tr()),
        trailing: const Icon(Icons.chevron_right_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () => context.push('/subscriptions'),
      ),
      const SizedBox(height: 24),

      // 4. Notifications & Reminders
      Text('settings.section_notifications'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),

      SwitchListTile(
        secondary: const Icon(Icons.notifications_active_outlined),
        title: Text('settings.bill_reminders'.tr()),
        subtitle: Text('settings.bill_reminders_desc'.tr()),
        value: _billRemindersEnabled,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onChanged: (val) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('pref_bill_reminders', val);
          setState(() => _billRemindersEnabled = val);
          final localeCode = context.mounted ? context.locale.languageCode : 'id';
          if (val) {
            final subs = ref.read(watchActiveSubscriptionsProvider).asData?.value ?? [];
            await ref.read(notificationServiceProvider).scheduleSubscriptionReminders(
                  subs,
                  localeCode: localeCode,
                );
          } else {
            final allSubs = ref.read(watchSubscriptionsProvider).asData?.value ?? [];
            await ref.read(notificationServiceProvider).cancelSubscriptionReminders(allSubs);
          }
        },
      ),
      const SizedBox(height: 4),

      SwitchListTile(
        secondary: const Icon(Icons.alarm_on_rounded),
        title: Text('settings.daily_review'.tr()),
        subtitle: Text('settings.daily_review_desc'.tr()),
        value: _dailyReviewEnabled,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onChanged: (val) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('pref_daily_review', val);
          setState(() => _dailyReviewEnabled = val);
          final localeCode = context.mounted ? context.locale.languageCode : 'id';
          if (val) {
            await ref.read(notificationServiceProvider).scheduleDailyReview(
                  localeCode: localeCode,
                );
          } else {
            await ref.read(notificationServiceProvider).cancelNotification(NotificationService.dailyReviewNotificationId);
          }
        },
      ),
      const SizedBox(height: 4),

      SwitchListTile(
        secondary: const Icon(Icons.warning_amber_rounded),
        title: Text('settings.budget_alerts'.tr()),
        subtitle: Text('settings.budget_alerts_desc'.tr()),
        value: _budgetAlertsEnabled,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onChanged: (val) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(AppConstants.budgetAlertsKey, val);
          setState(() => _budgetAlertsEnabled = val);
        },
      ),
      const SizedBox(height: 24),

      // 5. Language & System
      Text('settings.section_language'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),

      ListTile(
        leading: const Icon(Icons.language_rounded),
        title: Text('settings.app_language'.tr()),
        subtitle: Text(
          context.locale.languageCode == 'id'
              ? 'settings.lang_indonesian'.tr()
              : 'settings.lang_english'.tr(),
        ),
        trailing: const Icon(Icons.swap_horiz_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: () {
          final cur = context.locale.languageCode;
          context.setLocale(
            cur == 'id' ? const Locale('en') : const Locale('id'),
          );
        },
      ),
      const SizedBox(height: 24),

      // 4b. Appearance & Accent Color
      Text('settings.section_appearance'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      const _AppearanceSection(),
      const SizedBox(height: 24),

      // 4c. Security & Privacy (App Lock)
      Text('security.section_title'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      Consumer(
        builder: (context, ref, _) {
          final lockState = ref.watch(appLockProvider);
          final lockNotifier = ref.read(appLockProvider.notifier);

          return Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.lock_outline_rounded),
                title: Text('security.app_lock'.tr()),
                subtitle: Text('security.app_lock_desc'.tr()),
                value: lockState.isEnabled,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onChanged: (val) async {
                  if (val) {
                    final ok = await PinLockScreen.showSetup(context);
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('security.pin_enabled_snack'.tr())),
                      );
                    }
                  } else {
                    await lockNotifier.disableLock();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('security.pin_disabled_snack'.tr())),
                      );
                    }
                  }
                },
              ),
              if (lockState.isEnabled) ...[
                const SizedBox(height: 4),
                ListTile(
                  leading: const Icon(Icons.password_rounded),
                  title: Text('security.change_pin'.tr()),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () => PinLockScreen.showSetup(context, isChange: true),
                ),
                if (lockState.canUseBiometric) ...[
                  const SizedBox(height: 4),
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint_rounded),
                    title: Text('security.biometric_unlock'.tr()),
                    subtitle: Text('security.biometric_desc'.tr()),
                    value: lockState.isBiometricEnabled,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onChanged: (val) => lockNotifier.setBiometricEnabled(val),
                  ),
                ],
              ],
            ],
          );
        },
      ),
      const SizedBox(height: 24),

      // 5. Backup & Restore
      Text('settings.section_backup'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),

      const _BackupSection(),
      const SizedBox(height: 24),

      // 6. About Sakuin
      Text('settings.section_about'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),

      ListTile(
        leading: const Icon(Icons.info_outline_rounded),
        title: Text('settings.version'.tr()),
        subtitle: Text(
          _versionNumber.isNotEmpty
              ? 'settings.version_format'.tr(namedArgs: {
                  'version': _versionNumber,
                  'build': _buildNumber,
                })
              : 'settings.version_desc'.tr(),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      const SizedBox(height: 4),
      const _AppUpdateTile(),
      const SizedBox(height: 40),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('settings.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: sections,
      ),
    );
  }
}

class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(exportImportNotifierProvider);
    final notifier = ref.read(exportImportNotifierProvider.notifier);

    return Column(
      children: [
        // Export CSV Button
        ListTile(
          leading: Icon(
            Icons.file_download_outlined,
            color: theme.colorScheme.primary,
          ),
          title: Text('exportImport.exportCsv'.tr()),
          subtitle: Text('exportImport.exportCsvDesc'.tr()),
          trailing: state.isExporting
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(
                      theme.colorScheme.primary,
                    ),
                  ),
                )
              : const Icon(Icons.chevron_right_rounded),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: state.isExporting || state.isImporting
              ? null
              : () => notifier.pickAndExportCsv(),
        ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.1, end: 0),
        const SizedBox(height: 4),

        // Export JSON Button
        ListTile(
              leading: Icon(
                Icons.backup_outlined,
                color: theme.colorScheme.secondary,
              ),
              title: Text('exportImport.exportJson'.tr()),
              subtitle: Text('exportImport.exportJsonDesc'.tr()),
              trailing: state.isExporting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(
                          theme.colorScheme.secondary,
                        ),
                      ),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onTap: state.isExporting || state.isImporting
                  ? null
                  : () => notifier.pickAndExportJson(),
            )
            .animate()
            .fadeIn(duration: 300.ms, delay: 100.ms)
            .slideX(begin: -0.1, end: 0),
        const SizedBox(height: 4),

        // Import Button
        ListTile(
              leading: Icon(
                Icons.file_upload_outlined,
                color: theme.colorScheme.tertiary,
              ),
              title: Text('exportImport.import'.tr()),
              subtitle: Text('exportImport.importDesc'.tr()),
              trailing: state.isImporting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(
                          theme.colorScheme.tertiary,
                        ),
                      ),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onTap: state.isExporting || state.isImporting
                  ? null
                  : () => _showImportConfirmDialog(context, notifier),
            )
            .animate()
            .fadeIn(duration: 300.ms, delay: 200.ms)
            .slideX(begin: -0.1, end: 0),

        // Progress indicator
        if (state.isExporting || state.isImporting) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: state.progress,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(theme.colorScheme.primary),
            borderRadius: BorderRadius.circular(8),
          ).animate().shimmer(duration: 1000.ms),
          const SizedBox(height: 8),
          Text(
            '${(state.isExporting ? 'exportImport.exporting' : 'exportImport.importing').tr()} ${(state.progress * 100).toInt()}%',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],

        // Result message
        if (state.lastResult != null &&
            !state.isExporting &&
            !state.isImporting) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'exportImport.success'.tr(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...state.lastResult!.insertedCounts.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '• ${e.key}: ${e.value}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
                if (state.lastResult!.warnings.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'exportImport.warnings'.tr(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  ...state.lastResult!.warnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '• $w',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: notifier.clearResult,
                    child: Text('common.dismiss'.tr()),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
        ],

        // Error message
        if (state.error != null &&
            !state.isExporting &&
            !state.isImporting) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.error.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: notifier.clearError,
                  child: Text('common.dismiss'.tr()),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0),
        ],
      ],
    );
  }

  void _showImportConfirmDialog(
    BuildContext context,
    ExportImportNotifier notifier,
  ) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.error,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('exportImport.importConfirmTitle'.tr())),
          ],
        ),
        content: Text('exportImport.importConfirmMessage'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.pickAndImport();
            },
            child: Text('exportImport.importConfirmAction'.tr()),
          ),
        ],
      ),
    );
  }
}

// ── Appearance & Accent Color Section ──────────────────────────────

class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection();

  // Rose Pine accent names and their representative primary colors.
  // These match the 12 palettes in rose_pine_colors.dart.
  static const _accents = <_AccentSwatch>[
    _AccentSwatch('default', Color(0xFF6B5CE7), Color(0xFF8B7CF7)),
    _AccentSwatch('rose', Color(0xFFD4687A), Color(0xFFF2A0B0)),
    _AccentSwatch('love', Color(0xFFC9493D), Color(0xFFEB756A)),
    _AccentSwatch('gold', Color(0xFFD4A72C), Color(0xFFF2D06B)),
    _AccentSwatch('iris', Color(0xFF7B6EBF), Color(0xFFB8ACE6)),
    _AccentSwatch('pine', Color(0xFF286983), Color(0xFF5CB8D4)),
    _AccentSwatch('foam', Color(0xFF3ABFA0), Color(0xFF6DDCC5)),
    _AccentSwatch('moss', Color(0xFF56943B), Color(0xFF8ACD6B)),
    _AccentSwatch('coral', Color(0xFFE07A5F), Color(0xFFF0A48C)),
    _AccentSwatch('blush', Color(0xFFBE50A0), Color(0xFFE88FCC)),
    _AccentSwatch('teal', Color(0xFF00796B), Color(0xFF4DB6AC)),
    _AccentSwatch('lavender', Color(0xFF9575CD), Color(0xFFC9A8F0)),
    _AccentSwatch('peach', Color(0xFFEF6C00), Color(0xFFFFAB40)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentState = ref.watch(accentColorProvider);
    final dynamicState = ref.watch(dynamicWallpaperProvider);
    final themeModeState = ref.watch(themeModeProvider);

    return Column(
      children: [
        // Theme Mode Toggle
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.brightness_6_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'settings.theme_mode'.tr(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(
              value: ThemeMode.light,
              label: Text('settings.theme_light'.tr()),
              icon: const Icon(Icons.light_mode_rounded, size: 18),
            ),
            ButtonSegment(
              value: ThemeMode.system,
              label: Text('settings.theme_system'.tr()),
              icon: const Icon(Icons.brightness_auto_rounded, size: 18),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text('settings.theme_dark'.tr()),
              icon: const Icon(Icons.dark_mode_rounded, size: 18),
            ),
          ],
          selected: {themeModeState.mode},
          onSelectionChanged: (selected) {
            ref.read(themeModeProvider.notifier).setMode(selected.first);
          },
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: WidgetStateProperty.all(
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.wallpaper_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'settings.dynamic_wallpaper'.tr(),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'settings.dynamic_wallpaper_desc'.tr(),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: dynamicState.enabled,
                  onChanged: (_) {
                    ref.read(dynamicWallpaperProvider.notifier).toggle();
                  },
                  activeThumbColor: colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Accent Color Label
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'settings.accent_color'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),

        // Accent Color Grid — 4 columns, wrapping
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemCount: _accents.length,
          itemBuilder: (context, index) {
            final swatch = _accents[index];
            final isSelected = accentState.accentName == swatch.name;
            final displayColor =
                isDark ? swatch.darkPrimary : swatch.lightPrimary;

            return GestureDetector(
              onTap: () {
                ref.read(accentColorProvider.notifier).setAccent(swatch.name);
              },
              child: AnimatedScale(
                scale: isSelected ? 1.0 : 0.92,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: displayColor,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                                color: colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: displayColor.withValues(alpha: 0.45),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              color: _contrastIcon(displayColor),
                              size: 20,
                            )
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      swatch.name == 'default'
                          ? 'settings.accent_default'.tr()
                          : swatch.name[0].toUpperCase() +
                              swatch.name.substring(1),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isSelected
                            ? colorScheme.onSurface
                            : colorScheme.onSurface.withValues(alpha: 0.5),
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0);
  }

  /// Returns white or dark icon color depending on the background luminance.
  static Color _contrastIcon(Color bg) {
    return bg.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;
  }
}

class _AccentSwatch {
  final String name;
  final Color lightPrimary;
  final Color darkPrimary;

  const _AccentSwatch(this.name, this.lightPrimary, this.darkPrimary);
}

class _AppUpdateTile extends ConsumerWidget {
  const _AppUpdateTile();

  Future<void> _handleCheckUpdate(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(appUpdateProvider.notifier);
    final res = await notifier.checkForUpdate();
    if (!context.mounted) return;

    res.when(
      success: (info) {
        if (info == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('settings.up_to_date'.tr())),
          );
          return;
        }
        showDialog<void>(
          context: context,
          builder: (ctx) => _UpdateDialog(info: info),
        );
      },
      failure: (err) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${'settings.update_failed'.tr()}: ${err.message}')),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider);
    final available = state.availableUpdate;

    return ListTile(
      leading: state.isChecking
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              available != null
                  ? Icons.system_update_rounded
                  : Icons.update_rounded,
            ),
      title: Text('settings.check_updates'.tr()),
      subtitle: Text(
        available != null
            ? 'settings.update_available'.tr(namedArgs: {'version': available.version})
            : 'settings.check_updates_desc'.tr(),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: state.isChecking ? null : () => _handleCheckUpdate(context, ref),
    );
  }
}

class _UpdateDialog extends ConsumerWidget {
  const _UpdateDialog({required this.info});
  final AppUpdateInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider);
    final pct = (state.downloadProgress * 100).toInt();

    return AlertDialog(
      title: Text('settings.update_available'.tr(namedArgs: {'version': info.version})),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (info.sizeLabel.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${info.assetName} • ${info.sizeLabel}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            if (info.releaseNotes.isNotEmpty)
              Text(info.releaseNotes, style: Theme.of(context).textTheme.bodySmall),
            if (state.isDownloading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: state.downloadProgress > 0 ? state.downloadProgress : null,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 6),
              Text('$pct%', style: Theme.of(context).textTheme.labelSmall),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                state.errorMessage!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: state.isDownloading ? null : () => Navigator.of(context).pop(),
          child: Text('common.cancel'.tr()),
        ),
        FilledButton.icon(
          onPressed: state.isDownloading
              ? null
              : () async {
                  final res = await ref
                      .read(appUpdateProvider.notifier)
                      .downloadAndInstall(info);
                  if (res.isSuccess && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text('settings.download_install'.tr()),
        ),
      ],
    );
  }
}
