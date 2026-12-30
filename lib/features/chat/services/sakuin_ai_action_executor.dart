import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../services/ml/indonesian_regex_parser.dart';
import '../../budget/domain/budget_model.dart';
import '../../budget/providers/budget_providers.dart';
import '../../categories/domain/category_model.dart';
import '../../categories/providers/category_providers.dart';
import '../../debts/domain/debt_model.dart';
import '../../debts/providers/debt_providers.dart';
import '../../goals/domain/goal_model.dart';
import '../../goals/providers/goal_providers.dart';
import '../../smart_rules/domain/smart_rule_model.dart';
import '../../smart_rules/providers/smart_rule_providers.dart';
import '../../subscriptions/domain/subscription_model.dart';
import '../../subscriptions/providers/subscription_providers.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/domain/wallet_model.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../domain/sakuin_ai_action.dart';

class ParsedLlmActionReply {
  const ParsedLlmActionReply({
    required this.cleanText,
    required this.actions,
  });

  final String cleanText;
  final List<SakuinAiAction> actions;
}

class SakuinAiActionExecutor {
  const SakuinAiActionExecutor._();

  static const String aiActionSystemInstructions = '''
You can control Sakuin directly by emitting fenced JSON blocks using the tag `sakuin_action`.
Supported actions (emit zero or more blocks after your short friendly reply):
- `createSmartRule`: {"action":"createSmartRule","name":"Gojek Transport","keyword":"gojek","categoryKey":"transport","walletProvider":"gopay"}
- `toggleSmartRule`: {"action":"toggleSmartRule","id":1,"isActive":false}
- `deleteSmartRule`: {"action":"deleteSmartRule","id":1} (destructive, asks user confirmation)
- `updateMonthlyBudget`: {"action":"updateMonthlyBudget","amount":2000000}
- `createWallet`: {"action":"createWallet","name":"GoPay","provider":"gopay","balance":500000}
- `updateWalletBalance`: {"action":"updateWalletBalance","name":"GoPay","balance":750000}
- `createGoal`: {"action":"createGoal","name":"Laptop","targetAmount":10000000}
- `createDebt`: {"action":"createDebt","personName":"Budi","debtType":"payable","totalAmount":200000}
- `createSubscription`: {"action":"createSubscription","merchant":"Netflix","amount":54000,"period":"monthly"}
- `setThemeMode`: {"action":"setThemeMode","mode":"dark"} (light|dark|system)
- `setAccentColor`: {"action":"setAccentColor","accent":"pine"} (default|rose|love|gold|iris|pine|foam|moss|coral|blush|teal|lavender|peach)
- `setDynamicWallpaper`: {"action":"setDynamicWallpaper","enabled":true}
- `setLanguage`: {"action":"setLanguage","locale":"id"} (en|id)
- `deleteLastTransaction`: {"action":"deleteLastTransaction"} (destructive, asks user confirmation)

Format:
```sakuin_action
{"action":"createSmartRule","name":"Gojek Transport","keyword":"gojek","categoryKey":"transport"}
```
Never invent numbers or IDs not provided by the user or financial context.
''';

  static final RegExp _actionBlockRegex = RegExp(
    r'```sakuin_action\s*([\s\S]*?)```',
    caseSensitive: false,
  );

