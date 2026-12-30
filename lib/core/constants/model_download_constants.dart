/// Metadata describing a downloadable on-device `.litertlm` model.
class LocalModelSpec {
  const LocalModelSpec({
    required this.id,
    required this.displayName,
    required this.sizeLabel,
    required this.fileName,
    required this.url,
    required this.sha256,
    required this.approxBytes,
    this.isDownloadable = true,
  });

  final String id;
  final String displayName;
  final String sizeLabel;
  final String fileName;
  final String url;
  final String sha256;
  final int approxBytes;
  final bool isDownloadable;
}

/// Centralized, swappable configuration for on-device LLM models.
///
/// Models are NOT bundled in `assets/` (keeps APK small). They are
/// downloaded at runtime to app-private storage (or via Android
/// `DownloadManager` in the background).
class ModelDownloadConfig {
  const ModelDownloadConfig._();

  static const LocalModelSpec qwen3_06b = LocalModelSpec(
    id: 'qwen3-0.6b',
    displayName: 'Qwen 3 0.6B (Ultra-Light)',
    sizeLabel: '~585 MB',
    fileName: 'qwen3-0.6b.litertlm',
    url:
        'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B.litertlm',
    sha256:
        'c5f39b4191926786c3e6668b62af4d6eb15248dfc7a5348252a9b406f33f2108',
    approxBytes: 613722264,
  );

  static const LocalModelSpec qwen25_15b = LocalModelSpec(
    id: 'qwen2.5-1.5b',
    displayName: 'Qwen 2.5 1.5B (Balanced)',
    sizeLabel: '~1.49 GB',
    fileName: 'qwen2.5-1.5b-q8.litertlm',
    url:
        'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/main/Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    sha256:
        'c4a9b7289365ab80fe599b844b77ad253eb3c53fb0e5d963d699146a6f01255e',
    approxBytes: 1597922856,
  );

  static const LocalModelSpec gemma4E2b = LocalModelSpec(
    id: 'gemma-4-e2b',
    displayName: 'Gemma 4 E2B (On-Device)',
    sizeLabel: '~2.39 GB',
    fileName: 'gemma-4-e2b.litertlm',
    url:
        'https://huggingface.co/soniqo/Gemma-4-E2B-LiteRT-LM/resolve/main/model.litertlm',
    sha256:
        '3adf576e432f6417003f0a84a758945958581b22a030ba392affa172d6755a8c',
    approxBytes: 2560950272,
  );

  static const List<LocalModelSpec> specs = [
    qwen3_06b,
    qwen25_15b,
    gemma4E2b,
  ];

  /// Resolves the download spec for a given model ID.
  /// Defaults to [gemma4E2b] for backward compatibility or unlisted variants.
  static LocalModelSpec specFor(String modelId) {
    final normalized = modelId.trim().toLowerCase();
    for (final spec in specs) {
      if (spec.id == normalized) return spec;
    }
    return gemma4E2b;
  }

  // Legacy default constants kept for backward compatibility.
  static const String modelUrl =
      'https://huggingface.co/soniqo/Gemma-4-E2B-LiteRT-LM/resolve/main/model.litertlm';
  static const String modelSha256 =
      '3adf576e432f6417003f0a84a758945958581b22a030ba392affa172d6755a8c';
  static const int requiredSpaceBytes = 5 * 1024 * 1024 * 1024;
  static const String modelFileName = 'gemma-4-e2b.litertlm';
  static const String displayName = 'Gemma 4 E2B (On-Device)';
  static const String displaySize = '~2.39 GB';
}
