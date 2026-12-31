import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/llm/model_repository.dart';
import '../../../services/llm/gemma_llm_service.dart';
import '../../categories/providers/category_providers.dart';
import '../../settings/providers/ai_config_provider.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/providers/wallet_providers.dart';

/// A single turn in the on-device conversation (for context/history tracking).
class ChatTurn {
  const ChatTurn({required this.role, required this.text});

  final String role; // 'user' | 'assistant'
  final String text;
}

/// UI-facing state for the AI model download + chat lifecycle.
class GemmaChatState {
  const GemmaChatState({
    required this.modelState,
    this.downloadProgress = 0.0,
    this.downloadedMB = 0,
    this.totalMB = 0,
    this.isGenerating = false,
    this.error,
    this.history = const [],
  });

  final ModelState modelState;
  final double downloadProgress; // 0.0 .. 1.0
  final int downloadedMB;
  final int totalMB;
  final bool isGenerating;
  final String? error;
  final List<ChatTurn> history;

  factory GemmaChatState.initial(ModelState state) => GemmaChatState(modelState: state);

  GemmaChatState copyWith({
    ModelState? modelState,
    double? downloadProgress,
    int? downloadedMB,
    int? totalMB,
    bool? isGenerating,
    String? error,
    bool clearError = false,
    List<ChatTurn>? history,
  }) {
    return GemmaChatState(
      modelState: modelState ?? this.modelState,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadedMB: downloadedMB ?? this.downloadedMB,
      totalMB: totalMB ?? this.totalMB,
      isGenerating: isGenerating ?? this.isGenerating,
      error: clearError ? null : (error ?? this.error),
      history: history ?? this.history,
    );
  }
}

/// Notifier coordinating model download state and on-device generation.
class GemmaChatNotifier extends Notifier<GemmaChatState> {
  late final ModelRepository _repo;
  bool _disposed = false;

  @override
  GemmaChatState build() {
    _disposed = false;
    _repo = ref.watch(modelRepositoryProvider);
    ref.onDispose(() => _disposed = true);

    // Keep modelState (and progress/error snapshots) in sync with the repository stream.
    ref.listen<AsyncValue<ModelState>>(modelStateStreamProvider, (_, next) {
      next.whenData((s) {
        if (_disposed) return;
        state = state.copyWith(
          modelState: s,
          downloadedMB: (_repo.lastDownloadedBytes / (1024 * 1024)).round(),
          totalMB: (_repo.lastTotalBytes / (1024 * 1024)).round(),
          downloadProgress: _repo.lastTotalBytes > 0
              ? (_repo.lastDownloadedBytes / _repo.lastTotalBytes).clamp(0.0, 1.0)
              : 0.0,
          error: s == ModelState.error ? _repo.lastError : null,
          clearError: s != ModelState.error,
        );
      });
    });

    final progressSub = _repo.progressStream.listen((p) {
      if (_disposed) return;
      state = state.copyWith(
        downloadedMB: (p.downloaded / (1024 * 1024)).round(),
        totalMB: (p.total / (1024 * 1024)).round(),
        downloadProgress: p.total > 0 ? (p.downloaded / p.total).clamp(0.0, 1.0) : 0.0,
      );
    });
    ref.onDispose(progressSub.cancel);

    ref.listen<String>(
      aiConfigProvider.select((c) => c.selectedLocalModelId),
      (_, nextId) {
        if (!_disposed && nextId != _repo.activeSpec.id) {
          setActiveModel(nextId);
        }
      },
    );

    final initialModelId = ref.read(aiConfigProvider).selectedLocalModelId;
    if (initialModelId != _repo.activeSpec.id) {
      Future.microtask(() {
        if (!_disposed) setActiveModel(initialModelId);
      });
    }

    return GemmaChatState.initial(_repo.currentState).copyWith(
      downloadedMB: (_repo.lastDownloadedBytes / (1024 * 1024)).round(),
      totalMB: (_repo.lastTotalBytes / (1024 * 1024)).round(),
      downloadProgress: _repo.lastTotalBytes > 0
          ? (_repo.lastDownloadedBytes / _repo.lastTotalBytes).clamp(0.0, 1.0)
          : 0.0,
    );
  }

