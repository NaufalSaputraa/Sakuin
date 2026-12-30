import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/utils/result.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.tagName,
    required this.releaseNotes,
    required this.assetName,
    required this.downloadUrl,
    required this.sizeBytes,
    required this.htmlUrl,
  });

  final String version;
  final String tagName;
  final String releaseNotes;
  final String assetName;
  final String downloadUrl;
  final int sizeBytes;
  final String htmlUrl;

  String get sizeLabel {
    if (sizeBytes <= 0) return '';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class AppUpdateState {
  const AppUpdateState({
    this.isChecking = false,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    this.availableUpdate,
    this.isUpToDate = false,
    this.errorMessage,
  });

  final bool isChecking;
  final bool isDownloading;
  final double downloadProgress;
  final AppUpdateInfo? availableUpdate;
  final bool isUpToDate;
  final String? errorMessage;

  AppUpdateState copyWith({
    bool? isChecking,
    bool? isDownloading,
    double? downloadProgress,
    AppUpdateInfo? availableUpdate,
    bool clearUpdate = false,
    bool? isUpToDate,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppUpdateState(
      isChecking: isChecking ?? this.isChecking,
      isDownloading: isDownloading ?? this.isDownloading,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      availableUpdate:
          clearUpdate ? null : (availableUpdate ?? this.availableUpdate),
      isUpToDate: isUpToDate ?? this.isUpToDate,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppUpdateService {
  AppUpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 5),
                headers: const {'Accept': 'application/vnd.github+json'},
              ),
            );

  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/NaufalSaputraa/Sakuin/releases/latest';
  static const MethodChannel _updaterChannel =
      MethodChannel('com.sakuin.app/app_updater');

  final Dio _dio;

  /// Clean semver comparison: returns true when [latestTag] > [currentVersion].
  static bool isNewerVersion(String latestTag, String currentVersion) {
    final latestParts = _parseVersionParts(latestTag);
    final currentParts = _parseVersionParts(currentVersion);
    for (var i = 0; i < 3; i++) {
      if (latestParts[i] > currentParts[i]) return true;
      if (latestParts[i] < currentParts[i]) return false;
    }
    return false;
  }

  static List<int> _parseVersionParts(String raw) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    s = s.split('+').first.split('-').first;
    final segments = s.split('.');
    return List<int>.generate(
      3,
      (i) => i < segments.length ? (int.tryParse(segments[i]) ?? 0) : 0,
    );
  }

  /// Selects the best matching APK asset for the device's [supportedAbis].
  static Map<String, dynamic>? selectBestApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> supportedAbis,
  ) {
    final apkAssets = assets
        .where((a) => ((a['name'] as String?) ?? '').toLowerCase().endsWith('.apk'))
        .toList();
    if (apkAssets.isEmpty) return null;

    for (final abi in supportedAbis) {
      final needle = abi.toLowerCase();
      final match = apkAssets
          .where((a) => ((a['name'] as String?) ?? '').toLowerCase().contains(needle))
          .firstOrNull;
      if (match != null) return match;
    }

    for (final fallbackAbi in const ['arm64-v8a', 'armeabi-v7a', 'x86_64']) {
      final match = apkAssets
          .where(
            (a) =>
                ((a['name'] as String?) ?? '').toLowerCase().contains(fallbackAbi),
          )
          .firstOrNull;
      if (match != null) return match;
    }

    return apkAssets.first;
  }

  Future<List<String>> _getSupportedAbis() async {
    if (kIsWeb || !Platform.isAndroid) return const ['arm64-v8a'];
    try {
      final res = await _updaterChannel.invokeListMethod<String>('getSupportedAbis');
      if (res != null && res.isNotEmpty) return res;
    } catch (e) {
      debugPrint('[AppUpdateService] getSupportedAbis failed: $e');
    }
    return const ['arm64-v8a'];
  }

  Future<Result<AppUpdateInfo?, AppError>> checkForUpdate({
    String? currentVersionOverride,
    List<String>? abisOverride,
  }) async {
    try {
      final currentVersion = currentVersionOverride ??
          (await PackageInfo.fromPlatform()).version;
      final abis = abisOverride ?? await _getSupportedAbis();

      final response = await _dio.get<Map<String, dynamic>>(latestReleaseApiUrl);
      final data = response.data;
      if (data == null) {
        return const Failure(ParseError('Empty response from GitHub Releases'));
      }

      final tagName = (data['tag_name'] as String?) ?? '';
      if (tagName.isEmpty || !isNewerVersion(tagName, currentVersion)) {
        return const Success(null);
      }

      final rawAssets = (data['assets'] as List<dynamic>?) ?? const [];
      final assets = rawAssets
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      final bestAsset = selectBestApkAsset(assets, abis);
      if (bestAsset == null) {
        return const Failure(
          ParseError('No compatible APK asset found in latest release'),
        );
      }

      final cleanVersion =
          tagName.startsWith('v') || tagName.startsWith('V')
              ? tagName.substring(1)
              : tagName;
      return Success(
        AppUpdateInfo(
          version: cleanVersion,
          tagName: tagName,
          releaseNotes: ((data['body'] as String?) ?? '').trim(),
          assetName: (bestAsset['name'] as String?) ?? 'sakuin-update.apk',
          downloadUrl: (bestAsset['browser_download_url'] as String?) ?? '',
          sizeBytes: (bestAsset['size'] as num?)?.toInt() ?? 0,
          htmlUrl: (data['html_url'] as String?) ?? '',
        ),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final detail = e.message ?? e.type.name;
      return Failure(
        ParseError(status != null ? 'HTTP $status: $detail' : detail),
      );
    } catch (e) {
      return Failure(ParseError(e.toString()));
    }
  }

  Future<Result<String, AppError>> downloadAndInstall(
    AppUpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    if (info.downloadUrl.isEmpty) {
      return const Failure(ValidationError('Missing APK download URL'));
    }
    try {
      final cacheDir = await getTemporaryDirectory();
      final updatesDir = Directory(p.join(cacheDir.path, 'updates'));
      if (!await updatesDir.exists()) {
        await updatesDir.create(recursive: true);
      }
      final apkPath = p.join(updatesDir.path, info.assetName);
      final file = File(apkPath);
      if (await file.exists()) await file.delete();

      await _dio.download(
        info.downloadUrl,
        apkPath,
        onReceiveProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : info.sizeBytes;
          if (effectiveTotal > 0) {
            onProgress((received / effectiveTotal).clamp(0.0, 1.0));
          }
        },
      );

      if (!kIsWeb && Platform.isAndroid) {
        await _updaterChannel.invokeMethod('installApk', {'filePath': apkPath});
      }
      return Success(apkPath);
    } on DioException catch (e) {
      return Failure(ParseError(e.message ?? e.type.name));
    } on PlatformException catch (e) {
      return Failure(ParseError(e.message ?? e.code));
    } catch (e) {
      return Failure(ParseError(e.toString()));
    }
  }
}

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  @override
  AppUpdateState build() => const AppUpdateState();

  Future<Result<AppUpdateInfo?, AppError>> checkForUpdate() async {
    state = state.copyWith(
      isChecking: true,
      isUpToDate: false,
      clearError: true,
    );
    final result = await ref.read(appUpdateServiceProvider).checkForUpdate();
    result.when(
      success: (info) {
        state = state.copyWith(
          isChecking: false,
          availableUpdate: info,
          clearUpdate: info == null,
          isUpToDate: info == null,
        );
      },
      failure: (err) {
        state = state.copyWith(
          isChecking: false,
          errorMessage: err.message,
        );
      },
    );
    return result;
  }

  Future<Result<String, AppError>> downloadAndInstall(AppUpdateInfo info) async {
    state = state.copyWith(
      isDownloading: true,
      downloadProgress: 0.0,
      clearError: true,
    );
    final result = await ref.read(appUpdateServiceProvider).downloadAndInstall(
      info,
      onProgress: (progress) {
        state = state.copyWith(downloadProgress: progress);
      },
    );
    state = state.copyWith(
      isDownloading: false,
      errorMessage: result.isFailure ? result.errorOrNull?.message : null,
    );
    return result;
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService();
});

final appUpdateProvider =
    NotifierProvider<AppUpdateNotifier, AppUpdateState>(AppUpdateNotifier.new);
