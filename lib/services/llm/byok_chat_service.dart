import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/utils/result.dart';
import '../../features/chat/services/sakuin_ai_action_executor.dart';
import '../../features/settings/domain/ai_provider_config.dart';

class ByokChatService {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  ByokChatService({
    Dio? dio,
    FlutterSecureStorage? storage,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 45),
              ),
            ),
        _storage = storage ?? const FlutterSecureStorage();

  String _storageKey(ByokProvider provider) => 'byok_api_key_${provider.name}';

  Future<void> saveApiKey(ByokProvider provider, String apiKey) async {
    await _storage.write(key: _storageKey(provider), value: apiKey.trim());
  }

  Future<String?> readApiKey(ByokProvider provider) async {
    final val = await _storage.read(key: _storageKey(provider));
    if (val == null || val.trim().isEmpty) return null;
    return val.trim();
  }

  Future<void> deleteApiKey(ByokProvider provider) async {
    await _storage.delete(key: _storageKey(provider));
  }

  String _resolveBaseUrl(ByokProvider provider, String? customBaseUrl) {
    if (provider == ByokProvider.custom) {
      final raw = (customBaseUrl ?? '').trim();
      if (raw.isNotEmpty) {
        return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
      }
    }
    return ByokModelCatalog.defaultBaseUrl(provider);
  }

  Future<Result<List<AiModelOption>, AppError>> fetchAvailableModels({
    required ByokProvider provider,
    required String apiKey,
    String? customBaseUrl,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      return const Failure(ValidationError('API key is required'));
    }

    try {
      final baseUrl = _resolveBaseUrl(provider, customBaseUrl);
      final Response<dynamic> response;

      if (provider == ByokProvider.gemini) {
        response = await _dio.get(
          '$baseUrl/models',
          queryParameters: {'key': trimmedKey},
        );
        final rawList = (response.data?['models'] as List<dynamic>?) ?? const [];
        final parsed = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) {
              final rawName = (m['name'] as String?) ?? '';
              final id = rawName.startsWith('models/')
                  ? rawName.substring('models/'.length)
                  : rawName;
              final display = (m['displayName'] as String?) ?? id;
              return AiModelOption(
                id: id,
                displayName: display,
                subtitle: 'Live Gemini catalog',
              );
            })
            .where((m) => m.id.isNotEmpty)
            .toList();
        return Success(parsed);
      }

      if (provider == ByokProvider.claude) {
        response = await _dio.get(
          '$baseUrl/models',
          options: Options(
            headers: {
              'x-api-key': trimmedKey,
              'anthropic-version': '2023-06-01',
            },
          ),
        );
      } else {
        response = await _dio.get(
          '$baseUrl/models',
          options: Options(
            headers: {
              'Authorization': 'Bearer $trimmedKey',
            },
          ),
        );
      }

      final rawList = (response.data?['data'] as List<dynamic>?) ?? const [];
      final parsed = rawList
          .whereType<Map<String, dynamic>>()
          .map((m) {
            final id = (m['id'] as String?) ?? '';
            final display = (m['display_name'] as String?) ??
                (m['name'] as String?) ??
                id;
            return AiModelOption(
              id: id,
              displayName: display,
              subtitle: 'Live ${ByokModelCatalog.providerDisplayName(provider)} catalog',
            );
          })
          .where((m) => m.id.isNotEmpty)
          .toList();
      return Success(parsed);
    } on DioException catch (e) {
      return Failure(
        ParseError(e.message ?? 'Failed to fetch models'),
      );
    } catch (e) {
      return Failure(ParseError(e.toString()));
    }
  }

  Future<Result<ByokChatResponse, AppError>> generateReply({
    required AiProviderConfig config,
    required String apiKey,
    required String userPrompt,
    required String financialContext,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      return const Failure(ValidationError('API key is required'));
    }

    final systemPrompt =
        'You are Sakuin AI, a concise personal finance assistant that can also control the app. '
        'Reply in the same language as the user (Indonesian or English), '
        'ground all numbers strictly in the provided financial facts, and keep advice practical.\n\n'
        '${SakuinAiActionExecutor.aiActionSystemInstructions}\n\n'
        '$financialContext';

    try {
      final baseUrl = _resolveBaseUrl(config.provider, config.customBaseUrl);
      final modelId = config.selectedModelId.trim().isNotEmpty
          ? config.selectedModelId.trim()
          : ByokModelCatalog.defaultModelsFor(config.provider).first.id;

      if (config.provider == ByokProvider.gemini) {
        final response = await _dio.post(
          '$baseUrl/models/$modelId:generateContent',
          queryParameters: {'key': trimmedKey},
          data: {
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': userPrompt},
                ],
              },
            ],
          },
        );
        final candidates =
            (response.data?['candidates'] as List<dynamic>?) ?? const [];
        final first =
            candidates.isNotEmpty ? candidates.first as Map<String, dynamic> : null;
        final parts =
            (first?['content']?['parts'] as List<dynamic>?) ?? const [];
        final text = parts
            .whereType<Map<String, dynamic>>()
            .map((p) => (p['text'] as String?) ?? '')
            .join()
            .trim();
        if (text.isEmpty) {
          return const Failure(ParseError('Empty response from Gemini'));
        }
        return Success(ByokChatResponse(text: text, modelId: modelId));
      }

      if (config.provider == ByokProvider.claude) {
        final response = await _dio.post(
          '$baseUrl/messages',
          options: Options(
            headers: {
              'x-api-key': trimmedKey,
              'anthropic-version': '2023-06-01',
              'content-type': 'application/json',
            },
          ),
          data: {
            'model': modelId,
            'max_tokens': 1024,
            'system': systemPrompt,
            'messages': [
              {'role': 'user', 'content': userPrompt},
            ],
          },
        );
        final content =
            (response.data?['content'] as List<dynamic>?) ?? const [];
        final text = content
            .whereType<Map<String, dynamic>>()
            .map((c) => (c['text'] as String?) ?? '')
            .join()
            .trim();
        if (text.isEmpty) {
          return const Failure(ParseError('Empty response from Claude'));
        }
        return Success(ByokChatResponse(text: text, modelId: modelId));
      }

      // OpenAI, OpenRouter, or Custom OpenAI-compatible
      final response = await _dio.post(
        '$baseUrl/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $trimmedKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': modelId,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userPrompt},
          ],
        },
      );
      final choices = (response.data?['choices'] as List<dynamic>?) ?? const [];
      final first =
          choices.isNotEmpty ? choices.first as Map<String, dynamic> : null;
      final text = ((first?['message']?['content'] as String?) ?? '').trim();
      if (text.isEmpty) {
        return const Failure(ParseError('Empty response from provider'));
      }
      return Success(ByokChatResponse(text: text, modelId: modelId));
    } on DioException catch (e) {
      return Failure(ParseError(_formatDioError(e)));
    } catch (e) {
      return Failure(ParseError(e.toString()));
    }
  }

  String _formatDioError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String? providerMsg;
    if (data is Map) {
      final errObj = data['error'];
      if (errObj is Map && errObj['message'] is String) {
        providerMsg = (errObj['message'] as String).trim();
      } else if (data['message'] is String) {
        providerMsg = (data['message'] as String).trim();
      }
    }
    final detail = (providerMsg != null && providerMsg.isNotEmpty)
        ? providerMsg
        : (e.message ?? e.type.name);
    return status != null ? 'HTTP $status: $detail' : detail;
  }
}

final byokChatServiceProvider = Provider<ByokChatService>((ref) {
  return ByokChatService();
});
