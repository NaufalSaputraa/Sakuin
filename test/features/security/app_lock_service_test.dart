import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin_app/features/security/services/app_lock_service.dart';

void main() {
  group('AppLockService.hashPin', () {
    test('produces deterministic non-plaintext SHA-256 hash', () {
      final hash1 = AppLockService.hashPin('123456');
      final hash2 = AppLockService.hashPin('123456');
      expect(hash1, hash2);
      expect(hash1, isNot('123456'));
      expect(hash1.length, 64);
    });

    test('produces different hashes for different PINs', () {
      expect(
        AppLockService.hashPin('123456'),
        isNot(AppLockService.hashPin('654321')),
      );
    });
  });
}
