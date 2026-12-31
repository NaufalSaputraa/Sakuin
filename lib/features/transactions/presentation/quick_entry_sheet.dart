import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/result.dart';
import '../../../core/widgets/sakuin_money_text.dart';
import '../../../core/widgets/wallet_monogram_badge.dart';
import '../../../services/ml/parsed_transaction.dart';
import '../../../services/ml/text_parser_service.dart';
import '../../categories/domain/category_model.dart';
import '../../categories/providers/category_providers.dart';
import '../../share/providers/share_import_provider.dart';
import '../../smart_rules/domain/smart_rule_model.dart';
import '../../smart_rules/providers/smart_rule_providers.dart';
import '../../wallets/domain/wallet_model.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../domain/amount_expression_evaluator.dart';
import '../domain/transaction_model.dart';
import '../presentation/receipt_scan_sheet.dart';
import '../presentation/voice_input_sheet.dart';
import '../providers/transaction_providers.dart';
import 'widgets/quick_entry_numpad.dart';

class QuickEntrySheet extends ConsumerStatefulWidget {
  final String? initialText;
  final bool startInNumpadMode;
  final TransactionModel? transaction;
  final ParsedTransaction? initialParsed;

  const QuickEntrySheet({
    super.key,
    this.initialText,
    this.startInNumpadMode = false,
    this.transaction,
    this.initialParsed,
  }) : assert(initialText == null || transaction == null,
            'Cannot open the sheet in both parse and edit mode at once');

  static Future<void> show(
    BuildContext context, {
    String? initialText,
    bool startInNumpadMode = false,
    TransactionModel? transaction,
    ParsedTransaction? initialParsed,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => QuickEntrySheet(
        initialText: initialText,
        startInNumpadMode: startInNumpadMode,
        transaction: transaction,
        initialParsed: initialParsed,
      ),
    );
  }

  @override
  ConsumerState<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends ConsumerState<QuickEntrySheet> {
  late final TextEditingController _textController;
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late final FocusNode _textFocusNode;
  late final FocusNode _titleFocusNode;
  late final FocusNode _noteFocusNode;

  late bool _isNumpadMode;
  bool _hasTextFocus = false;
  String _expression = '';

  TransactionType _transactionType = TransactionType.expense;
  int? _selectedWalletId;
  int? _selectedTransferToWalletId;
  int? _selectedCategoryId;
  double _parsedAmount = 0.0;
  String? _parsedMerchant;
  bool _isLoading = false;
  final String _selectedCurrency = 'IDR';
  DateTime _transactionDate = DateTime.now();

  bool get _isEditMode => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText ?? '');
    _titleController = TextEditingController();
    _noteController = TextEditingController();
    _textFocusNode = FocusNode()..addListener(_onFocusChange);
    _titleFocusNode = FocusNode()..addListener(_onFocusChange);
    _noteFocusNode = FocusNode()..addListener(_onFocusChange);

    _isNumpadMode = widget.startInNumpadMode || _isEditMode;

    final existing = widget.transaction;
    if (existing != null) {
      _transactionType = existing.transactionType;
      _titleController.text = existing.title;
      _noteController.text = existing.description ?? '';
      _parsedAmount = existing.amount;
      _expression = existing.amount.round().toString();
      _selectedWalletId = existing.walletId;
      _selectedTransferToWalletId = existing.transferToWalletId;
      _selectedCategoryId = existing.categoryId;
      _parsedMerchant = existing.merchant;
      _transactionDate = existing.transactionDate;
    }

