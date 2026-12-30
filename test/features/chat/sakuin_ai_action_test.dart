import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin_app/features/chat/domain/sakuin_ai_action.dart';
import 'package:sakuin_app/features/chat/services/sakuin_ai_action_executor.dart';

void main() {
  group('SakuinAiActionExecutor', () {
    test('parses offline Smart Rule creation command', () {
      final action = SakuinAiActionExecutor.parseDirectCommand(
        'buatkan smart rule kalau ada kata gojek masuk kategori transport',
      );
      expect(action, isNotNull);
      expect(action!.kind, AiActionKind.createSmartRule);
      expect(action.payload['keyword'], 'gojek');
      expect(action.payload['categoryKey'], 'transport');
      expect(action.requiresConfirmation, isFalse);
    });

    test('parses offline wallet, goal, debt, subscription, and budget commands', () {
      final budget = SakuinAiActionExecutor.parseDirectCommand('ubah budget bulanan jadi 2 juta');
      expect(budget?.kind, AiActionKind.updateMonthlyBudget);
      expect(budget?.payload['amount'], 2000000.0);

      final wallet = SakuinAiActionExecutor.parseDirectCommand('tambah dompet gopay saldo 500rb');
      expect(wallet?.kind, AiActionKind.createWallet);
      expect(wallet?.payload['provider'], 'gopay');
      expect(wallet?.payload['balance'], 500000.0);

      final goal = SakuinAiActionExecutor.parseDirectCommand('buat target tabungan laptop 10 juta');
      expect(goal?.kind, AiActionKind.createGoal);
      expect(goal?.payload['targetAmount'], 10000000.0);

      final debt = SakuinAiActionExecutor.parseDirectCommand('catat utang ke budi 200rb');
      expect(debt?.kind, AiActionKind.createDebt);
      expect(debt?.payload['debtType'], 'payable');
      expect(debt?.payload['totalAmount'], 200000.0);

      final sub = SakuinAiActionExecutor.parseDirectCommand('tambah langganan netflix 54rb');
      expect(sub?.kind, AiActionKind.createSubscription);
      expect(sub?.payload['amount'], 54000.0);
    });

    test('parses theme, accent, dynamic color, and language commands', () {
      expect(
        SakuinAiActionExecutor.parseDirectCommand('ganti tema gelap')?.payload['mode'],
        'dark',
      );
      expect(
        SakuinAiActionExecutor.parseDirectCommand('switch to light theme')?.payload['mode'],
        'light',
      );
      expect(
        SakuinAiActionExecutor.parseDirectCommand('aktifkan material you')?.payload['enabled'],
        isTrue,
      );
      expect(
        SakuinAiActionExecutor.parseDirectCommand('matikan dynamic color')?.payload['enabled'],
        isFalse,
      );
      expect(
        SakuinAiActionExecutor.parseDirectCommand('ganti warna aksen ke pine')?.payload['accent'],
        'pine',
      );
      expect(
        SakuinAiActionExecutor.parseDirectCommand('ubah bahasa ke indonesia')?.payload['locale'],
        'id',
      );
    });

    test('marks destructive commands as requiring confirmation', () {
      final del = SakuinAiActionExecutor.parseDirectCommand('hapus transaksi terakhir');
      expect(del, isNotNull);
      expect(del!.kind, AiActionKind.deleteLastTransaction);
      expect(del.requiresConfirmation, isTrue);

      // Questions must never trigger mutations
      expect(
        SakuinAiActionExecutor.parseDirectCommand('bukankah monthly budgetku 1.4 juta?'),
        isNull,
      );
    });

    test('extracts sakuin_action JSON blocks from LLM replies', () {
      const reply = '''
Siap, aku buatkan aturan otomatisnya!

```sakuin_action
{"action":"createSmartRule","name":"Grab Transport","keyword":"grab","categoryKey":"transport"}
```

```sakuin_action
{"action":"deleteSmartRule","id":3}
```
''';
      final parsed = SakuinAiActionExecutor.parseActionsFromLlmReply(reply);
      expect(parsed.cleanText, 'Siap, aku buatkan aturan otomatisnya!');
      expect(parsed.actions, hasLength(2));
      expect(parsed.actions[0].kind, AiActionKind.createSmartRule);
      expect(parsed.actions[0].requiresConfirmation, isFalse);
      expect(parsed.actions[1].kind, AiActionKind.deleteSmartRule);
      expect(parsed.actions[1].requiresConfirmation, isTrue);
    });
  });
}
