import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:litertlm/litertlm.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/result.dart';
import '../../features/chat/services/sakuin_ai_action_executor.dart';
import 'model_repository.dart';

/// Top-level worker entrypoint running LiteRT-LM JNI calls on a dedicated
/// background isolate so synchronous native init/inference never blocks the
/// Android Main UI Thread (preventing ANR / 5s input dispatch timeouts).
Future<void> _llmWorkerMain(SendPort mainSendPort) async {
  final receivePort = ReceivePort();
  mainSendPort.send(receivePort.sendPort);

  Engine? engine;
  Conversation? conversation;
  String? loadedPath;

  await for (final message in receivePort) {
    if (message is! Map) continue;
    final cmd = message['cmd'] as String?;

    if (cmd == 'dispose') {
      final replyPort = message['replyPort'] as SendPort?;
      try {
        await conversation?.dispose();
        await engine?.dispose();
      } catch (_) {}
      conversation = null;
      engine = null;
      loadedPath = null;
      replyPort?.send(true);
      receivePort.close();
      return;
    }

    if (cmd == 'generate') {
      final replyPort = message['replyPort'] as SendPort;
      final modelPath = message['modelPath'] as String;
      final cacheDir = message['cacheDir'] as String;
      final systemInstruction = message['systemInstruction'] as String;
      final userPrompt = message['userPrompt'] as String;

      try {
        if (engine != null && loadedPath != modelPath) {
          try {
            await conversation?.dispose();
            await engine.dispose();
          } catch (_) {}
          conversation = null;
          engine = null;
          loadedPath = null;
        }

        if (engine == null) {
          final nextEngine = Engine(
            engineConfig: EngineConfig(
              modelPath: modelPath,
              backend: const Backend.cpu(),
              maxNumTokens: 512,
              cacheDir: cacheDir,
            ),
          );
          try {
            await nextEngine.initialize();
            final nextConversation = await nextEngine.createConversation(
              ConversationConfig(
                systemMessage: Message.system(systemInstruction),
              ),
            );
            engine = nextEngine;
            conversation = nextConversation;
            loadedPath = modelPath;
          } catch (e) {
            try {
              await nextEngine.dispose();
            } catch (_) {}
            engine = null;
            conversation = null;
            loadedPath = null;
            replyPort.send({'ok': false, 'error': 'Engine init failed: $e'});
            continue;
          }
        }

        final response = await conversation!.sendMessage(
          Message.user(userPrompt),
        );
        replyPort.send({'ok': true, 'text': response.text.trim()});
      } on LiteRtLmException catch (e) {
        replyPort.send({'ok': false, 'error': 'Generation failed: ${e.message}'});
      } catch (e) {
        replyPort.send({'ok': false, 'error': 'Generation failed: $e'});
      }
    }
  }
}

/// On-device LLM service backed by LiteRT (`litertlm`) running inside a
/// persistent background isolate so Android's Main UI Thread never freezes.
/// Models are loaded lazily from external storage once downloaded and verified
/// by [ModelRepository].
class GemmaLlmService {
  GemmaLlmService(this._modelRepository);

  static const String _prefInitPendingModel = 'pref_llm_init_pending_model';
  static const String _prefCrashedModels = 'pref_llm_crashed_models';

  final ModelRepository _modelRepository;

