import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakuin_app/core/constants/model_download_constants.dart';
import 'package:sakuin_app/core/database/app_database.dart';
import 'package:sakuin_app/core/theme/app_theme.dart';
import 'package:sakuin_app/core/utils/result.dart';
import 'package:sakuin_app/features/budget/domain/budget_model.dart';
import 'package:sakuin_app/features/budget/providers/budget_providers.dart';
import 'package:sakuin_app/features/chat/presentation/ai_chat_screen.dart';
import 'package:sakuin_app/features/chat/presentation/widgets/chat_batch_preview_card.dart';
import 'package:sakuin_app/features/chat/providers/chat_providers.dart';
import 'package:sakuin_app/features/chat/providers/gemma_chat_provider.dart';
import 'package:sakuin_app/features/settings/domain/ai_provider_config.dart';
import 'package:sakuin_app/features/settings/providers/ai_config_provider.dart';
import 'package:sakuin_app/features/wallets/providers/wallet_providers.dart';
import 'package:sakuin_app/services/llm/byok_chat_service.dart';
import 'package:sakuin_app/services/llm/gemma_llm_service.dart';
import 'package:sakuin_app/services/llm/model_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this._bytes);
  final List<int> _bytes;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody(
      Stream<Uint8List>.fromIterable([Uint8List.fromList(_bytes)]),
      200,
      headers: {
        Headers.contentLengthHeader: ['${_bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeModelRepository extends ModelRepository {
  _FakeModelRepository({required super.directoryProvider, super.dio});

  @override
  Future<void> refreshModelState() async {}
}

class _FakeGemmaChatNotifier extends GemmaChatNotifier {
  @override
  GemmaChatState build() =>
      const GemmaChatState(modelState: ModelState.notDownloaded);
}

class _NoKeyByokChatService extends ByokChatService {
  @override
  Future<String?> readApiKey(ByokProvider provider) async => null;

  @override
  Future<void> saveApiKey(ByokProvider provider, String apiKey) async {}

  @override
  Future<void> deleteApiKey(ByokProvider provider) async {}
}

class _FailingByokChatService extends ByokChatService {
  _FailingByokChatService(this.errorMessage);
  final String errorMessage;

  @override
  Future<String?> readApiKey(ByokProvider provider) async => 'sk-test-fake-key';

  @override
  Future<Result<ByokChatResponse, AppError>> generateReply({
    required AiProviderConfig config,
    required String apiKey,
    required String userPrompt,
    required String financialContext,
  }) async {
    return Failure(ParseError(errorMessage));
  }
}

class _FixedByokAiConfigNotifier extends AiConfigNotifier {
  _FixedByokAiConfigNotifier(this._initial);
  final AiProviderConfig _initial;

  @override
  AiProviderConfig build() => _initial;
}

Future<AppDatabase> _createSeededDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  final wallets = await db.walletDao.getAll();
  final physical = wallets.firstWhere((w) => w.walletType == 'physical');
  final digitalRoot = wallets.firstWhere((w) => w.walletType == 'digital');

  await db.walletDao.updateBalance(physical.id, 600000);
  await db.into(db.wallets).insert(
        WalletsCompanion.insert(
          name: 'GoPay',
          walletType: 'digital',
          parentId: Value(digitalRoot.id),
          provider: const Value('gopay'),
          balance: const Value(1000000),
        ),
      );

  await db.budgetDao.insertBudget(
    BudgetsCompanion.insert(
      name: 'Monthly Budget',
      budgetType: 'limit',
      amount: 1400000,
    ),
  );
  return db;
}

Future<void> _sendMessage(WidgetTester tester, String text) async {
  final input = find.byType(TextField);
  expect(input, findsOneWidget);
  await tester.enterText(input, text);
  await tester.pump();
  await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('E2E: ModelRepository storage error & streaming', () {
    test('does not misclassify /storage paths or storage URLs as insufficient space', () {
      const pathError = FileSystemException(
        'Permission denied',
        '/storage/emulated/0/Android/data/com.sakuin.sakuin_app/files/models/gemma-4-e2b.litertlm',
      );
      expect(ModelRepository.isInsufficientSpaceError(pathError), isFalse);

      final urlError = DioException(
        requestOptions: RequestOptions(path: 'https://storage.googleapis.com/model.litertlm'),
        message: 'Forbidden 403',
      );
      expect(ModelRepository.isInsufficientSpaceError(urlError), isFalse);

      const enospc = FileSystemException(
        'Write failed',
        '/data/user/0/com.sakuin.sakuin_app/files/models/gemma-4-e2b.litertlm',
        OSError('No space left on device', 28),
      );
      expect(ModelRepository.isInsufficientSpaceError(enospc), isTrue);

      const winFull = FileSystemException(
        'Write failed',
        'C:\\models\\gemma.litertlm',
        OSError('Disk full', 112),
      );
      expect(ModelRepository.isInsufficientSpaceError(winFull), isTrue);
    });

    test('streams download chunks to disk and runs streaming SHA-256 verification', () async {
      final tempDir = await Directory.systemTemp.createTemp('sakuin_e2e_model_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = utf8.encode('fake-litertlm-stream-payload');
      final dio = Dio()..httpClientAdapter = _StubHttpClientAdapter(payload);
      final repo = _FakeModelRepository(
        dio: dio,
        directoryProvider: () async => tempDir,
      );
      addTearDown(repo.dispose);

      int lastReceived = 0;
      int lastTotal = 0;
      final res = await repo.startDownload(
        onProgress: (received, total) {
          lastReceived = received;
          lastTotal = total;
        },
      );

      expect(lastReceived, payload.length);
      expect(lastTotal, payload.length);
      // Streaming SHA-256 rejects non-matching test payload cleanly (no OOM, no false space error)
      expect(res.isFailure, isTrue);
      expect(res.errorOrNull?.message, 'llm.verifyFailed');
      expect(repo.lastError, 'llm.verifyFailed');
      expect(repo.currentState, ModelState.error);
      expect(File(await repo.getModelPath()).existsSync(), isFalse);
    });

    test('supports lightweight Qwen specs and pause/cancel state transitions', () async {
      final tempDir = await Directory.systemTemp.createTemp('sakuin_e2e_pause_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final repo = _FakeModelRepository(directoryProvider: () async => tempDir);
      addTearDown(repo.dispose);

      expect(ModelDownloadConfig.specFor('qwen3-0.6b').fileName, 'qwen3-0.6b.litertlm');
      expect(ModelDownloadConfig.specFor('qwen2.5-1.5b').fileName, 'qwen2.5-1.5b-q8.litertlm');

      await repo.setActiveModel('qwen3-0.6b');
      expect(repo.activeSpec.id, 'qwen3-0.6b');

      // Simulate existing partial file -> pause preserves it, cancel removes it
      final partFile = File('${await repo.getModelPath()}.download');
      await partFile.writeAsBytes([1, 2, 3, 4]);
      await repo.pauseDownload();
      expect(repo.currentState, ModelState.paused);
      expect(await partFile.exists(), isTrue);

      await repo.cancelDownload();
      expect(repo.currentState, ModelState.notDownloaded);
      expect(await partFile.exists(), isFalse);
    });

    test('emits progressStream updates and syncs selectedLocalModelId into GemmaChatNotifier', () async {
      SharedPreferences.setMockInitialValues({});
      final tempDir = await Directory.systemTemp.createTemp('sakuin_e2e_sync_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = utf8.encode('stream-progress-regression-bytes');
      final dio = Dio()..httpClientAdapter = _StubHttpClientAdapter(payload);
      final repo = _FakeModelRepository(
        dio: dio,
        directoryProvider: () async => tempDir,
      );
      addTearDown(repo.dispose);

      final progressEvents = <({int downloaded, int total})>[];
      final sub = repo.progressStream.listen(progressEvents.add);
      addTearDown(sub.cancel);

      final container = ProviderContainer(
        overrides: [
          modelRepositoryProvider.overrideWithValue(repo),
          byokChatServiceProvider.overrideWithValue(_NoKeyByokChatService()),
        ],
      );
      addTearDown(container.dispose);

      // Instantiate GemmaChatNotifier so it listens to aiConfigProvider & progressStream
      container.read(gemmaChatNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      expect(repo.activeSpec.id, 'qwen3-0.6b');

      await container
          .read(aiConfigProvider.notifier)
          .setSelectedLocalModel('qwen2.5-1.5b');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(repo.activeSpec.id, 'qwen2.5-1.5b');

      await container.read(gemmaChatNotifierProvider.notifier).startDownload();
      await Future<void>.delayed(Duration.zero);

      expect(progressEvents, isNotEmpty);
      expect(
        progressEvents.any((e) => e.downloaded == payload.length && e.total == payload.length),
        isTrue,
      );
    });

    test('deleteModel removes downloaded model file and GemmaLlmService stays cold on launch', () async {
      final tempDir = await Directory.systemTemp.createTemp('sakuin_e2e_delete_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final repo = _FakeModelRepository(directoryProvider: () async => tempDir);
      addTearDown(repo.dispose);

      final modelFile = File(await repo.getModelPath());
      await modelFile.writeAsBytes([1, 2, 3, 4, 5]);
      expect(await repo.isModelDownloaded(), isTrue);

      final service = GemmaLlmService(repo);
      addTearDown(service.dispose);
      // Even when the model file exists on disk, Home Screen must NOT auto-boot the engine.
      expect(service.isEngineReady, isFalse);

      await repo.deleteModel();
      expect(await modelFile.exists(), isFalse);
      expect(repo.currentState, ModelState.notDownloaded);
    });

    test('findDownloadedModelId discovers existing gemma-4-e2b even when qwen3-0.6b is active', () async {
      final tempDir = await Directory.systemTemp.createTemp('sakuin_e2e_find_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final repo = _FakeModelRepository(directoryProvider: () async => tempDir);
      addTearDown(repo.dispose);
      await repo.setActiveModel('qwen3-0.6b');

      final modelsDir = Directory('${tempDir.path}/models');
      await modelsDir.create(recursive: true);
      final gemmaFile = File('${modelsDir.path}/gemma-4-e2b.litertlm');
      await gemmaFile.writeAsBytes([1, 2, 3]);

      expect(await repo.findDownloadedModelId(), 'gemma-4-e2b');
    });
  });

  group('E2E: AI Chat live DB read, mutation & BYOK error surfacing', () {
    testWidgets(
      'reads live balance (Rp 1.600.000) and budget (Rp 1.400.000) even with cold autoDispose providers',
      (tester) async {
        final db = (await tester.runAsync(_createSeededDb))!;
        final tempDir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('sakuin_e2e_chat_'),
        ))!;

        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            modelRepositoryProvider.overrideWithValue(
              _FakeModelRepository(directoryProvider: () async => tempDir),
            ),
            gemmaChatNotifierProvider.overrideWith(_FakeGemmaChatNotifier.new),
            byokChatServiceProvider.overrideWithValue(_NoKeyByokChatService()),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const AiChatScreen(),
              ),
            ),
          );
          await tester.pump();

          await _sendMessage(tester, 'bukankah monthly budgetku 1.4 juta?');
          var messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          var lastReply = messages.last.content;
          expect(lastReply, contains('Rp 1.400.000'));
          expect(lastReply, isNot(contains('Rp 3.000.000')));

          await _sendMessage(tester, 'berapa total saldoku sekarang?');
          messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          lastReply = messages.last.content;
          expect(lastReply, contains('Rp 1.600.000'));
          expect(lastReply, isNot(contains('saat ini adalah **Rp 0**')));
        } finally {
          await tester.runAsync(() async {
            container.dispose();
            await db.close();
            if (await tempDir.exists()) await tempDir.delete(recursive: true);
          });
        }
      },
    );

    testWidgets(
      'mutates monthly budget and logs transaction via preview card with live balance update',
      (tester) async {
        final db = (await tester.runAsync(_createSeededDb))!;
        final tempDir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('sakuin_e2e_mut_'),
        ))!;

        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            modelRepositoryProvider.overrideWithValue(
              _FakeModelRepository(directoryProvider: () async => tempDir),
            ),
            gemmaChatNotifierProvider.overrideWith(_FakeGemmaChatNotifier.new),
            byokChatServiceProvider.overrideWithValue(_NoKeyByokChatService()),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const AiChatScreen(),
              ),
            ),
          );
          await tester.pump();

          // 1. Update budget via chat command
          await _sendMessage(tester, 'ubah budget bulanan jadi 2 juta');
          final budgets = (await tester.runAsync(
            () => container.read(budgetRepositoryProvider).getActiveBudgets(),
          ))!
              .valueOrNull!;
          final globalBudget = budgets.firstWhere((b) => b.categoryId == null);
          expect(globalBudget.amount, 2000000.0);
          expect(globalBudget.budgetType, BudgetType.limit);

          await _sendMessage(tester, 'status budget');
          var messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          expect(messages.last.content, contains('Rp 2.000.000'));

          // 2. Log transaction via chat preview card
          await _sendMessage(tester, 'catat kopi 25rb gopay');
          expect(find.byType(ChatBatchPreviewCard), findsOneWidget);

          final saveBtn = find.descendant(
            of: find.byType(ChatBatchPreviewCard),
            matching: find.byType(FilledButton),
          );
          expect(saveBtn, findsOneWidget);
          await tester.tap(saveBtn);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();

          final wallets = (await tester.runAsync(
            () => container.read(walletRepositoryProvider).getAll(),
          ))!
              .valueOrNull!;
          final totalBalance = wallets
              .where((w) => w.isActive)
              .fold<double>(0.0, (s, w) => s + w.balance);
          expect(totalBalance, 1575000.0);

          await _sendMessage(tester, 'berapa saldo');
          messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          expect(messages.last.content, contains('Rp 1.575.000'));
        } finally {
          await tester.runAsync(() async {
            container.dispose();
            await db.close();
            if (await tempDir.exists()) await tempDir.delete(recursive: true);
          });
        }
      },
    );

    testWidgets(
      'surfaces BYOK error message transparently while answering from live local DB',
      (tester) async {
        final db = (await tester.runAsync(_createSeededDb))!;
        final tempDir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('sakuin_e2e_byok_'),
        ))!;

        const byokConfig = AiProviderConfig(
          engineMode: AiEngineMode.byok,
          provider: ByokProvider.gemini,
          selectedModelId: 'gemini-helium',
          hasApiKey: true,
        );

        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            modelRepositoryProvider.overrideWithValue(
              _FakeModelRepository(directoryProvider: () async => tempDir),
            ),
            gemmaChatNotifierProvider.overrideWith(_FakeGemmaChatNotifier.new),
            byokChatServiceProvider.overrideWithValue(
              _FailingByokChatService(
                'HTTP 404: models/gemini-helium is not found',
              ),
            ),
            aiConfigProvider.overrideWith(
              () => _FixedByokAiConfigNotifier(byokConfig),
            ),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const AiChatScreen(),
              ),
            ),
          );
          await tester.pump();

          await _sendMessage(tester, 'cek budgetku');
          final messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          final lastReply = messages.last.content;
          expect(
            lastReply,
            contains('HTTP 404: models/gemini-helium is not found'),
          );
          expect(lastReply, contains('Rp 1.400.000'));
          expect(lastReply, isNot(contains('Rp 3.000.000')));
        } finally {
          await tester.runAsync(() async {
            container.dispose();
            await db.close();
            if (await tempDir.exists()) await tempDir.delete(recursive: true);
          });
        }
      },
    );

    testWidgets(
      'answers identity question honestly when offline instead of generic financial summary',
      (tester) async {
        final db = (await tester.runAsync(_createSeededDb))!;
        final tempDir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('sakuin_e2e_identity_'),
        ))!;

        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            modelRepositoryProvider.overrideWithValue(
              _FakeModelRepository(directoryProvider: () async => tempDir),
            ),
            gemmaChatNotifierProvider.overrideWith(_FakeGemmaChatNotifier.new),
            byokChatServiceProvider.overrideWithValue(_NoKeyByokChatService()),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const AiChatScreen(),
              ),
            ),
          );
          await tester.pump();

          await _sendMessage(tester, 'kamu model apa?');
          final messages = (await tester.runAsync(
            () => container.read(chatRepositoryProvider).getMessages(),
          ))!;
          final lastReply = messages.last.content;
          expect(lastReply, contains('Offline Rule-Based'));
          expect(lastReply, isNot(contains('Saya telah menganalisis catatan keuanganmu')));
        } finally {
          await tester.runAsync(() async {
            container.dispose();
            await db.close();
            if (await tempDir.exists()) await tempDir.delete(recursive: true);
          });
        }
      },
    );
  });
}
