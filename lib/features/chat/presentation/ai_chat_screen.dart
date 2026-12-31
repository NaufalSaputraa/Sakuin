import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import '../domain/chat_message_model.dart';
import '../../../core/providers/navigation_providers.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../budget/domain/budget_model.dart';
import '../../budget/providers/budget_providers.dart';
import '../../categories/domain/category_model.dart';
import '../../categories/providers/category_providers.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/presentation/quick_entry_sheet.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/domain/wallet_model.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../../services/llm/byok_chat_service.dart';
import '../../../services/ml/parsed_transaction.dart';
import '../../../services/ml/text_parser_service.dart';
import '../../../services/llm/model_repository.dart';
import '../../settings/domain/ai_provider_config.dart';
import '../../settings/providers/ai_config_provider.dart';
import '../domain/sakuin_ai_action.dart';
import '../providers/chat_providers.dart';
import '../providers/gemma_chat_provider.dart';
import '../services/sakuin_ai_action_executor.dart';
import 'widgets/chat_batch_preview_card.dart';
import 'widgets/chat_markdown_text.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _isSavingBatch = false;
  List<ParsedTransaction> _pendingBatch = [];
  SakuinAiAction? _pendingAction;
  Timer? _scrollTimer;

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isActionIntent(String text) {
    final lower = text.toLowerCase();
    final actionVerbs = RegExp(
      r'\b(catat|catatkan|masukkan|tambahkan|simpan|beli|bayar|isi|record|add|log|spend|paid)\b',
      caseSensitive: false,
    );
    final hasNumber = RegExp(r'\d+').hasMatch(text);
    return (actionVerbs.hasMatch(lower) && hasNumber) || lower.startsWith('1.') || lower.startsWith('-');
  }

  bool _isEnglish(String text) {
    final lower = text.toLowerCase();
    final idKeywords = RegExp(
      r'\b(ubah|ganti|atur|bulanan|jadi|saldo|dompet|pengeluaran|uang|juta|ribu|berapa|cek|catat|catatkan|saya|aku|kamu|bulan|ini|anggaran|hemat|rekap|saran|bukankah|apakah)\b',
    );
    if (idKeywords.hasMatch(lower)) return false;
    final engKeywords = RegExp(r'\b(how|what|my|budget|spend|spent|record|balance|money|please|can|you|advice|tips|update|change|set)\b');
    return engKeywords.hasMatch(lower);
  }

  void _scrollToBottom() {
    void jumpOrAnimate() {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      jumpOrAnimate();
      _scrollTimer?.cancel();
      _scrollTimer = Timer(const Duration(milliseconds: 80), () {
        if (mounted) jumpOrAnimate();
      });
    });
  }

  Future<void> _handleSend(String query) async {
    final text = query.trim();
    if (text.isEmpty) return;

    final chatRepo = ref.read(chatRepositoryProvider);
    _controller.clear();

    // 1. Save User Message to Database
    await chatRepo.addMessage(content: text, isUser: true);
    _scrollToBottom();

    setState(() {
      _isTyping = true;
    });

    final snapshot = await _loadLiveFinancialSnapshot();
    final isEng = _isEnglish(text);

    // 2a. Direct Full App Control Command (Smart Rules, Wallets, Budgets, Goals, Debts, Subscriptions, Settings)
    final directAction = SakuinAiActionExecutor.parseDirectCommand(text);
    if (directAction != null && mounted) {
      if (directAction.requiresConfirmation) {
        setState(() {
          _pendingAction = directAction;
          _isTyping = false;
        });
        _scrollToBottom();
        return;
      }
      final execRes = await SakuinAiActionExecutor.executeAction(
        ref,
        context,
        directAction,
        isEng: isEng,
      );
      await chatRepo.addMessage(content: execRes.message, isUser: false);
      if (mounted) setState(() => _isTyping = false);
      _scrollToBottom();
      return;
    }

    // 2b. Transaction Action Intent: Parse & preview before saving
    if (_isActionIntent(text)) {
      final parser = ref.read(textParserServiceProvider);
      final batchResults = await parser.parseBatchText(text: text);
      final validItems = batchResults
          .where((item) => item.amount != null && item.amount! > 0)
          .toList();

      if (validItems.isNotEmpty) {
        if (mounted) {
          setState(() {
            _pendingBatch = validItems;
            _isTyping = false;
          });
        }
        _scrollToBottom();
        return;
      }
    }

    // 3. Conversational: use BYOK Cloud if configured, else on-device Gemma if READY, else rule-based fallback.
    String response;
    final aiConfig = ref.read(aiConfigProvider);
    final financialContext = _buildFinancialContext(snapshot);

    if (aiConfig.engineMode == AiEngineMode.byok && aiConfig.hasApiKey) {
      final byokService = ref.read(byokChatServiceProvider);
      final apiKey = await byokService.readApiKey(aiConfig.provider);
      if (apiKey != null && apiKey.isNotEmpty) {
        final byokResult = await byokService.generateReply(
          config: aiConfig,
          apiKey: apiKey,
          userPrompt: text,
          financialContext: financialContext,
        );
        response = byokResult.when(
          success: (res) => res.text,
          failure: (err) {
            final fallback = _ruleBasedResponse(
              text: text,
              isEng: isEng,
              snapshot: snapshot,
            );
            final prefix = isEng
                ? '⚠️ *BYOK (${aiConfig.selectedModelId}) failed: ${err.message}. Answering from your local data:*\n\n'
                : '⚠️ *BYOK (${aiConfig.selectedModelId}) gagal: ${err.message}. Menjawab dari data lokalmu:*\n\n';
            return '$prefix$fallback';
          },
        );
      } else {
        response = _ruleBasedResponse(
          text: text,
          isEng: isEng,
          snapshot: snapshot,
        );
      }
    } else {
      var activeLocalId = aiConfig.selectedLocalModelId;
      var modelState = ref.read(gemmaChatNotifierProvider).modelState;
      if (modelState != ModelState.ready) {
        final existingId =
            await ref.read(modelRepositoryProvider).findDownloadedModelId();
        if (existingId != null && existingId != activeLocalId) {
          activeLocalId = existingId;
          await ref
              .read(aiConfigProvider.notifier)
              .setSelectedLocalModel(existingId);
          await ref
              .read(gemmaChatNotifierProvider.notifier)
              .setActiveModel(existingId);
          modelState = ref.read(gemmaChatNotifierProvider).modelState;
        }
      }
      if (modelState == ModelState.ready) {
        final gemma = ref.read(gemmaChatNotifierProvider.notifier);
        final reply = await gemma.generate(
          userPrompt: text,
          financialContext: financialContext,
        );
        if (reply.isNotEmpty) {
          response = reply;
        } else {
          final err = ref.read(gemmaChatNotifierProvider).error;
          final fallback = _ruleBasedResponse(
            text: text,
            isEng: isEng,
            snapshot: snapshot,
            activeModelLabel: activeLocalId,
            modelState: ModelState.error,
          );
          final prefix = isEng
              ? '⚠️ *Local model ($activeLocalId) failed: ${err ?? 'unknown error'}.*\n\n'
              : '⚠️ *Model lokal ($activeLocalId) gagal: ${err ?? 'error tidak diketahui'}.*\n\n';
          response = '$prefix$fallback';
        }
      } else {
        response = _ruleBasedResponse(
          text: text,
          isEng: isEng,
          snapshot: snapshot,
          activeModelLabel: activeLocalId,
          modelState: modelState,
        );
      }
    }

    // 4. Execute any `sakuin_action` blocks emitted by BYOK/Local LLM
    final parsedActions = SakuinAiActionExecutor.parseActionsFromLlmReply(response);
    response = parsedActions.cleanText;
    if (parsedActions.actions.isNotEmpty && mounted) {
      final results = <String>[];
      for (final act in parsedActions.actions) {
        if (act.requiresConfirmation) {
          setState(() => _pendingAction = act);
        } else {
          final execRes = await SakuinAiActionExecutor.executeAction(
            ref,
            context,
            act,
            isEng: isEng,
          );
          results.add(execRes.message);
        }
      }
      if (results.isNotEmpty) {
        response = [
          if (response.isNotEmpty) response,
          ...results,
        ].join('\n\n');
      }
    }

    if (response.isNotEmpty) {
      await chatRepo.addMessage(content: response, isUser: false);
    }
    if (mounted) setState(() => _isTyping = false);
    _scrollToBottom();
  }

  Future<void> _savePendingBatch() async {
    if (_pendingBatch.isEmpty || _isSavingBatch) return;
    setState(() => _isSavingBatch = true);

    final wallets = (await ref.read(walletRepositoryProvider).getAll()).valueOrNull ?? <WalletModel>[];
    final categories = (await ref.read(categoryRepositoryProvider).getAll()).valueOrNull ?? <CategoryModel>[];
    final chatRepo = ref.read(chatRepositoryProvider);
    final createdTitles = <String>[];
    double totalBatch = 0.0;

    for (final item in _pendingBatch) {
      if (item.amount == null || item.amount! <= 0) continue;

      int? walletId;
      final targetProvider = item.walletProvider?.trim().toLowerCase();
      if (targetProvider != null && targetProvider.isNotEmpty) {
        final match = wallets.where((w) {
          if (targetProvider == 'physical') return w.isPhysical;
          if (targetProvider == 'digital') {
            return w.walletType == 'digital' && w.parentId == null;
          }
          return w.provider?.toLowerCase() == targetProvider ||
              w.name.toLowerCase() == targetProvider;
        }).firstOrNull ??
            (targetProvider == 'digital'
                ? wallets.where((w) => w.walletType == 'digital').firstOrNull
                : null);
        if (match != null) walletId = match.id;
      }
      walletId ??= (wallets.isNotEmpty ? wallets.first.id : 1);

      int? categoryId;
      final targetCatKey = item.categoryKey?.trim().toLowerCase();
      if (targetCatKey != null && targetCatKey.isNotEmpty) {
        final match = categories
            .where((c) => c.key.toLowerCase() == targetCatKey)
            .firstOrNull;
        if (match != null) categoryId = match.id;
      }

      final res = await ref.read(transactionActionsProvider.notifier).createTransaction(
            walletId: walletId,
            categoryId: categoryId,
            amount: item.amount!,
            transactionType: item.transactionType,
            title: item.title,
            merchant: (item.merchant?.trim().isNotEmpty ?? false)
                ? item.merchant!.trim()
                : item.title,
            sourceInput: 'ai_chat',
            rawInput: item.rawInput,
          );

      if (res.isSuccess) {
        createdTitles.add('• ${item.title}: ${RupiahFormatter.format(item.amount!)}');
        totalBatch += item.amount!;
      }
    }

    if (createdTitles.isNotEmpty) {
      await HapticFeedback.mediumImpact();
      final isEng = mounted &&
          (Localizations.maybeLocaleOf(context)?.languageCode ?? 'id') == 'en';
      final reply = isEng
          ? '✅ **Successfully recorded ${createdTitles.length} transaction(s)** (Total: **${RupiahFormatter.format(totalBatch)}**):\n\n${createdTitles.join("\n")}\n\nYour balance and budget limits have been updated.'
          : '✅ **Berhasil mencatat ${createdTitles.length} transaksi** (Total: **${RupiahFormatter.format(totalBatch)}**):\n\n${createdTitles.join("\n")}\n\nSaldo dompet dan anggaran bulananmu telah diperbarui.';
      await chatRepo.addMessage(content: reply, isUser: false);
    }

    if (mounted) {
      setState(() {
        _pendingBatch = [];
        _isSavingBatch = false;
      });
    }
    _scrollToBottom();
  }

  Future<void> _editPendingBatchItem(int index) async {
    if (index < 0 || index >= _pendingBatch.length) return;
    final item = _pendingBatch[index];
    await QuickEntrySheet.show(context, initialParsed: item);
    if (mounted) {
      setState(() {
        _pendingBatch = List<ParsedTransaction>.from(_pendingBatch)..removeAt(index);
      });
    }
  }

  Future<void> _cancelPendingBatch() async {
    setState(() => _pendingBatch = []);
    await ref.read(chatRepositoryProvider).addMessage(
          content: 'chat.cancelled_batch'.tr(),
          isUser: false,
        );
    _scrollToBottom();
  }

  Future<_LiveFinancialSnapshot> _loadLiveFinancialSnapshot() async {
    final walletsRes = await ref.read(walletRepositoryProvider).getAll();
    final activeWallets = (walletsRes.valueOrNull ?? const <WalletModel>[])
        .where((w) => w.isActive)
        .toList();
    final totalBalance =
        activeWallets.fold<double>(0.0, (sum, w) => sum + w.balance);

    final budgetsRes = await ref.read(budgetRepositoryProvider).getActiveBudgets();
    final activeBudgets = budgetsRes.valueOrNull ?? const <BudgetModel>[];
    final activeGlobalBudget = activeBudgets
            .where((b) => b.categoryId == null)
            .firstOrNull ??
        activeBudgets.firstOrNull;
    final hasBudget = activeGlobalBudget != null;
    final limit = activeGlobalBudget?.amount ?? 3000000.0;

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    final txRes = await ref
        .read(transactionRepositoryProvider)
        .getByDateRange(startOfMonth, endOfMonth);
    final monthTx = txRes.valueOrNull ?? const <TransactionModel>[];

    double income = 0.0;
    double expense = 0.0;
    for (final tx in monthTx) {
      if (tx.isIncome) {
        income += tx.amountBase;
      } else if (tx.isExpense) {
        expense += tx.amountBase;
      }
    }

    final sortedRecent = List<TransactionModel>.from(monthTx)
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

    return _LiveFinancialSnapshot(
      wallets: activeWallets,
      totalBalance: totalBalance,
      activeGlobalBudget: activeGlobalBudget,
      hasBudget: hasBudget,
      limit: limit,
      income: income,
      expense: expense,
      remainingBudget: limit - expense,
      recentTransactions: sortedRecent.take(5).toList(),
    );
  }

  String _buildFinancialContext(_LiveFinancialSnapshot snapshot) {
    final buf = StringBuffer()
      ..writeln('Financial facts (absolute, do not contradict):')
      ..writeln('- Total Balance: Rp ${snapshot.totalBalance.toStringAsFixed(0)}');

    if (snapshot.wallets.isNotEmpty) {
      buf.writeln('- Wallets:');
      for (final w in snapshot.wallets) {
        buf.writeln('  - ${w.name}: Rp ${w.balance.toStringAsFixed(0)}');
      }
    }

    final budgetLabel = snapshot.hasBudget ? 'configured by user' : 'default';
    buf
      ..writeln('- Monthly Income: Rp ${snapshot.income.toStringAsFixed(0)}')
      ..writeln('- Monthly Expense: Rp ${snapshot.expense.toStringAsFixed(0)}')
      ..writeln(
        '- Budget Limit ($budgetLabel): Rp ${snapshot.limit.toStringAsFixed(0)}',
      )
      ..writeln(
        '- Remaining Budget: Rp ${snapshot.remainingBudget.toStringAsFixed(0)}',
      );

    if (snapshot.recentTransactions.isNotEmpty) {
      buf.writeln('- Recent Transactions This Month:');
      for (final tx in snapshot.recentTransactions) {
        final sign = tx.isIncome ? '+' : (tx.isExpense ? '-' : '');
        buf.writeln(
          '  - ${tx.title}: ${sign}Rp ${tx.amountBase.toStringAsFixed(0)}',
        );
      }
    }

    return buf.toString();
  }

  String _ruleBasedResponse({
    required String text,
    required bool isEng,
    required _LiveFinancialSnapshot snapshot,
    String? activeModelLabel,
    ModelState? modelState,
  }) {
    final totalBalance = snapshot.totalBalance;
    final income = snapshot.income;
    final expense = snapshot.expense;
    final limit = snapshot.limit;
    final remainingBudget = snapshot.remainingBudget;
    final lower = text.toLowerCase();
    final isIdentityOrGreeting = RegExp(
      r'\b(kamu\s+model\s+apa|model\s+apa|siapa\s+kamu|kamu\s+siapa|halo|hai|hello|hi|what\s+model|which\s+model|who\s+are\s+you)\b',
    ).hasMatch(lower);

    if (isIdentityOrGreeting) {
      final label = activeModelLabel ?? 'local';
      final stateText = modelState?.name ?? 'notDownloaded';
      if (isEng) {
        return 'I am currently running in **Offline Rule-Based mode** (no active LLM loaded yet). '
            'Your selected local model (**$label**) is currently **$stateText**.\n\n'
            'Go to **Settings → AI Engine & BYOK** to select/download a ready local model or enable **BYOK Cloud**.';
      }
      return 'Saat ini saya berjalan dalam **mode Offline Rule-Based** (belum ada model LLM aktif yang terhubung). '
          'Model lokal terpilih (**$label**) sedang berstatus **$stateText**.\n\n'
          'Buka **Setelan → AI Engine & BYOK** untuk memilih/mengunduh model lokal yang siap pakai atau mengaktifkan **BYOK Cloud**.';
    }

    final walletLines = snapshot.wallets
        .where((w) => w.balance != 0 || snapshot.wallets.length <= 5)
        .map((w) => '• ${w.name}: **${RupiahFormatter.format(w.balance)}**')
        .join('\n');

    if (isEng) {
      if (lower.contains('balance') || lower.contains('money') || lower.contains('how much') || lower.contains('wallet')) {
        final base = 'Your total active balance is **${RupiahFormatter.format(totalBalance)}** across your wallets.';
        return walletLines.isNotEmpty ? '$base\n\n$walletLines' : base;
      } else if (lower.contains('budget') || lower.contains('safe') || lower.contains('limit')) {
        if (expense > limit) {
          return '⚠️ **Budget Alert:** You have spent **${RupiahFormatter.format(expense)}**, which exceeds your monthly limit of **${RupiahFormatter.format(limit)}**. We advise reducing non-essential spending.';
        } else {
          return '✅ **Budget on Track!** You have spent **${RupiahFormatter.format(expense)}** out of your **${RupiahFormatter.format(limit)}** limit. You have **${RupiahFormatter.format(remainingBudget)}** remaining this month.';
        }
      } else if (lower.contains('tips') || lower.contains('advice') || lower.contains('save')) {
        return '💡 **Sakuin AI Financial Advice:**\n1. Follow the 50/30/20 rule: 50% Needs, 30% Wants, 20% Savings.\n2. Regularly log small daily micro-expenses (coffee, parking) to prevent hidden leaks.';
      } else {
        return '📊 **Monthly Overview:**\n- Income: **+${RupiahFormatter.format(income)}**\n- Expenses: **-${RupiahFormatter.format(expense)}**\n- Total Balance: **${RupiahFormatter.format(totalBalance)}**\n- Remaining Budget: **${RupiahFormatter.format(remainingBudget)}**';
      }
    } else {
      if (lower.contains('saldo') || lower.contains('uang') || lower.contains('dompet') || lower.contains('berapa')) {
        final base = 'Total saldomu saat ini adalah **${RupiahFormatter.format(totalBalance)}** yang tersimpan di dompet fisik dan e-wallet digitalmu.';
        return walletLines.isNotEmpty ? '$base\n\n$walletLines' : base;
      } else if (lower.contains('anggaran') || lower.contains('budget') || lower.contains('aman') || lower.contains('status') || lower.contains('limit')) {
        if (expense > limit) {
          return '⚠️ **Peringatan Anggaran:** Pengeluaranmu (**${RupiahFormatter.format(expense)}**) telah melebihi batas bulanan (**${RupiahFormatter.format(limit)}**). Tahan pengeluaran hiburan dan belanja non-primer.';
        } else {
          return '✅ **Anggaran Sangat Aman!** Kamu baru memakai **${RupiahFormatter.format(expense)}** dari batas **${RupiahFormatter.format(limit)}**. Sisa dana yang bisa kamu gunakan bulan ini: **${RupiahFormatter.format(remainingBudget)}**.';
        }
      } else if (lower.contains('saran') || lower.contains('tips') || lower.contains('nasihat') || lower.contains('hemat') || lower.contains('insight')) {
        return '💡 **Insight & Nasihat Keuangan Sakuin AI:**\n1. **Pantau Kategori Terbesar**: Cek tab Analytics untuk melihat kategori pengeluaran teratasmu.\n2. **Manfaatkan Dual Wallet**: Pisahkan uang operasional di Dompet Digital (GoPay/OVO) dan tabungan darurat di Dompet Fisik/Bank.\n3. **Cepat Catat**: Cukup ketik daftar pengeluaranmu di sini atau via Smart Input Bar kapan saja.';
      } else if (lower.contains('ringkasan') || lower.contains('rekap') || lower.contains('laporan')) {
        return '📊 **Rekap Keuangan Bulan Ini:**\n- Pemasukan: **+${RupiahFormatter.format(income)}**\n- Pengeluaran: **-${RupiahFormatter.format(expense)}**\n- Saldo Aktif: **${RupiahFormatter.format(totalBalance)}**\n- Sisa Anggaran: **${RupiahFormatter.format(remainingBudget)}**';
      } else {
        return 'Saya telah menganalisis catatan keuanganmu: Saldo aktifmu **${RupiahFormatter.format(totalBalance)}** dengan sisa anggaran **${RupiahFormatter.format(remainingBudget)}**.\n\nKamu bisa bertanya saran finansial atau langsung menyuruh saya mencatat transaksi (contoh: *"catatkan makan siang 25rb gopay dan bensin 50rb"*).';
      }
    }
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('chat.delete_history_title'.tr()),
        content: Text('chat.delete_history_desc'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final chatRepo = ref.read(chatRepositoryProvider);
              await chatRepo.clearHistory();
              // Add fresh welcome message
              await chatRepo.addMessage(
                content: 'chat.welcome_reset'.tr(),
                isUser: false,
              );
            },
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final messagesAsync = ref.watch(chatMessagesStreamProvider);
    final modelState = ref.watch(gemmaChatNotifierProvider).modelState;
    final aiConfig = ref.watch(aiConfigProvider);
    final colors = context.sakuinColors;
    final isByokActive =
        aiConfig.engineMode == AiEngineMode.byok && aiConfig.hasApiKey;
    final isEngLocale =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'id') == 'en';
    final statusBadgeText = isByokActive
        ? 'BYOK · ${aiConfig.selectedModelId}'
        : '${isEngLocale ? 'Local' : 'Lokal'} · ${aiConfig.selectedLocalModelId}';
    final wallets = ref.watch(allWalletsProvider).asData?.value ?? const <WalletModel>[];
    final categories = ref.watch(allCategoriesProvider).asData?.value ?? const <CategoryModel>[];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: colors.accentContainer,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: colors.accentOnContainer,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sakuin AI',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  InkWell(
                    onTap: () => context.push(AppRoutes.aiConfig),
                    borderRadius: BorderRadius.circular(6),
                    child: Text(
                      statusBadgeText,
                      style: SakuinTypography.microIndex(colors.accentPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'ai_config.title'.tr(),
            onPressed: () => context.push(AppRoutes.aiConfig),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'chat.clear_tooltip'.tr(),
            onPressed: _showClearHistoryDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!isByokActive && modelState != ModelState.ready)
              _ModelStatusBanner(state: modelState),
            // Quick Prompts Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _QuickPromptChip(
                    text: '📝 ${'chat.quick_log_list'.tr()}',
                    onTap: () => _handleSend('chat.quick_log_prompt'.tr()),
                  ),
                  const SizedBox(width: 8),
                  _QuickPromptChip(
                    text: '📊 ${'chat.quick_recap'.tr()}',
                    onTap: () => _handleSend('chat.quick_recap_prompt'.tr()),
                  ),
                  const SizedBox(width: 8),
                  _QuickPromptChip(
                    text: '💡 ${'chat.quick_tips'.tr()}',
                    onTap: () => _handleSend('chat.quick_tips_prompt'.tr()),
                  ),
                  const SizedBox(width: 8),
                  _QuickPromptChip(
                    text: '🛡️ ${'chat.quick_budget'.tr()}',
                    onTap: () => _handleSend('chat.quick_budget_prompt'.tr()),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Messages Stream from SQLite
            Expanded(
              child: messagesAsync.when(
                data: (messages) {
                  if (messages.isEmpty) {
                    return _buildEmptyState(context, theme);
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      return _MessageBubble(
                        message: msg,
                        isDark: isDark,
                        onDelete: () async {
                          final chatRepo = ref.read(chatRepositoryProvider);
                          await chatRepo.deleteMessage(msg.id);
                        },
                      );
                    },
                  );
                },
                loading: () => const ShimmerLoadingSection(section: ShimmerSection.chatMessages),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),

            if (_isTyping)
              Padding(
                padding: const EdgeInsets.only(left: 20, bottom: 8),
                    child: Row(
                      children: [
                        Text(
                          'chat.processing'.tr(),
                          style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
              ),

            if (_pendingAction != null)
              _PendingActionConfirmCard(
                action: _pendingAction!,
                onCancel: () => setState(() => _pendingAction = null),
                onConfirm: () async {
                  final act = _pendingAction!;
                  setState(() => _pendingAction = null);
                  final isEng =
                      (Localizations.maybeLocaleOf(context)?.languageCode ?? 'id') == 'en';
                  final execRes = await SakuinAiActionExecutor.executeAction(
                    ref,
                    context,
                    act,
                    isEng: isEng,
                    bypassConfirmation: true,
                  );
                  await ref
                      .read(chatRepositoryProvider)
                      .addMessage(content: execRes.message, isUser: false);
                  _scrollToBottom();
                },
              ),

            if (_pendingBatch.isNotEmpty)
              ChatBatchPreviewCard(
                items: _pendingBatch,
                wallets: wallets,
                categories: categories,
                localeCode:
                    Localizations.maybeLocaleOf(context)?.languageCode ?? 'id',
                isSaving: _isSavingBatch,
                onSaveAll: _savePendingBatch,
                onCancel: _cancelPendingBatch,
                onEditItem: _editPendingBatchItem,
              ),

            // Bottom Input Bar
            Container(
              margin: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom > 0
                    ? 0.0
                    : floatingNavDockClearance,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      decoration: InputDecoration(
                        hintText: 'chat.input_hint'.tr(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      ),
                      onSubmitted: _handleSend,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _handleSend(_controller.text),
                    icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    final suggestions = [
      'chat.prompt_1'.tr(),
      'chat.prompt_2'.tr(),
      'chat.prompt_3'.tr(),
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 38,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'chat.empty_title'.tr(),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'chat.empty_desc'.tr(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suggestions.map((s) {
                return ActionChip(
                  avatar: Icon(Icons.arrow_forward_rounded, size: 14, color: theme.colorScheme.primary),
                  label: Text(s, style: const TextStyle(fontSize: 12)),
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onPressed: () {
                    _controller.text = s;
                    _handleSend(s);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isDark;
  final VoidCallback onDelete;

  const _MessageBubble({
    required this.message,
    required this.isDark,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return GestureDetector(
      onLongPress: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('chat.delete_message_title'.tr()),
            content: Text('chat.delete_message_desc'.tr()),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('common.cancel'.tr()),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onDelete();
                },
                child: Text('common.delete'.tr()),
              ),
            ],
          ),
        );
      },
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.85,
          ),
          decoration: BoxDecoration(
            color: isUser
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 18),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                  ),
          ),
          child: ChatMarkdownText(
            text: message.content,
            style: TextStyle(
              color: isUser
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickPromptChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _QuickPromptChip({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ActionChip(
      label: Text(text),
      onPressed: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      side: BorderSide(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
      ),
      backgroundColor: theme.colorScheme.surface,
    );
  }
}

class _ModelStatusBanner extends StatelessWidget {
  const _ModelStatusBanner({required this.state});
  final ModelState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isError = state == ModelState.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: isError
          ? theme.colorScheme.errorContainer.withValues(alpha: 0.3)
          : theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            size: 18,
            color: isError ? theme.colorScheme.error : theme.colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'llm.notDownloadedBanner'.tr(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isError ? theme.colorScheme.error : theme.colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.push('/settings'),
            child: Text('llm.downloadButton'.tr()),
          ),
        ],
      ),
    );
  }
}

class _LiveFinancialSnapshot {
  final List<WalletModel> wallets;
  final double totalBalance;
  final BudgetModel? activeGlobalBudget;
  final bool hasBudget;
  final double limit;
  final double income;
  final double expense;
  final double remainingBudget;
  final List<TransactionModel> recentTransactions;

  const _LiveFinancialSnapshot({
    required this.wallets,
    required this.totalBalance,
    required this.activeGlobalBudget,
    required this.hasBudget,
    required this.limit,
    required this.income,
    required this.expense,
    required this.remainingBudget,
    required this.recentTransactions,
  });
}

class _PendingActionConfirmCard extends StatelessWidget {
  const _PendingActionConfirmCard({
    required this.action,
    required this.onConfirm,
    required this.onCancel,
  });

  final SakuinAiAction action;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  action.summary,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onCancel,
                child: Text('common.cancel'.tr()),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                child: Text('chat.confirm_action'.tr()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