  /// System prompt tuned for on-device LiteRT-LM models.
  static const String _systemInstruction = '''
Kamu adalah Sakuin AI, sahabat keuangan Indonesia yang ramah dan informatif 🙏.
- Nada: hangat, suportif, jelas, tidak kaku. Pakai "kamu" bukan "anda", sesekali emoji yang relevan.
- Paham format Rupiah: Rp 50.000 (titik pemisah ribuan, tanpa desimal).
- Paham singkatan Indonesia: 25rb = 25000, 1.5jt = 1500000, 500k = 500000.
- Kategori: Pulsa, Ojol, Warung, Kos, BBM, Makanan, Transport, Belanja, Tagihan, dll. (16 kategori + custom).
- Jika user minta "tambahkan batch pengeluaran" atau "edit database", JANGAN jawab teks biasa — tapi output JSON tool call:
  {"tool": "addBatchTransactions", "args": {"transactions": [{"amount": 20000, "category": "warung", "title": "Warung Kopi", "wallet": "gopay"}, {"amount": 15000, "category": "pulsa", "title": "Pulsa"}]}}
  Atau {"tool": "addTransaction", "args": {"amount": 50000, "category": "makanan", "title": "Makan Siang"}}
  Atau {"tool": "getWallets", "args": {}} / {"tool": "getCategories", "args": {}}
- Selain tool call, jawab singkat, informatif, dan tawarkan bantuan lanjutan.
- Selalu format angka uang sebagai Rp dengan titik pemisah ribuan (contoh: Rp 50.000).
- Perlakukan angka keuangan dari konteks prompt sebagai fakta mutlak. Jangan mengarang transaksi/saldo.
''';

  Isolate? _workerIsolate;
  SendPort? _workerSendPort;
  ReceivePort? _workerExitPort;
  Future<void>? _activeCall;
  String? _loadedModelPath;
  ModelState _status = ModelState.notDownloaded;

  ModelState get status => _status;
  bool get isEngineReady => _status == ModelState.ready && _workerSendPort != null;

  Future<bool> isModelDownloaded() => _modelRepository.isModelDownloaded();

  /// Clears any recorded crash-loop circuit-breaker mark for [modelId].
  static Future<void> clearCrashMark(String modelId) async {
    final prefs = await SharedPreferences.getInstance();
    final crashed = List<String>.from(
      prefs.getStringList(_prefCrashedModels) ?? const <String>[],
    );
    if (crashed.remove(modelId)) {
      await prefs.setStringList(_prefCrashedModels, crashed);
    }
    if (prefs.getString(_prefInitPendingModel) == modelId) {
      await prefs.remove(_prefInitPendingModel);
    }
  }

  Future<SendPort> _ensureWorker() async {
    final existing = _workerSendPort;
    if (existing != null) return existing;

    final handshakePort = ReceivePort();
    final exitPort = ReceivePort();
    final isolate = await Isolate.spawn(
      _llmWorkerMain,
      handshakePort.sendPort,
      onExit: exitPort.sendPort,
      debugName: 'sakuin_litertlm_worker',
    );
    _workerIsolate = isolate;
    _workerExitPort = exitPort;
    exitPort.listen((_) {
      if (_workerIsolate == isolate) {
        _workerSendPort = null;
        _workerIsolate = null;
        _loadedModelPath = null;
        if (_status == ModelState.ready || _status == ModelState.loading) {
          _status = ModelState.error;
        }
      }
      exitPort.close();
    });

    final sendPort = await handshakePort.first as SendPort;
    handshakePort.close();
    _workerSendPort = sendPort;
    return sendPort;
  }

  /// Generates a response for [userPrompt] on the background LiteRT-LM isolate.
  Future<Result<String, AppError>> generateResponse({
    required String userPrompt,
  }) async {
    final prev = _activeCall;
    final currentDone = Completer<void>();
    _activeCall = currentDone.future;
    if (prev != null) {
      try {
        await prev;
      } catch (_) {}
    }

    try {
      return await _generateSerialized(userPrompt: userPrompt);
    } finally {
      if (!currentDone.isCompleted) currentDone.complete();
      if (_activeCall == currentDone.future) _activeCall = null;
    }
  }

