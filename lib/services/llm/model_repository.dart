import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/model_download_constants.dart';
import '../../../core/utils/result.dart';

/// Lifecycle states for the on-device LLM model.
enum ModelState {
  notDownloaded,
  downloading,
  loading,
  ready,
  error,
}

/// Repository responsible for downloading, verifying, and tracking the
/// on-device `.litertlm` model. It is intentionally model-agnostic: it only
/// consumes [ModelDownloadConfig], so swapping Gemma 4 E2B -> another model
/// requires no changes here.
class ModelRepository {
  ModelRepository({
    Dio? dio,
    Future<Directory> Function()? directoryProvider,
  })  : _dio = dio ?? Dio(),
        _directoryProvider = directoryProvider ?? getApplicationSupportDirectory {
    _emit(_currentState = ModelState.notDownloaded);
    refreshModelState();
  }

  final Dio _dio;
  final Future<Directory> Function() _directoryProvider;
  final StreamController<ModelState> _stateController =
      StreamController<ModelState>.broadcast();

  ModelState _currentState = ModelState.notDownloaded;
  String? _lastError;
  CancelToken? _cancelToken;

  ModelState get currentState => _currentState;
  String? get lastError => _lastError;
  Stream<ModelState> get modelStateStream => _stateController.stream;

  void _emit(ModelState state) {
    _currentState = state;
    if (!_stateController.isClosed) _stateController.add(state);
  }

  /// Absolute path to the model file on device.
  Future<String> getModelPath() async {
    final base = await _directoryProvider();
    final modelsDir = Directory(p.join(base.path, 'models'));
    if (!await modelsDir.exists()) {
      await modelsDir.create(recursive: true);
    }
    return p.join(modelsDir.path, ModelDownloadConfig.modelFileName);
  }

  /// Re-evaluates whether the model file is present and updates [ModelState].
  Future<void> refreshModelState() async {
    if (await isModelDownloaded()) {
      _emit(ModelState.ready);
    } else {
      _emit(ModelState.notDownloaded);
    }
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

  /// Verifies the downloaded file's SHA-256 against the pinned hash.
  /// When the pinned hash is still a placeholder, integrity is accepted
  /// (dev mode) but size/existence are still enforced by callers.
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
      const expected = ModelDownloadConfig.modelSha256;
      if (expected.startsWith('PLACEHOLDER')) {
        // No pinned hash yet — accept (dev mode).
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
        } catch (_) {
          /* ignore */
        }
      }
      _lastError = verify.errorOrNull?.message;
      _emit(ModelState.error);
      return verify;
    }
    _lastError = null;
    _emit(ModelState.ready);
    return const Success(null);
  }

  /// Starts the model download. Reports progress in bytes via [onProgress].
  /// Returns a [Result] so callers can surface specific failures
  /// (insufficient space, network, cancelled, hash mismatch).
  /// Starts or resumes the model download using HTTP Range requests.
  /// Reports progress in bytes via [onProgress].
  Future<Result<void, AppError>> startDownload({
    required void Function(int receivedBytes, int totalBytes) onProgress,
  }) async {
    _lastError = null;
    _emit(ModelState.downloading);
    _cancelToken = CancelToken();

    RandomAccessFile? raf;
    try {
      final path = await getModelPath();
      final partPath = '$path.download';
      final partFile = File(partPath);

      int existingBytes = 0;
      if (await partFile.exists()) {
        existingBytes = await partFile.length();
      }

      final options = Options(
        responseType: ResponseType.stream,
        headers: existingBytes > 0 ? {'Range': 'bytes=$existingBytes-'} : null,
      );

      final response = await _dio.get<ResponseBody>(
        ModelDownloadConfig.modelUrl,
        options: options,
        cancelToken: _cancelToken,
      );

      final statusCode = response.statusCode ?? 200;
      final isPartial = statusCode == 206;

      // If server does not accept Range, start afresh; otherwise append
      final mode = (isPartial && existingBytes > 0) ? FileMode.append : FileMode.write;
      raf = await partFile.open(mode: mode);

      int currentDownloaded = (isPartial && existingBytes > 0) ? existingBytes : 0;
      int totalBytes = 0;
      final contentLengthHeader = response.headers.value(Headers.contentLengthHeader);
      if (contentLengthHeader != null) {
        final cl = int.tryParse(contentLengthHeader) ?? 0;
        totalBytes = isPartial ? (cl + existingBytes) : cl;
      }

      onProgress(currentDownloaded, totalBytes > 0 ? totalBytes : currentDownloaded);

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
        onProgress(currentDownloaded, totalBytes > 0 ? totalBytes : currentDownloaded);
      }

      await raf.flush();
      await raf.close();
      raf = null;

      // Rename completed temp file to final destination
      final finalFile = File(path);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(path);

      return await finalizeDownloadedModel();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        _emit(ModelState.notDownloaded);
        return Failure(AppError.validation('Download paused'));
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

  void cancelDownload() {
    _cancelToken?.cancel('User cancelled');
    _cancelToken = null;
  }

  /// Checks strictly for real disk-full errors instead of matching generic
  /// words like "storage" (which appear in Android paths like `/storage/emulated/0`
  /// and CDN URLs).
  @visibleForTesting
  static bool isInsufficientSpaceError(Object e) {
    if (e is FileSystemException) {
      final code = e.osError?.errorCode;
      // 28 = ENOSPC (POSIX), 112 = ERROR_DISK_FULL (Windows)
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
    _cancelToken?.cancel();
    _stateController.close();
  }
}

/// Provider exposing the singleton [ModelRepository].
final modelRepositoryProvider = Provider<ModelRepository>((ref) {
  final repo = ModelRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Convenience async provider for the current [ModelState].
final modelStateStreamProvider = StreamProvider<ModelState>((ref) {
  final repo = ref.watch(modelRepositoryProvider);
  return repo.modelStateStream;
});