  Future<void> setActiveModel(String modelId) async {
    await _repo.setActiveModel(modelId);
    if (_disposed) return;
    state = state.copyWith(
      modelState: _repo.currentState,
      downloadedMB: (_repo.lastDownloadedBytes / (1024 * 1024)).round(),
      totalMB: (_repo.lastTotalBytes / (1024 * 1024)).round(),
      downloadProgress: _repo.lastTotalBytes > 0
          ? (_repo.lastDownloadedBytes / _repo.lastTotalBytes).clamp(0.0, 1.0)
          : 0.0,
      clearError: true,
    );
  }

  Future<void> startDownload() async {
    state = state.copyWith(clearError: true);
    await GemmaLlmService.clearCrashMark(_repo.activeSpec.id);
    if (_disposed) return;
    final result = await _repo.startDownload(
      onProgress: (received, total) {
        if (_disposed) return;
        final totalMb = (total / (1024 * 1024)).round();
        final receivedMb = (received / (1024 * 1024)).round();
        final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        state = state.copyWith(
          downloadedMB: receivedMb,
          totalMB: totalMb,
          downloadProgress: progress,
        );
      },
    );
    if (_disposed) return;
    if (result.isFailure && _repo.currentState == ModelState.error) {
      state = state.copyWith(error: result.errorOrNull?.message);
    }
  }

  Future<void> pauseDownload() async {
    await _repo.pauseDownload();
    if (_disposed) return;
    state = state.copyWith(
      modelState: ModelState.paused,
      downloadedMB: (_repo.lastDownloadedBytes / (1024 * 1024)).round(),
      totalMB: (_repo.lastTotalBytes / (1024 * 1024)).round(),
      downloadProgress: _repo.lastTotalBytes > 0
          ? (_repo.lastDownloadedBytes / _repo.lastTotalBytes).clamp(0.0, 1.0)
          : 0.0,
      clearError: true,
    );
  }

  Future<void> cancelDownload() async {
    await _repo.cancelDownload();
    if (_disposed) return;
    state = state.copyWith(
      modelState: ModelState.notDownloaded,
      downloadProgress: 0.0,
      downloadedMB: 0,
      clearError: true,
    );
  }

  Future<void> deleteModel() async {
    ref.read(gemmaLlmServiceProvider).dispose();
    await GemmaLlmService.clearCrashMark(_repo.activeSpec.id);
    await _repo.deleteModel();
    if (_disposed) return;
    state = state.copyWith(
      modelState: ModelState.notDownloaded,
      downloadProgress: 0.0,
      downloadedMB: 0,
      clearError: true,
    );
  }

  Future<void> refreshModelState() async {
    await _repo.refreshModelState();
  }

