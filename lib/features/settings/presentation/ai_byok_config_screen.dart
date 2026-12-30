import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../chat/providers/gemma_chat_provider.dart';
import '../domain/ai_provider_config.dart';
import '../providers/ai_config_provider.dart';
import 'ai_model_section.dart';

/// `18B AI & BYOK Config` screen allowing users to choose between On-Device
/// LiteRT-LM (Gemma 4 E2B/E4B) and Cloud BYOK (Gemini, OpenAI, Claude,
/// OpenRouter, Custom OpenAI-compatible endpoints) with live model refresh.
class AiByokConfigScreen extends ConsumerStatefulWidget {
  const AiByokConfigScreen({super.key});

  @override
  ConsumerState<AiByokConfigScreen> createState() => _AiByokConfigScreenState();
}

class _AiByokConfigScreenState extends ConsumerState<AiByokConfigScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _baseUrlController = TextEditingController();
  final TextEditingController _customModelController = TextEditingController();
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cfg = ref.read(aiConfigProvider);
      if (cfg.customBaseUrl.isNotEmpty) {
        _baseUrlController.text = cfg.customBaseUrl;
      }
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    _customModelController.dispose();
    super.dispose();
  }

  List<AiModelOption> _mergedModels(AiProviderConfig config) {
    final defaults = ByokModelCatalog.defaultModelsFor(config.provider);
    if (config.fetchedModels.isEmpty) return defaults;

    final seen = <String>{};
    final merged = <AiModelOption>[];
    for (final m in defaults) {
      if (seen.add(m.id)) merged.add(m);
    }
    for (final m in config.fetchedModels) {
      if (seen.add(m.id)) merged.add(m);
    }
    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final config = ref.watch(aiConfigProvider);
    final notifier = ref.read(aiConfigProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text('ai_config.title'.tr())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _EngineToggleCard(
              key: const Key('ai_engine_mode_toggle'),
              mode: config.engineMode,
              onChanged: notifier.setEngineMode,
            ),
            const SizedBox(height: 16),
            if (config.engineMode == AiEngineMode.byok)
              ..._buildByokSections(context, theme, colors, config, notifier)
            else
              ..._buildLocalSections(theme, colors, config, notifier),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildByokSections(
    BuildContext context,
    ThemeData theme,
    SakuinThemeColors colors,
    AiProviderConfig config,
    AiConfigNotifier notifier,
  ) {
    final models = _mergedModels(config);
    return [
      Text('ai_config.provider_label'.tr(), style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: ByokProvider.values.map((provider) {
          final selected = config.provider == provider;
          return ChoiceChip(
            label: Text(ByokModelCatalog.providerDisplayName(provider)),
            selected: selected,
            selectedColor: colors.accentContainer,
            onSelected: (val) {
              if (val) {
                _apiKeyController.clear();
                notifier.setProvider(provider);
              }
            },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.borderHairline, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ai_config.api_key_label'.tr(),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (config.hasApiKey)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.incomeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ai_config.key_saved'.tr(),
                      style: SakuinTypography.microIndex(colors.income),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _apiKeyController,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                hintText: 'ai_config.api_key_hint'.tr(),
                filled: true,
                fillColor: colors.bgElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.borderHairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.borderHairline),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureKey
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                ),
              ),
            ),
            if (config.provider == ByokProvider.custom) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _baseUrlController,
                onChanged: notifier.setCustomBaseUrl,
                decoration: InputDecoration(
                  labelText: 'ai_config.base_url_label'.tr(),
                  hintText: 'https://api.example.com/v1',
                  filled: true,
                  fillColor: colors.bgElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.borderHairline),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final key = _apiKeyController.text.trim();
                      if (key.isEmpty) return;
                      await notifier.saveApiKey(key);
                      _apiKeyController.clear();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('ai_config.key_saved'.tr())),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.accentPrimary,
                      foregroundColor: colors.accentOnPrimary,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('ai_config.save_key'.tr()),
                  ),
                ),
                if (config.hasApiKey) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () async {
                      await notifier.clearApiKey();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.expense,
                      side: BorderSide(color: colors.borderStrong),
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('ai_config.clear_key'.tr()),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'ai_config.secure_storage_note'.tr(),
              style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('ai_config.model_label'.tr(), style: theme.textTheme.titleSmall),
          TextButton.icon(
            onPressed: config.isRefreshingModels
                ? null
                : () => notifier.refreshModels(
                      overrideApiKey: _apiKeyController.text.trim(),
                    ),
            icon: config.isRefreshingModels
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 16),
            label: Text('ai_config.refresh_models'.tr()),
          ),
        ],
      ),
      if (config.statusMessage != null) ...[
        Text(
          config.statusMessage!,
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 6),
      ],
      Material(
        color: colors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.borderHairline, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < models.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.borderHairline),
              _ModelOptionTile(
                option: models[i],
                isSelected: config.selectedModelId == models[i].id,
                onTap: () => notifier.setSelectedModel(models[i].id),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _customModelController,
              decoration: InputDecoration(
                hintText: 'ai_config.custom_model_hint'.tr(),
                filled: true,
                fillColor: colors.bgSurface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.borderHairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.borderHairline),
                ),
              ),
              onSubmitted: (val) {
                if (val.trim().isNotEmpty) {
                  notifier.setSelectedModel(val.trim());
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () {
              final id = _customModelController.text.trim();
              if (id.isNotEmpty) {
                notifier.setSelectedModel(id);
                _customModelController.clear();
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: colors.accentContainer,
              foregroundColor: colors.accentOnContainer,
              minimumSize: const Size(64, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildLocalSections(
    ThemeData theme,
    SakuinThemeColors colors,
    AiProviderConfig config,
    AiConfigNotifier notifier,
  ) {
    return [
      Text(
        'ai_config.local_models_title'.tr(),
        style: theme.textTheme.titleSmall,
      ),
      const SizedBox(height: 8),
      Material(
        color: colors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.borderHairline, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < ByokModelCatalog.localModels.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.borderHairline),
              ListTile(
                onTap: () {
                  final modelId = ByokModelCatalog.localModels[i].id;
                  notifier.setSelectedLocalModel(modelId);
                  ref.read(gemmaChatNotifierProvider.notifier).setActiveModel(modelId);
                },
                leading: Icon(
                  config.selectedLocalModelId ==
                          ByokModelCatalog.localModels[i].id
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: config.selectedLocalModelId ==
                          ByokModelCatalog.localModels[i].id
                      ? colors.accentPrimary
                      : colors.textMuted,
                ),
                title: Text(
                  ByokModelCatalog.localModels[i].displayName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: Text(
                  ByokModelCatalog.localModels[i].sizeLabel,
                  style: SakuinTypography.microIndex(colors.textMuted),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      const AiModelSection(),
    ];
  }
}

class _EngineToggleCard extends StatelessWidget {
  final AiEngineMode mode;
  final ValueChanged<AiEngineMode> onChanged;

  const _EngineToggleCard({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.bgSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildTab(
            context,
            label: 'ai_config.mode_local'.tr(),
            selected: mode == AiEngineMode.local,
            onTap: () => onChanged(AiEngineMode.local),
          ),
          _buildTab(
            context,
            label: 'ai_config.mode_byok'.tr(),
            selected: mode == AiEngineMode.byok,
            onTap: () => onChanged(AiEngineMode.byok),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = context.sakuinColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: selected ? colors.accentPrimary : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelOptionTile extends StatelessWidget {
  final AiModelOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModelOptionTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    return ListTile(
      onTap: onTap,
      leading: Icon(
        isSelected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_off_rounded,
        color: isSelected ? colors.accentPrimary : colors.textMuted,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              option.displayName,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (option.recommended) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: colors.accentContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'ai_config.recommended'.tr(),
                style: SakuinTypography.microIndex(colors.accentOnContainer),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        '${option.id} · ${option.subtitle}',
        style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