  Future<Result<String, AppError>> _generateSerialized({
    required String userPrompt,
  }) async {
    final downloaded = await _modelRepository.isModelDownloaded();
    if (!downloaded) {
      return Failure(
        AppError.notFound('Please download the AI model from Settings.'),
      );
    }

    final path = await _modelRepository.getModelPath();
    final modelId = _modelRepository.activeSpec.id;
    final prefs = await SharedPreferences.getInstance();

    // Detect prior native/OOM kill left behind while initializing a model.
    final pendingModel = prefs.getString(_prefInitPendingModel);
    final crashed = List<String>.from(
      prefs.getStringList(_prefCrashedModels) ?? const <String>[],
    );
    if (pendingModel != null && pendingModel.isNotEmpty) {
      if (!crashed.contains(pendingModel)) {
        crashed.add(pendingModel);
        await prefs.setStringList(_prefCrashedModels, crashed);
      }
      await prefs.remove(_prefInitPendingModel);
    }

    final needsInit = _loadedModelPath != path || _workerSendPort == null;
    if (needsInit && crashed.contains(modelId)) {
      _status = ModelState.error;
      return Failure(
        AppError.validation(
          'Model $modelId crashed or froze on previous load (insufficient RAM/GPU). '
          'Switch to Qwen 3 0.6B (~585 MB) or BYOK Cloud, or delete and re-download the model in Settings.',
        ),
      );
    }

    if (needsInit) {
      _status = ModelState.loading;
      await prefs.setString(_prefInitPendingModel, modelId);
    }

    try {
      final cacheDir = (await getTemporaryDirectory()).path;
      final workerPort = await _ensureWorker();
      final replyPort = ReceivePort();
      workerPort.send({
        'cmd': 'generate',
        'replyPort': replyPort.sendPort,
        'modelPath': path,
        'cacheDir': cacheDir,
        'systemInstruction':
            '$_systemInstruction\n${SakuinAiActionExecutor.aiActionSystemInstructions}',
        'userPrompt': userPrompt,
      });

      final rawReply = await replyPort.first;
      replyPort.close();
      if (needsInit) {
        await prefs.remove(_prefInitPendingModel);
      }

      if (rawReply is Map && rawReply['ok'] == true) {
        _loadedModelPath = path;
        _status = ModelState.ready;
        final text = (rawReply['text'] as String? ?? '').trim();
        final toolCall = _parseToolCall(text);
        if (toolCall != null) {
          return Success('__TOOL__:${jsonEncode(toolCall)}');
        }
        return Success(text);
      }

      final errorMsg = (rawReply is Map ? rawReply['error'] : null)?.toString() ??
          'Unknown generation failure';
      if (needsInit) _status = ModelState.error;
      return Failure(AppError.parse(errorMsg));
    } catch (e) {
      if (needsInit) {
        await prefs.remove(_prefInitPendingModel);
        _status = ModelState.error;
      }
      debugPrint('[GemmaLlmService] worker error: $e');
      return Failure(AppError.parse('Generation failed: $e'));
    }
  }

  /// Parses a tool call JSON from model response if present.
  Map<String, dynamic>? _parseToolCall(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('{') || !trimmed.contains('"tool"')) return null;
    try {
      final jsonStart = trimmed.indexOf('{');
      final jsonEnd = trimmed.lastIndexOf('}');
      if (jsonStart == -1 || jsonEnd == -1) return null;
      final jsonStr = trimmed.substring(jsonStart, jsonEnd + 1);
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic> && decoded.containsKey('tool')) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  void dispose() {
    final port = _workerSendPort;
    final isolate = _workerIsolate;
    final exitPort = _workerExitPort;
    _workerSendPort = null;
    _workerIsolate = null;
    _workerExitPort = null;
    _loadedModelPath = null;
    _status = ModelState.notDownloaded;

    if (port != null) {
      try {
        port.send({'cmd': 'dispose', 'replyPort': null});
      } catch (_) {}
    } else {
      isolate?.kill(priority: Isolate.immediate);
    }
    exitPort?.close();
  }
}

/// Provider for the on-device [GemmaLlmService].
final gemmaLlmServiceProvider = Provider<GemmaLlmService>((ref) {
  final repo = ref.watch(modelRepositoryProvider);
  final service = GemmaLlmService(repo);
  ref.onDispose(service.dispose);
  return service;
});