  /// Generates a response using the on-device Gemma model.
  /// Handles tool calls (e.g. addBatchTransactions) with a friendly confirmation.
  Future<String> generate({
    required String userPrompt,
    required String financialContext,
  }) async {
    state = state.copyWith(isGenerating: true, clearError: true);
    final service = ref.read(gemmaLlmServiceProvider);
    final recentTurns = state.history.length > 2
        ? state.history.sublist(state.history.length - 2)
        : state.history;
    final historyBuf = StringBuffer();
    if (recentTurns.isNotEmpty) {
      historyBuf.writeln('\nRecent chat:');
      for (final turn in recentTurns) {
        final compact = turn.text.replaceAll('\n', ' ').trim();
        final snippet = compact.length > 200 ? '${compact.substring(0, 200)}...' : compact;
        historyBuf.writeln('${turn.role == 'user' ? 'User' : 'AI'}: $snippet');
      }
    }
    final fullPrompt = '$financialContext$historyBuf\n\nUser question: $userPrompt';
    final result = await service.generateResponse(userPrompt: fullPrompt);
    if (_disposed) return '';
    state = state.copyWith(isGenerating: false);

    return result.when(
      success: (text) async {
        // Tool calling: Gemma returns "__TOOL__:{json}" for DB edits
        if (text.startsWith('__TOOL__:')) {
          final jsonStr = text.substring('__TOOL__:'.length);
          try {
            final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
            final tool = decoded['tool'] as String?;
            final args = decoded['args'] as Map<String, dynamic>?;
            if (tool == 'addBatchTransactions' && args != null) {
              final txs = (args['transactions'] as List).cast<Map<String, dynamic>>();
              final repo = ref.read(transactionRepositoryProvider);
              final walletRepo = ref.read(walletRepositoryProvider);
              final categoryRepo = ref.read(categoryRepositoryProvider);
              final walletsResult = await walletRepo.getAll();
              final wallets = walletsResult.valueOrNull ?? [];
              int added = 0;
              for (final tx in txs) {
                final amount = (tx['amount'] as num).toDouble();
                final category = tx['category'] as String? ?? 'other_expense';
                final title = tx['title'] as String? ?? 'Transaksi';
                final walletHint = (tx['wallet'] as String?)?.trim().toLowerCase();
                final matchedWallet = (walletHint != null && walletHint.isNotEmpty)
                    ? wallets.where((w) {
                        if (walletHint == 'physical' || walletHint == 'cash' || walletHint == 'tunai') {
                          return w.isPhysical;
                        }
                        return w.provider?.toLowerCase() == walletHint ||
                            w.name.toLowerCase() == walletHint;
                      }).firstOrNull
                    : null;
                final targetWalletId = matchedWallet?.id ?? (wallets.isNotEmpty ? wallets.first.id : 1);
                final catResult = await categoryRepo.getByKey(category);
                final cat = catResult.valueOrNull;
                await repo.createTransaction(
                  walletId: targetWalletId,
                  categoryId: cat?.id,
                  amount: amount,
                  title: title,
                  transactionType: TransactionType.expense,
                );
                added++;
              }
              final friendly =
                  'Siap! $added pengeluaran sudah aku tambahkan 🙏 (${txs.map((e) => e['title']).join(', ')}). Mau aku ringkas pengeluaran hari ini?';
              state = state.copyWith(
                history: [
                  ...state.history,
                  ChatTurn(role: 'user', text: userPrompt),
                  ChatTurn(role: 'assistant', text: friendly),
                ],
              );
              return friendly;
            } else if (tool == 'addTransaction' && args != null) {
              final repo = ref.read(transactionRepositoryProvider);
              final walletRepo = ref.read(walletRepositoryProvider);
              final categoryRepo = ref.read(categoryRepositoryProvider);
              final walletsResult = await walletRepo.getAll();
              final wallets = walletsResult.valueOrNull ?? [];
              final walletHint = (args['wallet'] as String?)?.trim().toLowerCase();
              final matchedWallet = (walletHint != null && walletHint.isNotEmpty)
                  ? wallets.where((w) {
                      if (walletHint == 'physical' || walletHint == 'cash' || walletHint == 'tunai') {
                        return w.isPhysical;
                      }
                      return w.provider?.toLowerCase() == walletHint ||
                          w.name.toLowerCase() == walletHint;
                    }).firstOrNull
                  : null;
              final targetWalletId = matchedWallet?.id ?? (wallets.isNotEmpty ? wallets.first.id : 1);
              final amount = (args['amount'] as num).toDouble();
              final category = args['category'] as String? ?? 'other_expense';
              final title = args['title'] as String? ?? 'Transaksi';
              final catResult = await categoryRepo.getByKey(category);
              final cat = catResult.valueOrNull;
              await repo.createTransaction(
                walletId: targetWalletId,
                categoryId: cat?.id,
                amount: amount,
                title: title,
                transactionType: TransactionType.expense,
              );
              final friendly = 'Berhasil! "$title" Rp ${amount.toStringAsFixed(0)} sudah aku catat di $category ✨';
              state = state.copyWith(
                history: [
                  ...state.history,
                  ChatTurn(role: 'user', text: userPrompt),
                  ChatTurn(role: 'assistant', text: friendly),
                ],
              );
              return friendly;
            }
          } catch (e) {
            // Fall through to plain text on parse error
          }
        }
        state = state.copyWith(
          history: [
            ...state.history,
            ChatTurn(role: 'user', text: userPrompt),
            ChatTurn(role: 'assistant', text: text),
          ],
        );
        return text;
      },
      failure: (err) {
        state = state.copyWith(error: err.message);
        return '';
      },
    );
  }
}

final gemmaChatNotifierProvider =
    NotifierProvider<GemmaChatNotifier, GemmaChatState>(() {
  return GemmaChatNotifier();
});
