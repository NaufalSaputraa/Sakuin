enum AiEngineMode { local, byok }

enum ByokProvider { gemini, openai, claude, openrouter, custom }

class AiModelOption {
  final String id;
  final String displayName;
  final String subtitle;
  final bool recommended;

  const AiModelOption({
    required this.id,
    required this.displayName,
    required this.subtitle,
    this.recommended = false,
  });
}

class LocalModelOption {
  final String id;
  final String displayName;
  final String sizeLabel;

  const LocalModelOption({
    required this.id,
    required this.displayName,
    required this.sizeLabel,
  });
}

class ByokModelCatalog {
  ByokModelCatalog._();

  static const List<LocalModelOption> localModels = [
    LocalModelOption(
      id: 'qwen3-0.6b',
      displayName: 'Qwen 3 0.6B (Ultra-Light)',
      sizeLabel: '~585 MB',
    ),
    LocalModelOption(
      id: 'qwen2.5-1.5b',
      displayName: 'Qwen 2.5 1.5B (Balanced)',
      sizeLabel: '~1.49 GB',
    ),
    LocalModelOption(
      id: 'gemma-4-e2b',
      displayName: 'Gemma 4 E2B',
      sizeLabel: '~2.39 GB',
    ),
    LocalModelOption(
      id: 'gemma-4-e4b',
      displayName: 'Gemma 4 E4B',
      sizeLabel: '~3.65 GB',
    ),
  ];

  static List<AiModelOption> defaultModelsFor(ByokProvider provider) {
    switch (provider) {
      case ByokProvider.gemini:
        return const [
          AiModelOption(
            id: 'gemini-3.8-flash',
            displayName: 'Gemini 3.8 Flash',
            subtitle: 'Fast multimodal reasoning',
            recommended: true,
          ),
          AiModelOption(
            id: 'gemini-3.5-flash-lite',
            displayName: 'Gemini 3.5 Flash-Lite',
            subtitle: 'Ultra-low latency & cost',
          ),
          AiModelOption(
            id: 'gemini-4-argon',
            displayName: 'Gemini 4 Argon',
            subtitle: 'Balanced analytical depth',
          ),
          AiModelOption(
            id: 'gemini-4-neon',
            displayName: 'Gemini 4 Neon',
            subtitle: 'High-throughput agentic model',
          ),
        ];
      case ByokProvider.openai:
        return const [
          AiModelOption(
            id: 'gpt-6.2-sol',
            displayName: 'GPT-6.2 Sol',
            subtitle: 'Balanced speed & accuracy',
            recommended: true,
          ),
          AiModelOption(
            id: 'gpt-6-luna',
            displayName: 'GPT-6 Luna',
            subtitle: 'Lightweight fast responses',
          ),
          AiModelOption(
            id: 'gpt-6.2-astra',
            displayName: 'GPT-6.2 Astra',
            subtitle: 'Deep financial reasoning',
          ),
        ];
      case ByokProvider.claude:
        return const [
          AiModelOption(
            id: 'claude-sonnet-5-5',
            displayName: 'Claude Sonnet 5.5',
            subtitle: 'Sharp structured guidance',
            recommended: true,
          ),
          AiModelOption(
            id: 'claude-haiku-5-5',
            displayName: 'Claude Haiku 5.5',
            subtitle: 'Instant concise replies',
          ),
          AiModelOption(
            id: 'claude-opus-5-5',
            displayName: 'Claude Opus 5.5',
            subtitle: 'Maximum analytical depth',
          ),
        ];
      case ByokProvider.openrouter:
        return const [
          AiModelOption(
            id: 'google/gemini-3.8-flash',
            displayName: 'Google: Gemini 3.8 Flash',
            subtitle: 'Via OpenRouter',
            recommended: true,
          ),
          AiModelOption(
            id: 'openai/gpt-6.2-sol',
            displayName: 'OpenAI: GPT-6.2 Sol',
            subtitle: 'Via OpenRouter',
          ),
          AiModelOption(
            id: 'anthropic/claude-sonnet-5-5',
            displayName: 'Anthropic: Claude Sonnet 5.5',
            subtitle: 'Via OpenRouter',
          ),
        ];
      case ByokProvider.custom:
        return const [
          AiModelOption(
            id: 'custom-model',
            displayName: 'Custom Model',
            subtitle: 'OpenAI-compatible /v1 endpoint',
            recommended: true,
          ),
        ];
    }
  }

  static String providerDisplayName(ByokProvider provider) {
    switch (provider) {
      case ByokProvider.gemini:
        return 'Google Gemini';
      case ByokProvider.openai:
        return 'OpenAI';
      case ByokProvider.claude:
        return 'Anthropic Claude';
      case ByokProvider.openrouter:
        return 'OpenRouter';
      case ByokProvider.custom:
        return 'Custom';
    }
  }

  static String defaultBaseUrl(ByokProvider provider) {
    switch (provider) {
      case ByokProvider.gemini:
        return 'https://generativelanguage.googleapis.com/v1beta';
      case ByokProvider.openai:
        return 'https://api.openai.com/v1';
      case ByokProvider.claude:
        return 'https://api.anthropic.com/v1';
      case ByokProvider.openrouter:
        return 'https://openrouter.ai/api/v1';
      case ByokProvider.custom:
        return 'https://api.example.com/v1';
    }
  }
}

class AiProviderConfig {
  final AiEngineMode engineMode;
  final ByokProvider provider;
  final String selectedModelId;
  final String selectedLocalModelId;
  final String customBaseUrl;
  final bool hasApiKey;
  final List<AiModelOption> fetchedModels;
  final bool isRefreshingModels;
  final String? statusMessage;

  const AiProviderConfig({
    this.engineMode = AiEngineMode.local,
    this.provider = ByokProvider.gemini,
    this.selectedModelId = 'gemini-3.8-flash',
    this.selectedLocalModelId = 'qwen3-0.6b',
    this.customBaseUrl = '',
    this.hasApiKey = false,
    this.fetchedModels = const [],
    this.isRefreshingModels = false,
    this.statusMessage,
  });

  AiProviderConfig copyWith({
    AiEngineMode? engineMode,
    ByokProvider? provider,
    String? selectedModelId,
    String? selectedLocalModelId,
    String? customBaseUrl,
    bool? hasApiKey,
    List<AiModelOption>? fetchedModels,
    bool? isRefreshingModels,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return AiProviderConfig(
      engineMode: engineMode ?? this.engineMode,
      provider: provider ?? this.provider,
      selectedModelId: selectedModelId ?? this.selectedModelId,
      selectedLocalModelId: selectedLocalModelId ?? this.selectedLocalModelId,
      customBaseUrl: customBaseUrl ?? this.customBaseUrl,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      fetchedModels: fetchedModels ?? this.fetchedModels,
      isRefreshingModels: isRefreshingModels ?? this.isRefreshingModels,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class ByokChatResponse {
  final String text;
  final String modelId;

  const ByokChatResponse({
    required this.text,
    required this.modelId,
  });
}