  /// Extracts fenced `sakuin_action` JSON blocks from an LLM reply.
  static ParsedLlmActionReply parseActionsFromLlmReply(String reply) {
    final actions = <SakuinAiAction>[];
    final cleanText = reply.replaceAllMapped(_actionBlockRegex, (match) {
      final rawJson = (match.group(1) ?? '').trim();
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map<String, dynamic>) {
          final kind = AiActionKind.fromString(decoded['action'] as String?);
          if (kind != null) {
            final summary = _summaryForAction(kind, decoded);
            actions.add(
              SakuinAiAction(
                kind: kind,
                payload: decoded,
                summary: summary,
                requiresConfirmation: kind.isDestructive,
              ),
            );
          }
        }
      } catch (_) {}
      return '';
    }).trim();

    return ParsedLlmActionReply(cleanText: cleanText, actions: actions);
  }

  /// Parses direct Indonesian/English commands offline so Sakuin AI can control
  /// the entire app even without a cloud LLM or downloaded local model.
  static SakuinAiAction? parseDirectCommand(String input) {
    final text = input.trim();
    if (text.isEmpty) return null;
    final lower = text.toLowerCase();

    // Ignore questions so "bukankah budgetku 1.4jt?" stays a query.
    final isQuestion = lower.contains('?') ||
        RegExp(r'\b(bukankah|apakah|kenapa|berapa|what|why|how|is|are|was|were)\b')
            .hasMatch(lower);
    if (isQuestion) return null;

    // 1. Destructive: Delete last transaction (always requires confirmation)
    if (RegExp(r'\b(hapus|delete|remove)\b').hasMatch(lower) &&
        RegExp(r'\b(transaksi|transaction)\b').hasMatch(lower) &&
        RegExp(r'\b(terakhir|last|latest)\b').hasMatch(lower)) {
      return const SakuinAiAction(
        kind: AiActionKind.deleteLastTransaction,
        payload: {},
        summary: 'Delete the most recent transaction',
        requiresConfirmation: true,
      );
    }

    // 2. Smart Rule creation
    if (RegExp(r'\b(smart\s*rule|aturan|rule)\b').hasMatch(lower) &&
        RegExp(r'\b(buat|buatkan|tambah|create|add|set|bikin)\b').hasMatch(lower)) {
      final keyword = _extractSmartRuleKeyword(text);
      final categoryKey = _extractCategoryKey(lower);
      final walletProvider = _extractWalletProvider(lower);
      if (keyword != null && keyword.isNotEmpty) {
        final payload = <String, dynamic>{
          'action': 'createSmartRule',
          'name': 'Auto: ${keyword[0].toUpperCase()}${keyword.substring(1)}',
          'keyword': keyword,
          'categoryKey': ?categoryKey,
          'walletProvider': ?walletProvider,
        };
        return SakuinAiAction(
          kind: AiActionKind.createSmartRule,
          payload: payload,
          summary: _summaryForAction(AiActionKind.createSmartRule, payload),
        );
      }
    }

    // 3. Theme mode
    if (RegExp(r'\b(tema|theme|mode)\b').hasMatch(lower)) {
      if (RegExp(r'\b(gelap|dark)\b').hasMatch(lower)) {
        return const SakuinAiAction(
          kind: AiActionKind.setThemeMode,
          payload: {'mode': 'dark'},
          summary: 'Switch theme to Dark',
        );
      }
      if (RegExp(r'\b(terang|light)\b').hasMatch(lower)) {
        return const SakuinAiAction(
          kind: AiActionKind.setThemeMode,
          payload: {'mode': 'light'},
          summary: 'Switch theme to Light',
        );
      }
      if (RegExp(r'\b(sistem|system|auto)\b').hasMatch(lower)) {
        return const SakuinAiAction(
          kind: AiActionKind.setThemeMode,
          payload: {'mode': 'system'},
          summary: 'Switch theme to System',
        );
      }
    }

    // 4. Dynamic Wallpaper / Material You
    if (RegExp(r'\b(material\s*you|dynamic\s*color|dynamic\s*wallpaper|warna\s*dinamis)\b')
        .hasMatch(lower)) {
      final disable =
          RegExp(r'\b(matikan|nonaktifkan|off|disable|turn\s*off)\b').hasMatch(lower);
      return SakuinAiAction(
        kind: AiActionKind.setDynamicWallpaper,
        payload: {'enabled': !disable},
        summary: disable
            ? 'Disable Material You dynamic color'
            : 'Enable Material You dynamic color',
      );
    }

    // 5. Accent color
    if (RegExp(r'\b(aksen|accent|warna)\b').hasMatch(lower)) {
      const accents = [
        'default',
        'rose',
        'love',
        'gold',
        'iris',
        'pine',
        'foam',
        'moss',
        'coral',
        'blush',
        'teal',
        'lavender',
        'peach',
      ];
      for (final a in accents) {
        if (RegExp('\\b$a\\b').hasMatch(lower)) {
          return SakuinAiAction(
            kind: AiActionKind.setAccentColor,
            payload: {'accent': a},
            summary: 'Change accent color to $a',
          );
        }
      }
    }

    // 6. Language
    if (RegExp(r'\b(bahasa|language|locale)\b').hasMatch(lower)) {
      if (RegExp(r'\b(indonesia|indonesian|id)\b').hasMatch(lower)) {
        return const SakuinAiAction(
          kind: AiActionKind.setLanguage,
          payload: {'locale': 'id'},
          summary: 'Switch language to Bahasa Indonesia',
        );
      }
      if (RegExp(r'\b(inggris|english|en)\b').hasMatch(lower)) {
        return const SakuinAiAction(
          kind: AiActionKind.setLanguage,
          payload: {'locale': 'en'},
          summary: 'Switch language to English',
        );
      }
    }

    // 7. Monthly Budget update
    if (RegExp(r'\b(ubah|ganti|set|atur|update|change|jadikan)\b').hasMatch(lower) &&
        RegExp(r'\b(budget|anggaran|limit)\b').hasMatch(lower)) {
      final parsed = IndonesianRegexParser.parse(text);
      if (parsed.amount != null && parsed.amount! > 0) {
        return SakuinAiAction(
          kind: AiActionKind.updateMonthlyBudget,
          payload: {'amount': parsed.amount!},
          summary: 'Update monthly budget to ${RupiahFormatter.format(parsed.amount!)}',
        );
      }
    }

    // 8. Create wallet / update wallet balance
    if (RegExp(r'\b(dompet|wallet|e-wallet|ewallet)\b').hasMatch(lower) ||
        (RegExp(r'\bsaldo\b').hasMatch(lower) && _extractWalletProvider(lower) != null)) {
      final amount = IndonesianAmountParser.parse(text);
      final provider = _extractWalletProvider(lower);
      if (RegExp(r'\b(tambah|buat|create|add)\b').hasMatch(lower) &&
          provider != null &&
          provider != 'physical' &&
          provider != 'digital') {
        final displayName = _prettyWalletName(provider);
        return SakuinAiAction(
          kind: AiActionKind.createWallet,
          payload: {
            'name': displayName,
            'provider': provider,
            'balance': amount ?? 0.0,
          },
          summary: 'Create wallet $displayName (${RupiahFormatter.format(amount ?? 0)})',
        );
      }
      if (RegExp(r'\b(ubah|ganti|set|update|change)\b').hasMatch(lower) &&
          amount != null &&
          provider != null) {
        final displayName = _prettyWalletName(provider);
        return SakuinAiAction(
          kind: AiActionKind.updateWalletBalance,
          payload: {
            'name': displayName,
            'provider': provider,
            'balance': amount,
          },
          summary: 'Set $displayName balance to ${RupiahFormatter.format(amount)}',
        );
      }
    }

    // 9. Saving Goal creation
    if (RegExp(r'\b(target|goal|tabungan)\b').hasMatch(lower) &&
        RegExp(r'\b(buat|buatkan|tambah|create|add|set)\b').hasMatch(lower)) {
      final amount = IndonesianAmountParser.parse(text);
      if (amount != null && amount > 0) {
        final name = _cleanEntityName(
          text,
          RegExp(
            r'\b(buat|buatkan|tambah|create|add|set|target|tabungan|goal|saving|sebesar|senilai|rp)\b',
            caseSensitive: false,
          ),
        );
        return SakuinAiAction(
          kind: AiActionKind.createGoal,
          payload: {
            'name': name.isNotEmpty ? name : 'Saving Goal',
            'targetAmount': amount,
          },
          summary: 'Create goal $name (${RupiahFormatter.format(amount)})',
        );
      }
    }

    // 10. Debt / Receivable creation
    if (RegExp(r'\b(utang|hutang|piutang|debt|owe)\b').hasMatch(lower)) {
      final amount = IndonesianAmountParser.parse(text);
      if (amount != null && amount > 0) {
        final isReceivable = RegExp(r'\b(piutang|owed\s+to\s+me)\b').hasMatch(lower);
        final person = _cleanEntityName(
          text,
          RegExp(
            r'\b(catat|tambah|buat|log|add|record|utang|hutang|piutang|debt|ke|dari|to|from|rp)\b',
            caseSensitive: false,
          ),
        );
        return SakuinAiAction(
          kind: AiActionKind.createDebt,
          payload: {
            'personName': person.isNotEmpty ? person : 'Contact',
            'debtType': isReceivable ? 'receivable' : 'payable',
            'totalAmount': amount,
          },
          summary:
              'Record ${isReceivable ? 'receivable' : 'debt'} (${person.isNotEmpty ? person : 'Contact'} · ${RupiahFormatter.format(amount)})',
        );
      }
    }

    // 11. Subscription creation
    if (RegExp(r'\b(langganan|subscription|tagihan\s+rutin)\b').hasMatch(lower) &&
        RegExp(r'\b(tambah|buat|create|add|catat)\b').hasMatch(lower)) {
      final amount = IndonesianAmountParser.parse(text);
      if (amount != null && amount > 0) {
        final merchant = _cleanEntityName(
          text,
          RegExp(
            r'\b(tambah|buat|create|add|catat|langganan|subscription|tagihan|rutin|bulanan|monthly|rp)\b',
            caseSensitive: false,
          ),
        );
        return SakuinAiAction(
          kind: AiActionKind.createSubscription,
          payload: {
            'merchant': merchant.isNotEmpty ? merchant : 'Subscription',
            'amount': amount,
            'period': RegExp(r'\b(tahun|tahunan|year|yearly)\b').hasMatch(lower)
                ? 'yearly'
                : 'monthly',
          },
          summary:
              'Add subscription ${merchant.isNotEmpty ? merchant : 'Subscription'} (${RupiahFormatter.format(amount)})',
        );
      }
    }

    return null;
  }

  /// Executes [action] against live Sakuin repositories and Riverpod providers.
  static Future<AiActionExecutionResult> executeAction(
    WidgetRef ref,
    BuildContext context,
    SakuinAiAction action, {
    required bool isEng,
    bool bypassConfirmation = false,
  }) async {
    if (action.requiresConfirmation && !bypassConfirmation) {
      return AiActionExecutionResult(
        success: false,
        message: action.summary,
        pendingConfirmationAction: action,
      );
    }

    try {
      switch (action.kind) {
        case AiActionKind.createSmartRule:
          return await _execCreateSmartRule(ref, action.payload, isEng);
        case AiActionKind.toggleSmartRule:
          final id = (action.payload['id'] as num?)?.toInt();
          final active = action.payload['isActive'] as bool? ?? true;
          if (id == null) {
            return AiActionExecutionResult(
              success: false,
              message: isEng ? 'Missing rule ID.' : 'ID aturan tidak ditemukan.',
            );
          }
          await ref.read(smartRuleRepositoryProvider).toggle(id, active);
          ref.invalidate(smartRulesProvider);
          ref.invalidate(activeSmartRulesProvider);
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '✅ Smart Rule #$id ${active ? 'enabled' : 'disabled'}.'
                : '✅ Smart Rule #$id ${active ? 'diaktifkan' : 'dinonaktifkan'}.',
          );
        case AiActionKind.deleteSmartRule:
          final id = (action.payload['id'] as num?)?.toInt();
          if (id == null) {
            return AiActionExecutionResult(
              success: false,
              message: isEng ? 'Missing rule ID.' : 'ID aturan tidak ditemukan.',
            );
          }
          await ref.read(smartRuleRepositoryProvider).delete(id);
          ref.invalidate(smartRulesProvider);
          ref.invalidate(activeSmartRulesProvider);
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '🗑️ Smart Rule #$id deleted.'
                : '🗑️ Smart Rule #$id dihapus.',
          );
        case AiActionKind.updateMonthlyBudget:
          return await _execUpdateBudget(ref, action.payload, isEng);
        case AiActionKind.createWallet:
          return await _execCreateWallet(ref, action.payload, isEng);
        case AiActionKind.updateWalletBalance:
          return await _execUpdateWalletBalance(ref, action.payload, isEng);
        case AiActionKind.createGoal:
          return await _execCreateGoal(ref, action.payload, isEng);
        case AiActionKind.createDebt:
          return await _execCreateDebt(ref, action.payload, isEng);
        case AiActionKind.createSubscription:
          return await _execCreateSubscription(ref, action.payload, isEng);
        case AiActionKind.setThemeMode:
          final modeStr = ((action.payload['mode'] as String?) ?? 'system').toLowerCase();
          final mode = modeStr == 'dark'
              ? ThemeMode.dark
              : (modeStr == 'light' ? ThemeMode.light : ThemeMode.system);
          await ref.read(themeModeProvider.notifier).setMode(mode);
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '🎨 Theme changed to **${mode.name}**.'
                : '🎨 Tema diubah ke **${mode.name}**.',
          );
        case AiActionKind.setAccentColor:
          final accent = ((action.payload['accent'] as String?) ?? 'default').toLowerCase();
          await ref.read(accentColorProvider.notifier).setAccent(accent);
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '🎨 Accent color changed to **$accent**.'
                : '🎨 Warna aksen diubah ke **$accent**.',
          );
        case AiActionKind.setDynamicWallpaper:
          final target = action.payload['enabled'] as bool? ?? true;
          final current = ref.read(dynamicWallpaperProvider).enabled;
          if (current != target) {
            await ref.read(dynamicWallpaperProvider.notifier).toggle();
          }
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '🎨 Material You dynamic color ${target ? 'enabled' : 'disabled'}.'
                : '🎨 Warna dinamis Material You ${target ? 'diaktifkan' : 'dinonaktifkan'}.',
          );
        case AiActionKind.setLanguage:
          final code = ((action.payload['locale'] as String?) ?? 'en').toLowerCase();
          final locale = Locale(code == 'id' ? 'id' : 'en');
          final easy = EasyLocalization.of(context);
          if (easy != null) {
            await easy.setLocale(locale);
          }
          return AiActionExecutionResult(
            success: true,
            message: code == 'id'
                ? '🌐 Bahasa diubah ke **Bahasa Indonesia**.'
                : '🌐 Language switched to **English**.',
          );
        case AiActionKind.deleteLastTransaction:
          final now = DateTime.now();
          final txRes = await ref
              .read(transactionRepositoryProvider)
              .getByDateRange(DateTime(2000), now.add(const Duration(days: 1)));
          final list = List<TransactionModel>.from(txRes.valueOrNull ?? const [])
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          if (list.isEmpty) {
            return AiActionExecutionResult(
              success: false,
              message: isEng
                  ? 'No transaction found to delete.'
                  : 'Tidak ada transaksi untuk dihapus.',
            );
          }
          final latest = list.first;
          await ref.read(transactionActionsProvider.notifier).deleteTransaction(latest.id);
          await HapticFeedback.mediumImpact();
          return AiActionExecutionResult(
            success: true,
            message: isEng
                ? '🗑️ Deleted **${latest.title}** (${RupiahFormatter.format(latest.amount)}).'
                : '🗑️ Menghapus **${latest.title}** (${RupiahFormatter.format(latest.amount)}).',
          );
      }
    } catch (e) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Action failed: $e' : 'Aksi gagal: $e',
      );
    }
  }

  static Future<AiActionExecutionResult> _execCreateSmartRule(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final keyword = ((payload['keyword'] as String?) ?? '').trim();
    if (keyword.isEmpty) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Keyword is required for a Smart Rule.' : 'Kata kunci wajib ada untuk Smart Rule.',
      );
    }
    final name = ((payload['name'] as String?) ?? 'Auto: $keyword').trim();
    final catKey = ((payload['categoryKey'] as String?) ?? '').trim().toLowerCase();
    final walletProvider = ((payload['walletProvider'] as String?) ?? '').trim().toLowerCase();

    final cats = (await ref.read(categoryRepositoryProvider).getAll()).valueOrNull ??
        const <CategoryModel>[];
    final wallets = (await ref.read(walletRepositoryProvider).getAll()).valueOrNull ??
        const <WalletModel>[];

    RuleAction innerAction;
    String actionLabel;
    if (catKey.isNotEmpty) {
      final cat = cats.where((c) => c.key.toLowerCase() == catKey).firstOrNull;
      if (cat != null) {
        innerAction = RuleAction(
          type: RuleActionType.categorize,
          value: jsonEncode({'categoryId': cat.id}),
        );
        actionLabel = 'category ${cat.key}';
      } else {
        innerAction = RuleAction(
          type: RuleActionType.tag,
          value: jsonEncode({'tag': catKey}),
        );
        actionLabel = 'tag $catKey';
      }
    } else if (walletProvider.isNotEmpty) {
      final w = wallets
          .where((w) =>
              w.provider?.toLowerCase() == walletProvider ||
              w.name.toLowerCase().contains(walletProvider))
          .firstOrNull;
      innerAction = RuleAction(
        type: RuleActionType.wallet,
        value: jsonEncode({'walletId': w?.id ?? (wallets.isNotEmpty ? wallets.first.id : 1)}),
      );
      actionLabel = 'wallet ${w?.name ?? walletProvider}';
    } else {
      innerAction = RuleAction(
        type: RuleActionType.tag,
        value: jsonEncode({'tag': keyword}),
      );
      actionLabel = 'tag $keyword';
    }

    // SmartRuleRepository expects `rule.action.value` to hold serialized RuleAction JSON.
    final storedRule = SmartRuleModel(
      id: 0,
      name: name,
      isActive: true,
      conditions: [
        RuleCondition(
          field: RuleField.title,
          operator: RuleOperator.contains,
          value: keyword,
        ),
      ],
      action: RuleAction(
        type: innerAction.type,
        value: jsonEncode(innerAction.toJson()),
      ),
      priority: 10,
      createdAt: DateTime.now(),
    );

    final res = await ref.read(smartRuleRepositoryProvider).save(storedRule);
    if (res.isFailure) {
      return AiActionExecutionResult(
        success: false,
        message: res.errorOrNull?.message ?? 'Failed to save Smart Rule',
      );
    }
    ref.invalidate(smartRulesProvider);
    ref.invalidate(activeSmartRulesProvider);
    await HapticFeedback.mediumImpact();
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '⚡ **Smart Rule created:** "$name" (contains *"$keyword"* → $actionLabel).'
          : '⚡ **Smart Rule dibuat:** "$name" (mengandung *"$keyword"* → $actionLabel).',
    );
  }

  static Future<AiActionExecutionResult> _execUpdateBudget(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final amount = (payload['amount'] as num?)?.toDouble() ?? 0.0;
    if (amount <= 0) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Invalid budget amount.' : 'Nominal anggaran tidak valid.',
      );
    }
    final budgetRepo = ref.read(budgetRepositoryProvider);
    final active = (await budgetRepo.getActiveBudgets()).valueOrNull ?? const <BudgetModel>[];
    final existing = active.where((b) => b.categoryId == null).firstOrNull ?? active.firstOrNull;
    final res = existing != null
        ? await budgetRepo.updateBudget(existing.copyWith(amount: amount))
        : await budgetRepo.createBudget(
            name: 'Monthly Budget',
            budgetType: BudgetType.limit,
            amount: amount,
            period: 'monthly',
          );
    if (res.isFailure) {
      return AiActionExecutionResult(
        success: false,
        message: res.errorOrNull?.message ?? 'Failed to update budget',
      );
    }
    ref.invalidate(activeBudgetsProvider);
    ref.invalidate(primaryBudgetProvider);
    await HapticFeedback.mediumImpact();
    final formatted = RupiahFormatter.format(amount);
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '✅ **Monthly budget updated** to **$formatted**.'
          : '✅ **Anggaran bulanan diperbarui** menjadi **$formatted**.',
    );
  }

  static Future<AiActionExecutionResult> _execCreateWallet(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final name = ((payload['name'] as String?) ?? 'E-Wallet').trim();
    final provider = (payload['provider'] as String?)?.trim().toLowerCase();
    final balance = (payload['balance'] as num?)?.toDouble() ?? 0.0;
    final repo = ref.read(walletRepositoryProvider);
    final all = (await repo.getAll()).valueOrNull ?? const <WalletModel>[];
    final digitalRoot = all.where((w) => w.isDigital && w.parentId == null).firstOrNull;

    final res = await repo.createWallet(
      name: name,
      walletType: 'digital',
      parentId: digitalRoot?.id,
      provider: provider,
      initialBalance: balance,
    );
    if (res.isFailure) {
      return AiActionExecutionResult(
        success: false,
        message: res.errorOrNull?.message ?? 'Failed to create wallet',
      );
    }
    ref.invalidate(allWalletsProvider);
    await HapticFeedback.mediumImpact();
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '👛 **Wallet added:** **$name** (${RupiahFormatter.format(balance)}).'
          : '👛 **Dompet ditambahkan:** **$name** (${RupiahFormatter.format(balance)}).',
    );
  }

  static Future<AiActionExecutionResult> _execUpdateWalletBalance(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final name = ((payload['name'] as String?) ?? '').trim().toLowerCase();
    final provider = ((payload['provider'] as String?) ?? '').trim().toLowerCase();
    final balance = (payload['balance'] as num?)?.toDouble();
    if (balance == null) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Invalid balance amount.' : 'Nominal saldo tidak valid.',
      );
    }
    final repo = ref.read(walletRepositoryProvider);
    final all = (await repo.getAll()).valueOrNull ?? const <WalletModel>[];
    final target = all.where((w) {
      if (provider.isNotEmpty && w.provider?.toLowerCase() == provider) return true;
      if (name.isNotEmpty && w.name.toLowerCase().contains(name)) return true;
      return false;
    }).firstOrNull;
    if (target == null) {
      return AiActionExecutionResult(
        success: false,
        message: isEng
            ? 'Wallet not found. Try creating it first.'
            : 'Dompet belum ditemukan. Coba tambahkan dulu.',
      );
    }
    await repo.updateWallet(target.copyWith(balance: balance));
    ref.invalidate(allWalletsProvider);
    await HapticFeedback.mediumImpact();
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '👛 **${target.name}** balance updated to **${RupiahFormatter.format(balance)}**.'
          : '👛 Saldo **${target.name}** diperbarui ke **${RupiahFormatter.format(balance)}**.',
    );
  }

  static Future<AiActionExecutionResult> _execCreateGoal(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final name = ((payload['name'] as String?) ?? 'Saving Goal').trim();
    final target = (payload['targetAmount'] as num?)?.toDouble() ?? 0.0;
    if (target <= 0) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Invalid target amount.' : 'Nominal target tidak valid.',
      );
    }
    final now = DateTime.now();
    await ref.read(goalRepositoryProvider).createGoal(
          GoalModel(
            id: 0,
            name: name,
            targetAmount: target,
            createdAt: now,
            updatedAt: now,
          ),
        );
    ref.invalidate(watchGoalsProvider);
    await HapticFeedback.mediumImpact();
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '🎯 **Saving goal created:** **$name** (${RupiahFormatter.format(target)}).'
          : '🎯 **Target tabungan dibuat:** **$name** (${RupiahFormatter.format(target)}).',
    );
  }

  static Future<AiActionExecutionResult> _execCreateDebt(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final person = ((payload['personName'] as String?) ?? 'Contact').trim();
    final type = DebtType.fromString((payload['debtType'] as String?) ?? 'payable');
    final total = (payload['totalAmount'] as num?)?.toDouble() ?? 0.0;
    if (total <= 0) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Invalid amount.' : 'Nominal tidak valid.',
      );
    }
    final now = DateTime.now();
    await ref.read(debtRepositoryProvider).createDebt(
          DebtModel(
            id: 0,
            personName: person,
            debtType: type,
            totalAmount: total,
            paidAmount: 0,
            isSettled: false,
            createdAt: now,
            updatedAt: now,
          ),
        );
    ref.invalidate(watchDebtsProvider);
    await HapticFeedback.mediumImpact();
    final label = type == DebtType.receivable
        ? (isEng ? 'Receivable' : 'Piutang')
        : (isEng ? 'Debt' : 'Utang');
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '🤝 **$label recorded:** **$person** (${RupiahFormatter.format(total)}).'
          : '🤝 **$label dicatat:** **$person** (${RupiahFormatter.format(total)}).',
    );
  }

  static Future<AiActionExecutionResult> _execCreateSubscription(
    WidgetRef ref,
    Map<String, dynamic> payload,
    bool isEng,
  ) async {
    final merchant = ((payload['merchant'] as String?) ?? 'Subscription').trim();
    final amount = (payload['amount'] as num?)?.toDouble() ?? 0.0;
    final period = ((payload['period'] as String?) ?? 'monthly').trim().toLowerCase();
    if (amount <= 0) {
      return AiActionExecutionResult(
        success: false,
        message: isEng ? 'Invalid subscription amount.' : 'Nominal langganan tidak valid.',
      );
    }
    final now = DateTime.now();
    await ref.read(subscriptionRepositoryProvider).upsert(
          SubscriptionModel(
            id: 0,
            merchant: merchant,
            normalizedKey: merchant.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
            amount: amount,
            period: period,
            firstSeen: now,
            lastSeen: now,
            occurrenceCount: 1,
            confidence: 1.0,
            isActive: true,
            isConfirmed: true,
            createdAt: now,
          ),
        );
    ref.invalidate(watchSubscriptionsProvider);
    ref.invalidate(watchActiveSubscriptionsProvider);
    await HapticFeedback.mediumImpact();
    return AiActionExecutionResult(
      success: true,
      message: isEng
          ? '🔁 **Subscription added:** **$merchant** (${RupiahFormatter.format(amount)}/$period).'
          : '🔁 **Langganan ditambahkan:** **$merchant** (${RupiahFormatter.format(amount)}/$period).',
    );
  }

  static String _summaryForAction(AiActionKind kind, Map<String, dynamic> p) {
    switch (kind) {
      case AiActionKind.createSmartRule:
        return 'Create Smart Rule "${p['name'] ?? p['keyword']}" (${p['keyword']} → ${p['categoryKey'] ?? p['walletProvider'] ?? 'tag'})';
      case AiActionKind.toggleSmartRule:
        return 'Toggle Smart Rule #${p['id']} (${p['isActive']})';
      case AiActionKind.deleteSmartRule:
        return 'Delete Smart Rule #${p['id']}';
      case AiActionKind.updateMonthlyBudget:
        return 'Update monthly budget to ${RupiahFormatter.format(((p['amount'] as num?) ?? 0).toDouble())}';
      case AiActionKind.createWallet:
        return 'Create wallet ${p['name']}';
      case AiActionKind.updateWalletBalance:
        return 'Update ${p['name']} balance';
      case AiActionKind.createGoal:
        return 'Create goal ${p['name']}';
      case AiActionKind.createDebt:
        return 'Record debt for ${p['personName']}';
      case AiActionKind.createSubscription:
        return 'Add subscription ${p['merchant']}';
      case AiActionKind.setThemeMode:
        return 'Change theme to ${p['mode']}';
      case AiActionKind.setAccentColor:
        return 'Change accent to ${p['accent']}';
      case AiActionKind.setDynamicWallpaper:
        return '${(p['enabled'] as bool? ?? true) ? 'Enable' : 'Disable'} Material You dynamic color';
      case AiActionKind.setLanguage:
        return 'Switch language to ${p['locale']}';
      case AiActionKind.deleteLastTransaction:
        return 'Delete the most recent transaction';
    }
  }

  static String? _extractSmartRuleKeyword(String text) {
    final quoted = RegExp(r'''["']([^"']+)["']''').firstMatch(text);
    if (quoted != null) return quoted.group(1)!.trim().toLowerCase();

    final explicit = RegExp(
      r'\b(?:kata|keyword)\s+([a-zA-Z0-9._-]+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (explicit != null) return explicit.group(1)!.trim().toLowerCase();

    final m = RegExp(
      r'\b(?:for|untuk|kalau\s+ada)\s+([a-zA-Z0-9._-]+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) return m.group(1)!.trim().toLowerCase();

    return null;
  }

  static String? _extractCategoryKey(String lower) {
    const map = {
      'food': ['food', 'makan', 'makanan', 'minum', 'kopi'],
      'transport': ['transport', 'transportasi', 'ojol', 'gojek', 'grab'],
      'fuel': ['fuel', 'bensin', 'bbm'],
      'pulsa': ['pulsa', 'kuota', 'data'],
      'bills': ['bills', 'tagihan', 'listrik', 'wifi'],
      'housing': ['housing', 'kos', 'kost', 'sewa'],
      'shopping': ['shopping', 'belanja'],
      'health': ['health', 'kesehatan', 'obat'],
      'entertainment': ['entertainment', 'hiburan', 'nonton', 'game'],
      'salary': ['salary', 'gaji'],
      'freelance': ['freelance'],
    };
    for (final entry in map.entries) {
      for (final kw in entry.value) {
        if (RegExp('\\b$kw\\b').hasMatch(lower)) return entry.key;
      }
    }
    return null;
  }

  static String? _extractWalletProvider(String lower) {
    const providers = [
      'gopay',
      'ovo',
      'dana',
      'shopeepay',
      'bca',
      'mandiri',
      'bni',
      'bri',
      'jago',
      'seabank',
      'linkaja',
      'bsi',
      'physical',
      'cash',
      'tunai',
    ];
    for (final p in providers) {
      if (RegExp('\\b$p\\b').hasMatch(lower)) {
        if (p == 'cash' || p == 'tunai') return 'physical';
        return p;
      }
    }
    return null;
  }

  static String _prettyWalletName(String provider) {
    const names = {
      'gopay': 'GoPay',
      'ovo': 'OVO',
      'dana': 'DANA',
      'shopeepay': 'ShopeePay',
      'bca': 'BCA',
      'mandiri': 'Mandiri',
      'bni': 'BNI',
      'bri': 'BRI',
      'jago': 'Bank Jago',
      'seabank': 'SeaBank',
      'linkaja': 'LinkAja',
      'bsi': 'BSI',
      'physical': 'Dompet Fisik',
    };
    return names[provider] ?? provider[0].toUpperCase() + provider.substring(1);
  }

  static String _cleanEntityName(String text, RegExp noiseWords) {
    var s = text.replaceAll(
      RegExp(
        r'(?:rp\.?\s*)?[0-9.,]+\s*(k|rb|ribu|jt|juta|m|miliar|b)?',
        caseSensitive: false,
      ),
      '',
    );
    s = s.replaceAll(noiseWords, '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }
}
