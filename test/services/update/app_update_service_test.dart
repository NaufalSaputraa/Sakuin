import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin_app/services/update/app_update_service.dart';

void main() {
  group('AppUpdateService', () {
    test('isNewerVersion compares semver correctly', () {
      expect(AppUpdateService.isNewerVersion('v1.2.0', '1.1.2'), isTrue);
      expect(AppUpdateService.isNewerVersion('v1.1.3', '1.1.2+11'), isTrue);
      expect(AppUpdateService.isNewerVersion('v2.0.0', '1.9.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('v1.1.2', '1.1.2'), isFalse);
      expect(AppUpdateService.isNewerVersion('v1.1.1', '1.1.2'), isFalse);
      expect(AppUpdateService.isNewerVersion('v1.0.9', '1.1.0'), isFalse);
    });

    test('selectBestApkAsset chooses matching ABI and falls back safely', () {
      final assets = [
        {'name': 'sakuin-v1.2.0-armeabi-v7a.apk', 'size': 40000000},
        {'name': 'sakuin-v1.2.0-arm64-v8a.apk', 'size': 67000000},
        {'name': 'sakuin-v1.2.0-x86_64.apk', 'size': 73000000},
        {'name': 'notes.txt', 'size': 123},
      ];

      expect(
        AppUpdateService.selectBestApkAsset(assets, ['arm64-v8a', 'armeabi-v7a'])?['name'],
        'sakuin-v1.2.0-arm64-v8a.apk',
      );
      expect(
        AppUpdateService.selectBestApkAsset(assets, ['x86_64'])?['name'],
        'sakuin-v1.2.0-x86_64.apk',
      );
      expect(
        AppUpdateService.selectBestApkAsset(assets, ['mips'])?['name'],
        'sakuin-v1.2.0-arm64-v8a.apk',
      );
      expect(
        AppUpdateService.selectBestApkAsset([{'name': 'checksums.txt'}], ['arm64-v8a']),
        isNull,
      );
    });
  });
}
