import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/llm/byok_chat_service.dart';
import '../../../services/llm/model_repository.dart';
import '../domain/ai_provider_config.dart';

class AiConfigNotifier extends Notifier<AiProviderConfig> {
  static const _kEngineMode = 'pref_ai_engine_mode';
  static const _kProvider = 'pref_ai_byok_provider';
  static const _kModel = 'pref_ai_byok_model';
  static const _kLocalModel = 'pref_ai_local_model';
  static const _kBaseUrl = 'pref_ai_custom_base_url';

  bool _localModelOverridden = false;

  @override
  AiProviderConfig build() {
    _localModelOverridden = false;
    _loadFromStorage();
    return const AiProviderConfig();
  }

  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    final modeStr = prefs.getString(_kEngineMode);
    final providerStr = prefs.getString(_kProvider);
    final savedModel = prefs.getString(_kModel);
    final savedLocalModel = prefs.getString(_kLocalModel);
    final savedBaseUrl = prefs.getString(_kBaseUrl) ?? '';

    final mode = modeStr == AiEngineMode.byok.name
        ? AiEngineMode.byok
        : AiEngineMode.local;
    final provider = ByokProvider.values.firstWhere(
      (p) => p.name == providerStr,
      orElse: () => ByokProvider.gemini,
    );
    final defaultModel = ByokModelCatalog.defaultModelsFor(provider).first.id;
    final service = ref.read(byokChatServiceProvider);
    final key = await service.readApiKey(provider);
    if (!ref.mounted) return;
    final resolvedLocalModel = _localModelOverridden
        ? state.selectedLocalModelId
        : ((savedLocalModel != null && savedLocalModel.isNotEmpty)
            ? savedLocalModel
            : (await ref.read(modelRepositoryProvider).findDownloadedModelId() ??
                ByokModelCatalog.localModels.first.id));
    if (!ref.mounted) return;

    state = state.copyWith(
      engineMode: mode,
      provider: provider,
      selectedModelId: (savedModel != null && savedModel.isNotEmpty)
          ? savedModel
          : defaultModel,
      selectedLocalModelId:
          _localModelOverridden ? state.selectedLocalModelId : resolvedLocalModel,
      customBaseUrl: savedBaseUrl,
      hasApiKey: key != null && key.isNotEmpty,
    );
  }

  Future<void> setEngineMode(AiEngineMode mode) async {
    state = state.copyWith(engineMode: mode, clearStatusMessage: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEngineMode, mode.name);
  }

  Future<void> setProvider(ByokProvider provider) async {
    final defaultModel = ByokModelCatalog.defaultModelsFor(provider).first.id;
    final service = ref.read(byokChatServiceProvider);
    final key = await service.readApiKey(provider);

    state = state.copyWith(
      provider: provider,
      selectedModelId: defaultModel,
      hasApiKey: key != null && key.isNotEmpty,
      fetchedModels: const [],
      clearStatusMessage: true,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProvider, provider.name);
    await prefs.setString(_kModel, defaultModel);
  }

  Future<void> setSelectedModel(String modelId) async {
    final trimmed = modelId.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(selectedModelId: trimmed, clearStatusMessage: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kModel, trimmed);
  }

  Future<void> setSelectedLocalModel(String modelId) async {
    _localModelOverridden = true;
    state = state.copyWith(selectedLocalModelId: modelId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocalModel, modelId);
  }

  Future<void> setCustomBaseUrl(String baseUrl) async {
    final trimmed = baseUrl.trim();
    state = state.copyWith(customBaseUrl: trimmed);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, trimmed);
  }

  Future<void> saveApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) return;
    final service = ref.read(byokChatServiceProvider);
    await service.saveApiKey(state.provider, trimmed);
    state = state.copyWith(hasApiKey: true, clearStatusMessage: true);
  }

  Future<void> clearApiKey() async {
    final service = ref.read(byokChatServiceProvider);
    await service.deleteApiKey(state.provider);
    state = state.copyWith(
      hasApiKey: false,
      fetchedModels: const [],
      clearStatusMessage: true,
    );
  }

  Future<void> refreshModels({String? overrideApiKey}) async {
    final service = ref.read(byokChatServiceProvider);
    final key = (overrideApiKey != null && overrideApiKey.trim().isNotEmpty)
        ? overrideApiKey.trim()
        : await service.readApiKey(state.provider);

    if (key == null || key.isEmpty) {
      state = state.copyWith(statusMessage: 'API key is required');
      return;
    }

    state = state.copyWith(isRefreshingModels: true, clearStatusMessage: true);
    final result = await service.fetchAvailableModels(
      provider: state.provider,
      apiKey: key,
      customBaseUrl: state.customBaseUrl,
    );

    result.when(
      success: (models) {
        state = state.copyWith(
          fetchedModels: models,
          isRefreshingModels: false,
          statusMessage: '${models.length} models loaded',
        );
      },
      failure: (err) {
        state = state.copyWith(
          isRefreshingModels: false,
          statusMessage: err.message,
        );
      },
    );
  }
}

final aiConfigProvider =
    NotifierProvider<AiConfigNotifier, AiProviderConfig>(AiConfigNotifier.new);
