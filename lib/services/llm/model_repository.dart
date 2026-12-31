import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/model_download_constants.dart';
import '../../../core/utils/result.dart';

/// Lifecycle states for the on-device LLM model.
enum ModelState {
  notDownloaded,
  downloading,
  paused,
  loading,
  ready,
  error,
}

/// Repository responsible for downloading (with pause/resume & Android
/// background DownloadManager support), verifying, and tracking the selected
/// on-device `.litertlm` model.
class ModelRepository {
  ModelRepository({
    Dio? dio,
    Future<Directory> Function()? directoryProvider,
    this.useNativeBackgroundDownloader = false,
  })  : _dio = dio ?? Dio(),
        _directoryProvider = directoryProvider ?? getApplicationSupportDirectory {
    _emit(_currentState = ModelState.notDownloaded);
    refreshModelState();
  }

  static const MethodChannel _nativeChannel =
      MethodChannel('com.sakuin.app/model_downloader');
  static const String _prefDownloadId = 'active_model_download_id';
  static const String _prefDownloadModelId = 'active_model_download_model_id';

  final Dio _dio;
  final Future<Directory> Function() _directoryProvider;
  final bool useNativeBackgroundDownloader;

  final StreamController<ModelState> _stateController =
      StreamController<ModelState>.broadcast();
  final StreamController<({int downloaded, int total})> _progressController =
      StreamController<({int downloaded, int total})>.broadcast();

  LocalModelSpec _activeSpec = ModelDownloadConfig.gemma4E2b;
  ModelState _currentState = ModelState.notDownloaded;
  String? _lastError;
  CancelToken? _cancelToken;
  int? _activeNativeDownloadId;
  Timer? _nativePollTimer;
  int _lastDownloadedBytes = 0;
  int _lastTotalBytes = 0;
  bool _pauseRequested = false;

  LocalModelSpec get activeSpec => _activeSpec;
  ModelState get currentState => _currentState;
  String? get lastError => _lastError;
  int get lastDownloadedBytes => _lastDownloadedBytes;
  int get lastTotalBytes => _lastTotalBytes;
  Stream<ModelState> get modelStateStream => _stateController.stream;
  Stream<({int downloaded, int total})> get progressStream =>
      _progressController.stream;

  void _emit(ModelState state) {
    _currentState = state;
    if (!_stateController.isClosed) _stateController.add(state);
  }

  void _emitProgress(int downloaded, int total) {
    _lastDownloadedBytes = downloaded;
    _lastTotalBytes = total;
    if (!_progressController.isClosed) {
      _progressController.add((downloaded: downloaded, total: total));
    }
  }

  /// Switches the active local model spec and refreshes state.
  Future<void> setActiveModel(String modelId) async {
    final next = ModelDownloadConfig.specFor(modelId);
    if (next.id == _activeSpec.id) return;
    _nativePollTimer?.cancel();
    _nativePollTimer = null;
    _activeSpec = next;
    _lastError = null;
    _emitProgress(0, next.approxBytes);
    await refreshModelState();
  }

  /// Absolute path to the active model file on device.
  Future<String> getModelPath() async {
    final base = await _directoryProvider();
    final modelsDir = Directory(p.join(base.path, 'models'));
    if (!await modelsDir.exists()) {
      await modelsDir.create(recursive: true);
    }
    return p.join(modelsDir.path, _activeSpec.fileName);
  }

  /// Re-evaluates whether the model file is ready, paused, or actively
  /// downloading in Android DownloadManager.
  Future<void> refreshModelState() async {
    if (await isModelDownloaded()) {
      _lastError = null;
      _emit(ModelState.ready);
      return;
    }

    if (useNativeBackgroundDownloader && !kIsWeb && Platform.isAndroid) {
      final resumed = await _restoreNativeDownloadIfAny();
      if (resumed) return;
    }

    try {
      final partFile = File('${await getModelPath()}.download');
      if (await partFile.exists()) {
        final len = await partFile.length();
        if (len > 0) {
          _lastDownloadedBytes = len;
          _lastTotalBytes = _activeSpec.approxBytes;
          _emit(ModelState.paused);
          return;
        }
      }
    } catch (_) {}

    _emit(ModelState.notDownloaded);
  }

