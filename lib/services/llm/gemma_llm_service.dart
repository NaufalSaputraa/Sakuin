import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:litertlm/litertlm.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/result.dart';
import 'model_repository.dart';

Future<Conversation> _createFreshConversation(
  Engine engine,
  String systemInstruction,
) async {
  try {
    return await engine.createConversation(
      ConversationConfig(
        systemMessage: Message.system(systemInstruction),
        extraContext: const {'enable_thinking': false},
      ),
    );
  } catch (_) {
    return engine.createConversation(
      ConversationConfig(
        systemMessage: Message.system(systemInstruction),
      ),
    );
  }
}

String _extractVisibleReply(Message response) {
  final direct = response.text.trim();
  if (direct.isNotEmpty) return direct;
  for (final entry in response.channels.entries) {
    final key = entry.key.toLowerCase();
    if (key.contains('thought') || key.contains('think')) continue;
    final val = entry.value.trim();
    if (val.isNotEmpty) return val;
  }
  return '';
}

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
              maxNumTokens: 2048,
              cacheDir: cacheDir,
            ),
          );
          try {
            await nextEngine.initialize();
            engine = nextEngine;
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

        // Keep Engine warm in RAM, but start a fresh lightweight Conversation
        // per turn so repeated financialContext snapshots never bloat KV-cache
        // or trigger empty EOS / thinking-only turns.
        try {
          await conversation?.dispose();
        } catch (_) {}
        conversation = await _createFreshConversation(engine, systemInstruction);

        var response = await conversation.sendMessage(
          Message.user(userPrompt),
        );
        var text = _extractVisibleReply(response);

        if (text.isEmpty) {
          try {
            await conversation.dispose();
          } catch (_) {}
          conversation = await _createFreshConversation(engine, systemInstruction);
          response = await conversation.sendMessage(
            Message.user('$userPrompt\n\n(Jawab singkat dalam 1-2 kalimat.)'),
          );
          text = _extractVisibleReply(response);
        }

        if (text.isEmpty) {
          replyPort.send({
            'ok': false,
            'error': 'Model returned an empty response (try rephrasing your question)',
          });
        } else {
          replyPort.send({'ok': true, 'text': text});
        }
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

  /// Concise system prompt tuned for on-device LiteRT-LM models (keeps
  /// prefill fast and leaves ample context for multi-turn chat).
  static const String _systemInstruction = '''
Kamu adalah Sakuin AI, asisten keuangan pribadi di aplikasi Sakuin.
- Gunakan bahasa pengguna (Indonesia santai "kamu", atau Inggris bila ditanya Inggris).
- Jawab singkat, jujur, dan akurat; gunakan angka dari konteks keuangan sebagai fakta mutlak.
- Format uang: Rp 50.000 (titik ribuan, tanpa desimal). Pahami 25rb=25000, 1.5jt=1500000.
''';

  static const String _localActionHint = '''
Untuk mengubah pengaturan/data, tambahkan blok JSON `sakuin_action` opsional setelah jawaban singkat:
```sakuin_action
{"action":"updateMonthlyBudget","amount":2000000}
```
Aksi umum: createSmartRule, updateMonthlyBudget, createWallet, createGoal, createDebt, createSubscription, setThemeMode, setAccentColor, setLanguage.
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
        'systemInstruction': '$_systemInstruction$_localActionHint',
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