    if (widget.initialParsed != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyParsed(widget.initialParsed!);
      });
    } else if (widget.initialText != null && widget.initialText!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _triggerParse(widget.initialText!);
      });
    }

    final pendingShare = ref.read(shareImportProvider);
    if (pendingShare.hasPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _applySharedImport(pendingShare);
      });
    }
  }

  void _onFocusChange() {
    final focused = _textFocusNode.hasFocus ||
        _titleFocusNode.hasFocus ||
        _noteFocusNode.hasFocus;
    if (focused != _hasTextFocus && mounted) {
      setState(() => _hasTextFocus = focused);
    }
  }

  @override
  void dispose() {
    _textFocusNode.removeListener(_onFocusChange);
    _titleFocusNode.removeListener(_onFocusChange);
    _noteFocusNode.removeListener(_onFocusChange);
    _textFocusNode.dispose();
    _titleFocusNode.dispose();
    _noteFocusNode.dispose();
    _textController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onNumpadDigit(String digit) {
    setState(() {
      _expression = AmountExpressionEvaluator.appendDigit(_expression, digit);
      _parsedAmount = (AmountExpressionEvaluator.evaluate(_expression) ?? 0.0)
          .clamp(0.0, AmountExpressionEvaluator.maxSafeAmount);
    });
  }

  void _onNumpadOperator(String op) {
    setState(() {
      _expression = AmountExpressionEvaluator.appendOperator(_expression, op);
    });
  }

  void _onNumpadEquals() {
    final evaluated = AmountExpressionEvaluator.evaluate(_expression);
    if (evaluated == null || evaluated < 0) return;
    final clamped = evaluated.clamp(0.0, AmountExpressionEvaluator.maxSafeAmount);
    setState(() {
      _parsedAmount = clamped;
      _expression = clamped == 0 ? '' : clamped.round().toString();
    });
  }

  void _onNumpadBackspace() {
    setState(() {
      _expression = AmountExpressionEvaluator.backspace(_expression);
      _parsedAmount = (AmountExpressionEvaluator.evaluate(_expression) ?? 0.0)
          .clamp(0.0, AmountExpressionEvaluator.maxSafeAmount);
    });
  }

  void _onNumpadClear() {
    setState(() {
      _expression = '';
      _parsedAmount = 0.0;
    });
  }

  void _switchMode(bool numpadMode) {
    if (_isNumpadMode == numpadMode) return;
    HapticFeedback.selectionClick();
    setState(() => _isNumpadMode = numpadMode);
    if (numpadMode) {
      FocusScope.of(context).unfocus();
    } else {
      _textFocusNode.requestFocus();
    }
  }

  void _triggerParse(String text) {
    if (text.trim().isEmpty) return;

    final parser = ref.read(textParserServiceProvider);
    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final categories =
        ref.read(allCategoriesProvider).asData?.value ?? <CategoryModel>[];

    _parseAndUpdate(text, parser, wallets, categories);
  }

  Future<void> _parseAndUpdate(
    String text,
    TextParserService parser,
    List<WalletModel> wallets,
    List<CategoryModel> categories,
  ) async {
    final result = await parser.parseText(text: text);
    if (!mounted) return;

    setState(() {
      _transactionType = result.transactionType;
      _titleController.text = result.title;
      _parsedMerchant = (result.merchant?.trim().isNotEmpty ?? false)
          ? result.merchant!.trim()
          : result.title;

      if (result.amount != null && result.amount! > 0) {
        _parsedAmount = result.amount!;
        _expression = result.amount!.round().toString();
      }

      if (result.categoryKey != null) {
        final match =
            categories.where((c) => c.key == result.categoryKey).firstOrNull;
        if (match != null) {
          _selectedCategoryId = match.id;
        }
      }

      if (result.walletProvider != null) {
        final match = _findMatchingWallet(wallets, result.walletProvider!);
        if (match != null) {
          _selectedWalletId = match.id;
        }
      }
    });
  }

  WalletModel? _findMatchingWallet(
    List<WalletModel> wallets,
    String provider,
  ) {
    return wallets.where((w) {
          if (provider == 'physical') return w.isPhysical;
          if (provider == 'digital') {
            return w.walletType == 'digital' && w.parentId == null;
          }
          return w.provider == provider;
        }).firstOrNull ??
        (provider == 'digital'
            ? wallets.where((w) => w.walletType == 'digital').firstOrNull
            : null);
  }

  Future<void> _submitTransaction() async {
    final amount = _isNumpadMode
        ? (AmountExpressionEvaluator.evaluate(_expression) ?? _parsedAmount)
        : _parsedAmount;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('input.invalid_amount'.tr())),
      );
      return;
    }

    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final walletId =
        _selectedWalletId ?? (wallets.isNotEmpty ? wallets.first.id : null);

    if (walletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('input.select_wallet_first'.tr())),
      );
      return;
    }

    int? transferToId;
    if (_transactionType == TransactionType.transfer) {
      transferToId = _selectedTransferToWalletId ??
          wallets.where((w) => w.id != walletId).firstOrNull?.id;
      if (transferToId == null || transferToId == walletId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('input.different_wallet_required'.tr())),
        );
        return;
      }
    }

    var title = _titleController.text.trim();
    final defaultTxTitle = 'input.default_title'.tr();
    if (title.isEmpty || title == defaultTxTitle || title == 'Transaksi') {
      if (_transactionType == TransactionType.transfer) {
        final toWallet = wallets.where((w) => w.id == transferToId).firstOrNull;
        title = toWallet != null
            ? 'input.transfer_to_title'.tr(namedArgs: {'wallet': toWallet.name})
            : 'input.type_transfer'.tr();
      } else {
        title = defaultTxTitle;
      }
    }
    final noteText = _noteController.text.trim();

    int? finalCategoryId =
        _transactionType == TransactionType.transfer ? null : _selectedCategoryId;
    var finalWalletId = walletId;

    if (!_isEditMode && _transactionType != TransactionType.transfer) {
      final merchant = (_parsedMerchant?.trim().isNotEmpty ?? false)
          ? _parsedMerchant!.trim()
          : (_textController.text.trim().isNotEmpty
              ? _textController.text.trim()
              : title);
      final evaluation = await ref.read(
        smartRuleEvaluationProvider(
          (
            merchant: merchant,
            title: title,
            amount: amount,
            categoryId: _selectedCategoryId,
          ),
        ).future,
      );

      if (evaluation.hasMatch && evaluation.action != null) {
        final action = evaluation.action!;
        if (action.type == RuleActionType.categorize) {
          final actionData = _parseActionValue(action.value);
          final categoryId = actionData['categoryId'] as int?;
          if (categoryId != null) {
            finalCategoryId = categoryId;
          }
        } else if (action.type == RuleActionType.wallet) {
          final actionData = _parseActionValue(action.value);
          final walletProvider = actionData['walletProvider'] as String?;
          if (walletProvider != null) {
            final match = wallets.where((w) {
              if (walletProvider == 'physical') return w.isPhysical;
              return w.provider == walletProvider;
            }).firstOrNull;
            if (match != null) {
              finalWalletId = match.id;
            }
          }
        }
      }
    }

    setState(() => _isLoading = true);

    final merchantForTx = (_parsedMerchant?.trim().isNotEmpty ?? false)
        ? _parsedMerchant!.trim()
        : title;

    final Result<int, AppError> result;
    if (_isEditMode) {
      result =
          await ref.read(transactionActionsProvider.notifier).updateTransaction(
                id: widget.transaction!.id,
                walletId: finalWalletId,
                categoryId: finalCategoryId,
                amount: amount,
                transactionType: _transactionType,
                title: title,
                description: noteText.isEmpty ? null : noteText,
                merchant: merchantForTx,
                transferToWalletId:
                    _transactionType == TransactionType.transfer
                        ? transferToId
                        : null,
                transactionDate: _transactionDate,
                currency: _selectedCurrency,
              );
    } else {
      result =
          await ref.read(transactionActionsProvider.notifier).createTransaction(
                walletId: finalWalletId,
                categoryId: finalCategoryId,
                amount: amount,
                transactionType: _transactionType,
                title: title,
                description: noteText.isEmpty ? null : noteText,
                merchant: merchantForTx,
                sourceInput: _isNumpadMode ? 'manual' : 'text_parse',
                rawInput: _textController.text.trim(),
                transferToWalletId:
                    _transactionType == TransactionType.transfer
                        ? transferToId
                        : null,
                transactionDate: _transactionDate,
                currency: _selectedCurrency,
              );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.isSuccess) {
      await HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${'input.transaction_saved'.tr()} ${RupiahFormatter.format(amount)}',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'input.save_failed'
                .tr(namedArgs: {'error': result.errorOrNull?.message ?? ''}),
          ),
        ),
      );
    }
  }

  Map<String, dynamic> _parseActionValue(String value) {
    try {
      return Map<String, dynamic>.from(jsonDecode(value));
    } catch (_) {
      return {};
    }
  }

  Future<void> _pickTransactionDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _transactionDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _transactionDate.hour,
          _transactionDate.minute,
          _transactionDate.second,
        );
      });
    }
  }

  String _formatDateChipLabel(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _transactionDate.year,
      _transactionDate.month,
      _transactionDate.day,
    );
    if (selected == today) return 'input.today'.tr();
    if (selected == today.subtract(const Duration(days: 1))) {
      return 'input.yesterday'.tr();
    }
    try {
      return DateFormat('dd MMM yyyy', context.locale.languageCode)
          .format(_transactionDate);
    } catch (_) {
      return DateFormat('dd MMM yyyy').format(_transactionDate);
    }
  }

  Future<void> _confirmAndDeleteTransaction() async {
    final existing = widget.transaction;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('input.delete_transaction'.tr()),
        content: Text(
          'common.delete_confirm'.tr(namedArgs: {'name': existing.title}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    final res = await ref
        .read(transactionActionsProvider.notifier)
        .deleteTransaction(existing.id);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isSuccess) {
      await HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('input.transaction_deleted'.tr())),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'input.save_failed'
                .tr(namedArgs: {'error': res.errorOrNull?.message ?? ''}),
          ),
        ),
      );
    }
  }

  Future<void> _openOcr() async {
    final parsed = await ReceiptScanSheet.show(context);
    if (parsed != null && mounted) {
      _applyParsed(parsed);
    }
  }

  Future<void> _openVoice() async {
    final parsed = await VoiceInputSheet.show(context);
    if (parsed != null && mounted) {
      _applyParsed(parsed);
    }
  }

  void _applyParsed(ParsedTransaction parsed) {
    final categories =
        ref.read(allCategoriesProvider).asData?.value ?? <CategoryModel>[];
    final wallets =
        ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];

    setState(() {
      _transactionType = parsed.transactionType;
      _titleController.text = parsed.title;
      _parsedMerchant = (parsed.merchant?.trim().isNotEmpty ?? false)
          ? parsed.merchant!.trim()
          : parsed.title;

      if (parsed.amount != null && parsed.amount! > 0) {
        _parsedAmount = parsed.amount!;
        _expression = parsed.amount!.round().toString();
      }

      if (parsed.categoryKey != null) {
        final match =
            categories.where((c) => c.key == parsed.categoryKey).firstOrNull;
        if (match != null) _selectedCategoryId = match.id;
      }

      if (parsed.walletProvider != null) {
        final match = _findMatchingWallet(wallets, parsed.walletProvider!);
        if (match != null) _selectedWalletId = match.id;
      }
    });
  }

  void _applySharedImport(ShareImportState shareState) {
    final parsed = shareState.parsed;
    if (parsed == null) return;

    setState(() {
      _textController.text = shareState.sharedText ?? _textController.text;
    });
    _applyParsed(parsed);

    ref.read(shareImportProvider.notifier).consume();
  }

  Color _activeTypeColor(SakuinThemeColors colors) {
    switch (_transactionType) {
      case TransactionType.income:
        return colors.income;
      case TransactionType.transfer:
        return colors.accentPrimary;
      case TransactionType.expense:
        return colors.expense;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    ref.listen<ShareImportState>(shareImportProvider, (prev, next) {
      if (next.hasPending && next.sharedText != prev?.sharedText) {
        _applySharedImport(next);
      }
    });

    final wallets =
        ref.watch(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final categories = ref
            .watch(
              _transactionType == TransactionType.income
                  ? incomeCategoriesProvider
                  : expenseCategoriesProvider,
            )
            .asData
            ?.value ??
        <CategoryModel>[];

    if (_selectedWalletId == null && wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }

    final showCustomNumpad =
        _isNumpadMode && !_hasTextFocus && bottomInset == 0;
    final activeTypeColor = _activeTypeColor(colors);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      padding: EdgeInsets.only(
        top: 10,
        left: 20,
        right: 20,
        bottom: 16 + (showCustomNumpad ? 0 : bottomInset),
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _buildHeaderRow(theme, colors),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTypeRow(theme, colors, wallets),
                  const SizedBox(height: 12),
                  if (_isNumpadMode)
                    _buildNumpadDisplayCard(colors, activeTypeColor)
                  else
                    _buildAiTextInputCard(theme, colors, activeTypeColor),
                  const SizedBox(height: 10),
                  _buildTitleAndNoteCard(theme, colors),
                  const SizedBox(height: 12),
                  _buildWalletAndCategorySection(theme, colors, wallets, categories),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isLoading ? null : _submitTransaction,
            style: FilledButton.styleFrom(
              backgroundColor: colors.accentPrimary,
              foregroundColor: colors.accentOnPrimary,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.accentOnPrimary,
                    ),
                  )
                : Text(_isEditMode ? 'common.update'.tr() : 'input.confirm'.tr()),
          ),
          if (_isEditMode) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _confirmAndDeleteTransaction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                foregroundColor: colors.expense,
                side: BorderSide(color: colors.expense.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text('input.delete_transaction'.tr()),
            ),
          ],
          if (showCustomNumpad) ...[
            const SizedBox(height: 12),
            QuickEntryNumpad(
              onDigit: _onNumpadDigit,
              onOperator: _onNumpadOperator,
              onEquals: _onNumpadEquals,
              onBackspace: _onNumpadBackspace,
              onClear: _onNumpadClear,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderRow(ThemeData theme, SakuinThemeColors colors) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _isEditMode ? 'common.update'.tr() : 'input.quick_entry_title'.tr(),
            style: theme.textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 168),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _ModeTogglePill(
              key: const Key('entry_mode_toggle'),
              isNumpadMode: _isNumpadMode,
              onSelect: _switchMode,
            ),
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          onPressed: _isLoading ? null : _openVoice,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
          padding: EdgeInsets.zero,
          icon: Icon(Icons.mic_none_rounded, size: 20, color: colors.textSecondary),
          tooltip: 'voice.tapToSpeak'.tr(),
        ),
        IconButton(
          onPressed: _isLoading ? null : _openOcr,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
          padding: EdgeInsets.zero,
          icon: Icon(
            Icons.document_scanner_outlined,
            size: 20,
            color: colors.textSecondary,
          ),
          tooltip: 'ocr.cameraTitle'.tr(),
        ),
      ],
    );
  }

  Widget _buildTypeRow(
    ThemeData theme,
    SakuinThemeColors colors,
    List<WalletModel> wallets,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _TypePill(
            label: 'input.type_expense'.tr(),
            isSelected: _transactionType == TransactionType.expense,
            color: colors.expense,
            onTap: () => setState(() {
              _transactionType = TransactionType.expense;
              if (_titleController.text == 'input.type_transfer'.tr() ||
                  _titleController.text == 'Transfer') {
                _titleController.clear();
              }
            }),
          ),
          const SizedBox(width: 6),
          _TypePill(
            label: 'input.type_income'.tr(),
            isSelected: _transactionType == TransactionType.income,
            color: colors.income,
            onTap: () => setState(() {
              _transactionType = TransactionType.income;
              if (_titleController.text == 'input.type_transfer'.tr() ||
                  _titleController.text == 'Transfer') {
                _titleController.clear();
              }
            }),
          ),
          const SizedBox(width: 6),
          _TypePill(
            label: 'input.type_transfer'.tr(),
            isSelected: _transactionType == TransactionType.transfer,
            color: colors.accentPrimary,
            onTap: () => setState(() {
              _transactionType = TransactionType.transfer;
              final activeSource = _selectedWalletId ??
                  (wallets.isNotEmpty ? wallets.first.id : null);
              if (_selectedTransferToWalletId == null ||
                  _selectedTransferToWalletId == activeSource) {
                _selectedTransferToWalletId =
                    wallets.where((w) => w.id != activeSource).firstOrNull?.id;
              }
              if (_titleController.text.isEmpty ||
                  _titleController.text == 'Transaksi' ||
                  _titleController.text == 'input.default_title'.tr()) {
                _titleController.text = 'input.type_transfer'.tr();
              }
            }),
          ),
          const SizedBox(width: 6),
          ActionChip(
            avatar: Icon(
              Icons.calendar_today_rounded,
              size: 13,
              color: colors.accentOnContainer,
            ),
            label: Text(
              _formatDateChipLabel(context),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.accentOnContainer,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            labelPadding: const EdgeInsets.only(left: 2, right: 4),
            backgroundColor: colors.accentContainer,
            side: BorderSide.none,
            visualDensity: VisualDensity.compact,
            onPressed: _pickTransactionDate,
          ),
        ],
      ),
    );
  }

  Widget _buildNumpadDisplayCard(
    SakuinThemeColors colors,
    Color activeTypeColor,
  ) {
    final showExpr = AmountExpressionEvaluator.hasOperator(_expression);
    return GestureDetector(
      key: const Key('numpad_amount_display'),
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.borderHairline, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (showExpr) ...[
              Text(
                AmountExpressionEvaluator.formatDisplay(_expression),
                style: SakuinTypography.microIndex(colors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'input.amount'.tr(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: SakuinMoneyText(
                      amount: _parsedAmount,
                      fontSize: 30,
                      displayFont: true,
                      color: activeTypeColor,
                      respectPrivacy: false,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiTextInputCard(
    ThemeData theme,
    SakuinThemeColors colors,
    Color activeTypeColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStrong, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _textController,
            focusNode: _textFocusNode,
            autofocus: true,
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'input.placeholder'.tr(),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textMuted,
              ),
            ),
            onChanged: _triggerParse,
            onSubmitted: _triggerParse,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'input.amount'.tr(),
                style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
              SakuinMoneyText(
                amount: _parsedAmount,
                fontSize: 18,
                displayFont: true,
                color: activeTypeColor,
                respectPrivacy: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTitleAndNoteCard(ThemeData theme, SakuinThemeColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderHairline, width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${'input.title'.tr()}: ',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
              Expanded(
                child: TextField(
                  controller: _titleController,
                  focusNode: _titleFocusNode,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'input.default_title'.tr(),
                  ),
                ),
              ),
            ],
          ),
          Divider(height: 14, color: colors.borderHairline),
          TextField(
            controller: _noteController,
            focusNode: _noteFocusNode,
            minLines: 1,
            maxLines: 2,
            style: theme.textTheme.bodySmall,
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: 'input.note'.tr(),
              prefixIcon: Icon(
                Icons.notes_rounded,
                size: 16,
                color: colors.textMuted,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 24,
                minHeight: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletAndCategorySection(
    ThemeData theme,
    SakuinThemeColors colors,
    List<WalletModel> wallets,
    List<CategoryModel> categories,
  ) {
    if (_transactionType == TransactionType.transfer) {
      final activeSourceId =
          _selectedWalletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
      final availableTargets =
          wallets.where((w) => w.id != activeSourceId).toList();
      final targetId =
          _selectedTransferToWalletId ?? availableTargets.firstOrNull?.id;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('input.transfer_from'.tr(), style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          _buildWalletStrip(
            wallets: wallets,
            selectedId: activeSourceId,
            onSelect: (w) => setState(() {
              _selectedWalletId = w.id;
              if (_selectedTransferToWalletId == w.id) {
                _selectedTransferToWalletId =
                    wallets.where((x) => x.id != w.id).firstOrNull?.id;
              }
            }),
          ),
          const SizedBox(height: 12),
          Text('input.transfer_to'.tr(), style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          _buildWalletStrip(
            wallets: availableTargets,
            selectedId: targetId,
            onSelect: (w) => setState(() => _selectedTransferToWalletId = w.id),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('input.wallet'.tr(), style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        _buildWalletStrip(
          wallets: wallets,
          selectedId:
              _selectedWalletId ?? (wallets.isNotEmpty ? wallets.first.id : null),
          onSelect: (w) => setState(() => _selectedWalletId = w.id),
        ),
        const SizedBox(height: 12),
        Text('input.category'.tr(), style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final c = categories[index];
              final isSelected = _selectedCategoryId == c.id;
              final localeCode = context.locale.languageCode;
              return ChoiceChip(
                label: Text('${c.icon} ${c.localizedName(localeCode)}'),
                selected: isSelected,
                selectedColor: colors.accentContainer,
                onSelected: (selected) {
                  setState(() => _selectedCategoryId = selected ? c.id : null);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWalletStrip({
    required List<WalletModel> wallets,
    required int? selectedId,
    required ValueChanged<WalletModel> onSelect,
  }) {
    final colors = context.sakuinColors;
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: wallets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final w = wallets[index];
          return ChoiceChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WalletMonogramBadge(
                  name: w.name,
                  provider: w.provider,
                  isPhysical: w.isPhysical,
                  size: 20,
                  borderRadius: 6,
                ),
                const SizedBox(width: 6),
                Text(w.name),
              ],
            ),
            selected: selectedId == w.id,
            selectedColor: colors.accentContainer,
            onSelected: (selected) {
              if (selected) onSelect(w);
            },
          );
        },
      ),
    );
  }
}

class _ModeTogglePill extends StatelessWidget {
  final bool isNumpadMode;
  final ValueChanged<bool> onSelect;

  const _ModeTogglePill({
    super.key,
    required this.isNumpadMode,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.bgSubtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment('input.mode_numpad'.tr(), isNumpadMode, () => onSelect(true), colors),
          _segment('input.mode_ai'.tr(), !isNumpadMode, () => onSelect(false), colors),
        ],
      ),
    );
  }

  Widget _segment(
    String label,
    bool active,
    VoidCallback onTap,
    SakuinThemeColors colors,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? colors.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? colors.accentPrimary : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? colors.sealOnPrimary : color,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