  Future<bool> _restoreNativeDownloadIfAny() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt(_prefDownloadId);
      final savedModelId = prefs.getString(_prefDownloadModelId);
      if (savedId == null || savedModelId != _activeSpec.id) return false;
      _activeNativeDownloadId = savedId;
      final res = await _nativeChannel.invokeMethod<Map<dynamic, dynamic>>(
        'queryDownload',
        {'downloadId': savedId, 'fileName': _activeSpec.fileName},
      );
      final status = res?['status'] as String? ?? 'missing';
      if (status == 'running' || status == 'pending' || status == 'paused') {
        final downloaded = (res?['downloadedBytes'] as num?)?.toInt() ?? 0;
        final total = (res?['totalBytes'] as num?)?.toInt() ?? _activeSpec.approxBytes;
        _emitProgress(downloaded, total > 0 ? total : _activeSpec.approxBytes);
        _emit(status == 'paused' ? ModelState.paused : ModelState.downloading);
        _attachNativeDownloadPoller(savedId);
        return true;
      }
      if (status == 'successful') {
        final localPath = res?['localPath'] as String?;
        if (localPath != null && File(localPath).existsSync()) {
          await _finalizeNativeDownload(localPath);
          return true;
        }
      }
      await _clearNativeDownloadPrefs();
    } catch (e) {
      debugPrint('[ModelRepository] restoreNativeDownload failed: $e');
    }
    return false;
  }

  Future<void> _finalizeNativeDownload(String localPath) async {
    final targetPath = await getModelPath();
    final sourceFile = File(localPath);
    if (localPath != targetPath && await sourceFile.exists()) {
      final targetFile = File(targetPath);
      if (await targetFile.exists()) await targetFile.delete();
      try {
        await sourceFile.rename(targetPath);
      } catch (_) {
        await sourceFile.copy(targetPath);
        await sourceFile.delete();
      }
    }
    await _clearNativeDownloadPrefs();
    _activeNativeDownloadId = null;
    await finalizeDownloadedModel();
  }

  Future<void> _clearNativeDownloadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefDownloadId);
    await prefs.remove(_prefDownloadModelId);
  }

  /// Quick existence + non-empty check (no hash, for performance).
  Future<bool> isModelDownloaded() async {
    try {
      final file = File(await getModelPath());
      if (!await file.exists()) return false;
      return await file.length() > 0;
    } catch (_) {
      return false;
    }
  }

  /// Scans the models directory and returns the first downloaded model ID from
  /// [ModelDownloadConfig.specs], or `null` if none exist on disk.
  Future<String?> findDownloadedModelId() async {
    try {
      final base = await _directoryProvider();
      final modelsDir = Directory(p.join(base.path, 'models'));
      if (!await modelsDir.exists()) return null;
      for (final spec in ModelDownloadConfig.specs) {
        final file = File(p.join(modelsDir.path, spec.fileName));
        if (await file.exists() && await file.length() > 0) {
          return spec.id;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Verifies the downloaded file's SHA-256 against the active spec hash using
  /// streaming I/O (constant memory footprint, never OOMs on multi-GB files).
  Future<Result<bool, AppError>> verifyModelIntegrity() async {
    try {
      final file = File(await getModelPath());
      if (!await file.exists()) {
        return Failure(AppError.notFound('Model file not found'));
      }
      final length = await file.length();
      if (length == 0) {
        return Failure(AppError.validation('Model file is empty'));
      }
      final expected = _activeSpec.sha256;
      if (expected.startsWith('PLACEHOLDER') || expected.isEmpty) {
        return const Success(true);
      }
      final digest = await sha256.bind(file.openRead()).first;
      final actual = digest.toString().toLowerCase();
      if (actual == expected.toLowerCase()) {
        return const Success(true);
      }
      return Failure(AppError.validation('llm.verifyFailed'));
    } catch (e) {
      return Failure(AppError.parse('Failed to verify model: $e'));
    }
  }

  /// After a download completes, verify integrity and either mark READY or
  /// delete the corrupt file and move to ERROR.
  Future<Result<void, AppError>> finalizeDownloadedModel() async {
    final verify = await verifyModelIntegrity();
    if (verify.isFailure) {
      final path = await getModelPath();
      final file = File(path);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      _lastError = verify.errorOrNull?.message;
      _emit(ModelState.error);
      return verify;
    }
    _lastError = null;
    _emit(ModelState.ready);
    return const Success(null);
  }

  /// Starts or resumes download for [_activeSpec].
  /// Uses HTTP Range requests for Dio streaming (supports seamless Pause/Resume)
  /// and Android `DownloadManager` when [useNativeBackgroundDownloader] is true
  /// and there is no existing Dio partial file.
  Future<Result<void, AppError>> startDownload({
    required void Function(int receivedBytes, int totalBytes) onProgress,
  }) async {
    _lastError = null;
    _pauseRequested = false;
    _emit(ModelState.downloading);

    final path = await getModelPath();
    final partPath = '$path.download';
    final partFile = File(partPath);
    final hasPartialFile =
        await partFile.exists() && await partFile.length() > 0;

    if (useNativeBackgroundDownloader &&
        !kIsWeb &&
        Platform.isAndroid &&
        !hasPartialFile) {
      return _startNativeBackgroundDownload(onProgress: onProgress);
    }

    _cancelToken = CancelToken();
    RandomAccessFile? raf;
    try {
      int existingBytes = 0;
      if (await partFile.exists()) {
        existingBytes = await partFile.length();
      }

      final options = Options(
        responseType: ResponseType.stream,
        headers: existingBytes > 0 ? {'Range': 'bytes=$existingBytes-'} : null,
      );

      final response = await _dio.get<ResponseBody>(
        _activeSpec.url,
        options: options,
        cancelToken: _cancelToken,
      );

      final statusCode = response.statusCode ?? 200;
      final isPartial = statusCode == 206;

      final mode =
          (isPartial && existingBytes > 0) ? FileMode.append : FileMode.write;
      raf = await partFile.open(mode: mode);

      int currentDownloaded =
          (isPartial && existingBytes > 0) ? existingBytes : 0;
      int totalBytes = _activeSpec.approxBytes;
      final contentLengthHeader =
          response.headers.value(Headers.contentLengthHeader);
      if (contentLengthHeader != null) {
        final cl = int.tryParse(contentLengthHeader) ?? 0;
        if (cl > 0) totalBytes = isPartial ? (cl + existingBytes) : cl;
      }

      final effectiveTotal = totalBytes > 0 ? totalBytes : currentDownloaded;
      _emitProgress(currentDownloaded, effectiveTotal);
      onProgress(currentDownloaded, effectiveTotal);

      final stream = response.data?.stream;
      if (stream == null) {
        await raf.close();
        raf = null;
        _lastError = 'Empty response body';
        _emit(ModelState.error);
        return Failure(AppError.parse('Download failed: Empty response'));
      }

      await for (final chunk in stream) {
        await raf.writeFrom(chunk);
        currentDownloaded += chunk.length;
        final chunkTotal = totalBytes > 0 ? totalBytes : currentDownloaded;
        _emitProgress(currentDownloaded, chunkTotal);
        onProgress(currentDownloaded, chunkTotal);
      }

      await raf.flush();
      await raf.close();
      raf = null;

      final finalFile = File(path);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(path);

      return await finalizeDownloadedModel();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        if (_pauseRequested) {
          _emit(ModelState.paused);
          return Failure(AppError.validation('Download paused'));
        }
        _emit(ModelState.notDownloaded);
        return Failure(AppError.validation('Download cancelled'));
      }
      if (isInsufficientSpaceError(e)) {
        _lastError = 'llm.insufficientSpace';
        _emit(ModelState.error);
        return Failure(AppError.validation('llm.insufficientSpace'));
      }
      final status = e.response?.statusCode;
      final detail = e.message ?? e.type.name;
      _lastError = status != null ? 'HTTP $status: $detail' : detail;
      _emit(ModelState.error);
      return Failure(AppError.parse('Download interrupted: $_lastError'));
    } on FileSystemException catch (e) {
      if (isInsufficientSpaceError(e)) {
        _lastError = 'llm.insufficientSpace';
        _emit(ModelState.error);
        return Failure(AppError.validation('llm.insufficientSpace'));
      }
      _lastError = e.message;
      _emit(ModelState.error);
      return Failure(AppError.parse('Download failed: ${e.message}'));
    } catch (e) {
      if (isInsufficientSpaceError(e)) {
        _lastError = 'llm.insufficientSpace';
        _emit(ModelState.error);
        return Failure(AppError.validation('llm.insufficientSpace'));
      }
      _lastError = e.toString();
      _emit(ModelState.error);
      return Failure(AppError.parse('Download failed: $e'));
    } finally {
      if (raf != null) {
        try {
          await raf.close();
        } catch (_) {}
      }
      _cancelToken = null;
    }
  }

  Future<Result<void, AppError>> _startNativeBackgroundDownload({
    required void Function(int receivedBytes, int totalBytes) onProgress,
  }) async {
    try {
      final downloadId = await _nativeChannel.invokeMethod<int>(
        'startBackgroundDownload',
        {
          'url': _activeSpec.url,
          'fileName': _activeSpec.fileName,
          'title': _activeSpec.displayName,
        },
      );
      if (downloadId == null) {
        _lastError = 'Failed to enqueue background download';
        _emit(ModelState.error);
        return Failure(AppError.parse(_lastError!));
      }

      _activeNativeDownloadId = downloadId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefDownloadId, downloadId);
      await prefs.setString(_prefDownloadModelId, _activeSpec.id);

      final completer = Completer<Result<void, AppError>>();
      _attachNativeDownloadPoller(
        downloadId,
        onProgress: onProgress,
        completer: completer,
      );

      return await completer.future;
    } catch (e) {
      debugPrint('[ModelRepository] native DownloadManager unavailable: $e');
      // Fallback cleanly to Dio streaming with Range resume.
      return _startDioFallback(onProgress: onProgress);
    }
  }

  void _attachNativeDownloadPoller(
    int downloadId, {
    void Function(int receivedBytes, int totalBytes)? onProgress,
    Completer<Result<void, AppError>>? completer,
  }) {
    _nativePollTimer?.cancel();
    _nativePollTimer = Timer.periodic(
      const Duration(milliseconds: 800),
      (timer) async {
        if (_pauseRequested || _activeNativeDownloadId != downloadId) {
          timer.cancel();
          if (completer != null && !completer.isCompleted) {
            completer.complete(
              Failure(
                AppError.validation(
                  _pauseRequested ? 'Download paused' : 'Download cancelled',
                ),
              ),
            );
          }
          return;
        }
        try {
          final res = await _nativeChannel.invokeMethod<Map<dynamic, dynamic>>(
            'queryDownload',
            {'downloadId': downloadId, 'fileName': _activeSpec.fileName},
          );
          final status = res?['status'] as String? ?? 'missing';
          final downloaded = (res?['downloadedBytes'] as num?)?.toInt() ?? 0;
          final total =
              (res?['totalBytes'] as num?)?.toInt() ?? _activeSpec.approxBytes;
          final effectiveTotal = total > 0 ? total : _activeSpec.approxBytes;
          _emitProgress(downloaded, effectiveTotal);
          onProgress?.call(downloaded, effectiveTotal);

          if (status == 'successful') {
            timer.cancel();
            final localPath = res?['localPath'] as String?;
            if (localPath != null) {
              await _finalizeNativeDownload(localPath);
            }
            if (completer != null && !completer.isCompleted) {
              completer.complete(
                _currentState == ModelState.ready
                    ? const Success(null)
                    : Failure(
                        AppError.validation(_lastError ?? 'llm.verifyFailed'),
                      ),
              );
            }
          } else if (status == 'failed' || status == 'missing') {
            timer.cancel();
            await _clearNativeDownloadPrefs();
            _activeNativeDownloadId = null;
            _lastError = 'Background download failed ($status)';
            _emit(ModelState.error);
            if (completer != null && !completer.isCompleted) {
              completer.complete(Failure(AppError.parse(_lastError!)));
            }
          }
        } catch (e) {
          timer.cancel();
          if (completer != null && !completer.isCompleted) {
            completer.complete(Failure(AppError.parse(e.toString())));
          }
        }
      },
    );
  }

  Future<Result<void, AppError>> _startDioFallback({
    required void Function(int receivedBytes, int totalBytes) onProgress,
  }) async {
    final savedFlag = useNativeBackgroundDownloader;
    if (!savedFlag) return Failure(AppError.parse('Download failed'));
    _cancelToken = CancelToken();
    RandomAccessFile? raf;
    try {
      final path = await getModelPath();
      final partFile = File('$path.download');
      final existingBytes =
          await partFile.exists() ? await partFile.length() : 0;
      final response = await _dio.get<ResponseBody>(
        _activeSpec.url,
        options: Options(
          responseType: ResponseType.stream,
          headers:
              existingBytes > 0 ? {'Range': 'bytes=$existingBytes-'} : null,
        ),
        cancelToken: _cancelToken,
      );
      final isPartial = (response.statusCode ?? 200) == 206;
      raf = await partFile.open(
        mode: (isPartial && existingBytes > 0)
            ? FileMode.append
            : FileMode.write,
      );
      int current = (isPartial && existingBytes > 0) ? existingBytes : 0;
      final total = _activeSpec.approxBytes;
      await for (final chunk in response.data!.stream) {
        await raf.writeFrom(chunk);
        current += chunk.length;
        _emitProgress(current, total);
        onProgress(current, total);
      }
      await raf.flush();
      await raf.close();
      raf = null;
      final finalFile = File(path);
      if (await finalFile.exists()) await finalFile.delete();
      await partFile.rename(path);
      return await finalizeDownloadedModel();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        _emit(_pauseRequested ? ModelState.paused : ModelState.notDownloaded);
        return Failure(AppError.validation(_pauseRequested ? 'Download paused' : 'Download cancelled'));
      }
      _lastError = e.message ?? e.type.name;
      _emit(ModelState.error);
      return Failure(AppError.parse(_lastError!));
    } finally {
      if (raf != null) {
        try {
          await raf.close();
        } catch (_) {}
      }
      _cancelToken = null;
    }
  }

  /// Pauses the active download while preserving partial bytes on disk so
  /// calling [startDownload] resumes where it left off.
  Future<void> pauseDownload() async {
    _pauseRequested = true;
    _nativePollTimer?.cancel();
    _nativePollTimer = null;

    if (_cancelToken != null) {
      _cancelToken?.cancel('Paused by user');
      _cancelToken = null;
    }

    if (_activeNativeDownloadId != null) {
      // DownloadManager doesn't expose a public pause API to third-party apps;
      // copy partial file if accessible into `.download` or cleanly stop job.
      try {
        final res = await _nativeChannel.invokeMethod<Map<dynamic, dynamic>>(
          'queryDownload',
          {
            'downloadId': _activeNativeDownloadId,
            'fileName': _activeSpec.fileName,
          },
        );
        final localPath = res?['localPath'] as String?;
        final partPath = '${await getModelPath()}.download';
        var preservedBytes = 0;
        if (localPath != null) {
          final localFile = File(localPath);
          if (localFile.existsSync()) {
            final len = await localFile.length();
            if (len > 0) {
              await localFile.copy(partPath);
              preservedBytes = len;
            }
          }
        }
        if (preservedBytes > 0) {
          _emitProgress(preservedBytes, _lastTotalBytes);
        } else {
          _emitProgress(0, _activeSpec.approxBytes);
        }
        await _nativeChannel.invokeMethod(
          'cancelDownload',
          {'downloadId': _activeNativeDownloadId},
        );
      } catch (e) {
        debugPrint('[ModelRepository] pause native download error: $e');
        _emitProgress(0, _activeSpec.approxBytes);
      } finally {
        await _clearNativeDownloadPrefs();
        _activeNativeDownloadId = null;
      }
    }

    _emit(ModelState.paused);
  }

  /// Cancels the active download and removes any partial `.download` file.
  Future<void> cancelDownload() async {
    _pauseRequested = false;
    _nativePollTimer?.cancel();
    _nativePollTimer = null;

    if (_cancelToken != null) {
      _cancelToken?.cancel('Cancelled by user');
      _cancelToken = null;
    }

    if (_activeNativeDownloadId != null) {
      try {
        await _nativeChannel.invokeMethod(
          'cancelDownload',
          {'downloadId': _activeNativeDownloadId},
        );
      } catch (_) {}
      await _clearNativeDownloadPrefs();
      _activeNativeDownloadId = null;
    }

    try {
      final partFile = File('${await getModelPath()}.download');
      if (await partFile.exists()) await partFile.delete();
    } catch (_) {}

    _lastDownloadedBytes = 0;
    _lastError = null;
    _emit(ModelState.notDownloaded);
  }

  /// Deletes the downloaded model file and any partial `.download` file.
  Future<void> deleteModel() async {
    await cancelDownload();
    try {
      final path = await getModelPath();
      final modelFile = File(path);
      if (await modelFile.exists()) await modelFile.delete();
      final partFile = File('$path.download');
      if (await partFile.exists()) await partFile.delete();
    } catch (e) {
      debugPrint('[ModelRepository] deleteModel failed: $e');
    }
    _emitProgress(0, _activeSpec.approxBytes);
    _lastError = null;
    _emit(ModelState.notDownloaded);
  }

  /// Checks strictly for real disk-full errors instead of matching generic
  /// words like "storage" (which appear in Android paths like `/storage/emulated/0`
  /// and CDN URLs).
  @visibleForTesting
  static bool isInsufficientSpaceError(Object e) {
    if (e is FileSystemException) {
      final code = e.osError?.errorCode;
      if (code == 28 || code == 112) return true;
      final osMsg = (e.osError?.message ?? '').toLowerCase();
      final msg = e.message.toLowerCase();
      return _containsDiskFullPhrase(osMsg) || _containsDiskFullPhrase(msg);
    }
    return _containsDiskFullPhrase(e.toString().toLowerCase());
  }

  static bool _containsDiskFullPhrase(String text) {
    return text.contains('no space left') ||
        text.contains('enospc') ||
        text.contains('disk full') ||
        text.contains('insufficient space') ||
        text.contains('insufficient storage') ||
        text.contains('not enough space');
  }

  void dispose() {
    _nativePollTimer?.cancel();
    _cancelToken?.cancel();
    _progressController.close();
    _stateController.close();
  }
}

/// Provider exposing the singleton [ModelRepository].
final modelRepositoryProvider = Provider<ModelRepository>((ref) {
  final repo = ModelRepository(
    useNativeBackgroundDownloader: !kIsWeb && Platform.isAndroid,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Convenience async provider for the current [ModelState].
final modelStateStreamProvider = StreamProvider<ModelState>((ref) {
  final repo = ref.watch(modelRepositoryProvider);
  return repo.modelStateStream;
});
