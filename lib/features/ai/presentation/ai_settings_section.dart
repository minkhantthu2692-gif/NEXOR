import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/ai_configuration_controller.dart';
import '../domain/ai_api_key_metadata.dart';
import '../domain/ai_configuration_exceptions.dart';
import '../domain/ai_model.dart';
import '../domain/ai_model_option.dart';
import '../domain/ai_provider.dart';
import '../domain/ai_task.dart';

/// Material 3 Settings section for optional BYOK AI providers, secure key
/// entries, dynamic model discovery, a global default model, and optional
/// per-task overrides.
class AiSettingsSection extends StatefulWidget {
  const AiSettingsSection({
    super.key,
    required this.controller,
  });

  final AiConfigurationController controller;

  static const Key heroKey = Key('settings-ai-hero');
  static const Key addProviderButtonKey = Key('settings-ai-add-provider');
  static const Key operationErrorKey = Key('settings-ai-operation-error');
  static const Key retryButtonKey = Key('settings-ai-retry');
  static const Key resetButtonKey = Key('settings-ai-reset');
  static const Key overridesToggleKey = Key('settings-ai-overrides-toggle');
  static const Key addTaskOverrideButtonKey = Key('settings-ai-add-override');
  static const Key globalModelButtonKey = Key('settings-ai-global-model');
  static const Key providerTypeFieldKey = Key('settings-ai-provider-type');
  static const Key providerLabelFieldKey = Key('settings-ai-provider-label');
  static const Key providerBaseUrlFieldKey =
      Key('settings-ai-provider-base-url');
  static const Key providerSaveButtonKey = Key('settings-ai-provider-save');
  static const Key keyLabelFieldKey = Key('settings-ai-key-label');
  static const Key keySecretFieldKey = Key('settings-ai-key-secret');
  static const Key keySaveButtonKey = Key('settings-ai-key-save');
  static const Key modelSearchFieldKey = Key('settings-ai-model-search');
  static const Key modelSearchClearKey = Key('settings-ai-model-search-clear');

  static Key providerCardKey(String providerId) {
    return Key('settings-ai-provider-$providerId');
  }

  static Key providerMenuButtonKey(String providerId) {
    return Key('settings-ai-provider-menu-$providerId');
  }

  static Key providerTypeOptionKey(AiProviderType type) {
    return Key('settings-ai-provider-type-${type.storageKey}');
  }

  static Key addKeyButtonKey(String providerId) {
    return Key('settings-ai-add-key-$providerId');
  }

  static Key refreshModelsButtonKey(String providerId) {
    return Key('settings-ai-refresh-models-$providerId');
  }

  static Key removeProviderButtonKey(String providerId) {
    return Key('settings-ai-remove-provider-$providerId');
  }

  static Key keyRowKey(String keyId) {
    return Key('settings-ai-key-$keyId');
  }

  static Key testKeyButtonKey(String keyId) {
    return Key('settings-ai-test-key-$keyId');
  }

  static Key removeKeyButtonKey(String keyId) {
    return Key('settings-ai-remove-key-$keyId');
  }

  static Key taskOverrideButtonKey(AiTask task) {
    return Key('settings-ai-task-${task.storageKey}');
  }

  static Key removeTaskOverrideButtonKey(AiTask task) {
    return Key('settings-ai-remove-task-override-${task.storageKey}');
  }

  static Key overrideTaskOptionKey(AiTask task) {
    return Key('settings-ai-override-task-${task.storageKey}');
  }

  static Key modelOptionKey(AiModelRef ref) {
    return Key(
      'settings-ai-model-option-${ref.providerId}-${ref.modelId}',
    );
  }

  static const Key useGlobalDefaultOptionKey =
      Key('settings-ai-model-use-global');

  @override
  State<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends State<AiSettingsSection> {
  bool _overridesExpanded = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant AiSettingsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _showOperationError() {
    final message = widget.controller.operationError?.message;
    if (!mounted || message == null) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addProvider() async {
    final draft = await showDialog<_ProviderDraft>(
      context: context,
      builder: (context) => const _AddProviderDialog(),
    );
    if (draft == null || !mounted) {
      return;
    }
    final provider = await widget.controller.addProvider(
      type: draft.type,
      label: draft.label,
      baseUrl: draft.baseUrl,
    );
    if (!mounted) {
      return;
    }
    if (provider == null) {
      _showOperationError();
    }
  }

  Future<void> _addKey(AiProvider provider) async {
    final draft = await showDialog<_KeyDraft>(
      context: context,
      builder: (context) => _AddKeyDialog(provider: provider),
    );
    if (draft == null || !mounted) {
      return;
    }
    final metadata = await widget.controller.addKey(
      providerId: provider.id,
      label: draft.label,
      secret: draft.secret,
    );
    if (!mounted) {
      return;
    }
    if (metadata == null) {
      _showOperationError();
    }
  }

  Future<void> _testKey(AiApiKeyMetadata key) async {
    final succeeded = await widget.controller.testKey(key.id);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _refreshModels(AiProvider provider) async {
    final succeeded = await widget.controller.refreshModels(provider.id);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    } else if (widget.controller.discoveredModels
        .where((option) => option.providerId == provider.id)
        .isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No models were returned.')),
        );
    }
  }

  Future<bool> _confirmRemoval({
    required String title,
    required String message,
    String confirmLabel = 'Remove',
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_outline, color: colorScheme.error),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  Future<void> _removeProvider(AiProvider provider) async {
    final confirmed = await _confirmRemoval(
      title: 'Remove provider?',
      message: 'Remove ${provider.label} and its stored API keys from NEXOR? '
          'Its model selections will also be cleared.',
    );
    if (!confirmed || !mounted) {
      return;
    }
    final succeeded = await widget.controller.removeProvider(provider.id);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _removeKey(AiApiKeyMetadata key) async {
    final confirmed = await _confirmRemoval(
      title: 'Remove API key?',
      message: 'Remove the stored API key "${key.label}" from this device?',
    );
    if (!confirmed || !mounted) {
      return;
    }
    final succeeded = await widget.controller.removeKey(key.id);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _pickGlobalModel() async {
    final result = await showDialog<_ModelSelection>(
      context: context,
      builder: (context) => _ModelPickerDialog(
        controller: widget.controller,
        title: 'Global default model',
        current: widget.controller.configuration.defaultModel,
        allowUseGlobalDefault: false,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    final succeeded = await widget.controller.setDefaultModel(result.ref);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _pickTaskOverride(AiTask task) async {
    final result = await showDialog<_ModelSelection>(
      context: context,
      builder: (context) => _ModelPickerDialog(
        controller: widget.controller,
        title: '${task.label} model',
        current: widget.controller.configuration.taskOverrides[task],
        allowUseGlobalDefault: true,
        globalDefault: widget.controller.configuration.defaultModel,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    final succeeded = await widget.controller.setTaskOverride(task, result.ref);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _removeTaskOverride(AiTask task) async {
    final succeeded = await widget.controller.setTaskOverride(task, null);
    if (!mounted) {
      return;
    }
    if (!succeeded) {
      _showOperationError();
    }
  }

  Future<void> _addOverride() async {
    final unoverridden = AiTask.values
        .where(
          (task) =>
              !widget.controller.configuration.taskOverrides.containsKey(task),
        )
        .toList(growable: false);
    if (unoverridden.isEmpty) {
      return;
    }
    final task = await showDialog<AiTask>(
      context: context,
      builder: (context) => _OverrideTaskPickerDialog(tasks: unoverridden),
    );
    if (task == null || !mounted) {
      return;
    }
    await _pickTaskOverride(task);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHero(context),
        const SizedBox(height: NexorSpacing.xxl),
        switch (controller.status) {
          AiConfigurationStatus.loading => const _AiLoadingView(),
          AiConfigurationStatus.error => _AiLoadErrorView(
              error: controller.loadError,
              operationError: controller.operationError,
              isSaving: controller.isSaving,
              onRetry: () => unawaited(controller.load()),
              onReset: () => unawaited(controller.resetToDefaults()),
            ),
          AiConfigurationStatus.ready => _buildReady(context, controller),
        },
      ],
    );
  }

  Widget _buildHero(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      key: AiSettingsSection.heroKey,
      margin: EdgeInsets.zero,
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(NexorRadii.medium),
              ),
              child: Icon(
                Icons.auto_awesome,
                size: 24,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Configuration',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xs),
                  Text(
                    'Manage providers, API keys, and models for each AI feature.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReady(
    BuildContext context,
    AiConfigurationController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final config = controller.configuration;
    final isSaving = controller.isSaving;
    final unoverriddenTasks = AiTask.values
        .where((task) => !config.taskOverrides.containsKey(task))
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.operationError != null) ...[
          Card(
            key: AiSettingsSection.operationErrorKey,
            margin: EdgeInsets.zero,
            color: colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    color: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: NexorSpacing.md),
                  Expanded(
                    child: Text(
                      controller.operationError!.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: NexorSpacing.xl),
        ],
        _SectionHeader(
          icon: Icons.cloud_outlined,
          title: 'Providers',
          description: 'Connect a model provider and manage its API keys.',
          trailing: FilledButton.tonalIcon(
            key: AiSettingsSection.addProviderButtonKey,
            onPressed: isSaving ? null : _addProvider,
            icon: const Icon(Icons.add),
            label: const Text('Add provider'),
          ),
        ),
        const SizedBox(height: NexorSpacing.md),
        if (config.providers.isEmpty)
          const _EmptyProvidersCard()
        else
          for (var index = 0; index < config.providers.length; index++) ...[
            if (index > 0) const SizedBox(height: NexorSpacing.md),
            _buildProvider(
              context,
              config.providers[index],
              config.keysForProvider(config.providers[index].id),
            ),
          ],
        const SizedBox(height: NexorSpacing.xxl),
        const _SectionHeader(
          icon: Icons.auto_awesome_outlined,
          title: 'Model usage',
          description:
              'One global default model drives AI tasks unless you add a '
              'per-task override.',
        ),
        const SizedBox(height: NexorSpacing.md),
        _buildGlobalDefaultCard(context, controller),
        const SizedBox(height: NexorSpacing.xxl),
        _buildOverridesHeader(context),
        AnimatedSize(
          duration: NexorMotion.medium,
          curve: NexorMotion.standard,
          alignment: Alignment.topCenter,
          child: _overridesExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: NexorSpacing.md),
                  child: _buildOverridesCard(
                    context,
                    controller,
                    unoverriddenTasks,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: NexorSpacing.xxl),
        const _PrivacyNote(),
      ],
    );
  }

  Widget _buildGlobalDefaultCard(
    BuildContext context,
    AiConfigurationController controller,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final defaultModel = controller.configuration.defaultModel;
    final isSaving = controller.isSaving;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Container(
          padding: const EdgeInsets.all(NexorSpacing.md),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(NexorRadii.medium),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(NexorRadii.medium),
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: 20,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: NexorSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Global default model',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: NexorSpacing.xxs),
                    Text(
                      defaultModel == null
                          ? 'Not set'
                          : controller.describeModel(defaultModel),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: defaultModel == null
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: NexorSpacing.sm),
              FilledButton.tonal(
                key: AiSettingsSection.globalModelButtonKey,
                onPressed: isSaving ? null : _pickGlobalModel,
                child: Text(defaultModel == null ? 'Set' : 'Change'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverridesHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: _overridesExpanded
          ? 'Collapse model overrides'
          : 'Expand model overrides',
      child: InkWell(
        key: AiSettingsSection.overridesToggleKey,
        onTap: () {
          setState(() {
            _overridesExpanded = !_overridesExpanded;
          });
        },
        borderRadius: BorderRadius.circular(NexorRadii.medium),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: NexorSpacing.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _IconBadge(icon: Icons.tune),
              const SizedBox(width: NexorSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Override Models',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: NexorSpacing.xxs),
                    Text(
                      'Assign specific models to individual tasks.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: NexorSpacing.sm),
              Icon(
                _overridesExpanded ? Icons.expand_less : Icons.expand_more,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverridesCard(
    BuildContext context,
    AiConfigurationController controller,
    List<AiTask> unoverriddenTasks,
  ) {
    final isSaving = controller.isSaving;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < AiTask.values.length; index++) ...[
              if (index > 0) const SizedBox(height: NexorSpacing.sm),
              _buildTaskRow(context, controller, AiTask.values[index]),
            ],
            if (unoverriddenTasks.isNotEmpty) ...[
              const SizedBox(height: NexorSpacing.sm),
              OutlinedButton.icon(
                key: AiSettingsSection.addTaskOverrideButtonKey,
                onPressed: isSaving ? null : () => unawaited(_addOverride()),
                icon: const Icon(Icons.add),
                label: const Text('Add model override'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProvider(
    BuildContext context,
    AiProvider provider,
    List<AiApiKeyMetadata> keys,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = widget.controller;
    final isSaving = controller.isSaving;
    final isRefreshing = controller.isRefreshingProvider(provider.id);
    final status = _providerStatus(keys);
    final subtitle = provider.type == AiProviderType.openAiCompatible
        ? '${provider.type.label} · ${provider.baseUrl}'
        : provider.type.label;

    return Card(
      key: AiSettingsSection.providerCardKey(provider.id),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconBadge(icon: _providerIcon(provider.type), size: 44),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: NexorSpacing.xxs),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: NexorSpacing.sm),
                      _StatusPill(status: status),
                    ],
                  ),
                ),
                const SizedBox(width: NexorSpacing.xs),
                if (isRefreshing)
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else
                  PopupMenuButton<_ProviderMenuAction>(
                    key: AiSettingsSection.providerMenuButtonKey(provider.id),
                    tooltip: 'Provider actions',
                    enabled: !isSaving,
                    icon: const Icon(Icons.more_vert),
                    onSelected: (action) {
                      switch (action) {
                        case _ProviderMenuAction.refresh:
                          unawaited(_refreshModels(provider));
                        case _ProviderMenuAction.remove:
                          unawaited(_removeProvider(provider));
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<_ProviderMenuAction>(
                        key: AiSettingsSection.refreshModelsButtonKey(
                          provider.id,
                        ),
                        value: _ProviderMenuAction.refresh,
                        enabled: !isRefreshing && keys.isNotEmpty,
                        child: const Row(
                          children: [
                            Icon(Icons.refresh, size: 20),
                            SizedBox(width: NexorSpacing.md),
                            Text('Refresh models'),
                          ],
                        ),
                      ),
                      PopupMenuItem<_ProviderMenuAction>(
                        key: AiSettingsSection.removeProviderButtonKey(
                          provider.id,
                        ),
                        value: _ProviderMenuAction.remove,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: colorScheme.error,
                            ),
                            const SizedBox(width: NexorSpacing.md),
                            Text(
                              'Remove provider',
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: NexorSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: NexorSpacing.sm),
            if (keys.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: NexorSpacing.xs),
                child: Text(
                  'No API keys yet. Add a key to test the connection and '
                  'discover models.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (var index = 0; index < keys.length; index++) ...[
                if (index > 0) const SizedBox(height: NexorSpacing.sm),
                _buildKeyRow(context, keys[index]),
              ],
            const SizedBox(height: NexorSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: AiSettingsSection.addKeyButtonKey(provider.id),
                onPressed: isSaving ? null : () => unawaited(_addKey(provider)),
                icon: const Icon(Icons.key),
                label: const Text('Add API key'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyRow(BuildContext context, AiApiKeyMetadata key) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = widget.controller;
    final isSaving = controller.isSaving;
    final statusColor = switch (key.status) {
      AiKeyHealthStatus.healthy => colorScheme.primary,
      AiKeyHealthStatus.failed => colorScheme.error,
      AiKeyHealthStatus.untested => colorScheme.onSurfaceVariant,
    };
    final statusIcon = switch (key.status) {
      AiKeyHealthStatus.healthy => Icons.check_circle,
      AiKeyHealthStatus.failed => Icons.error_outline,
      AiKeyHealthStatus.untested => Icons.radio_button_unchecked,
    };

    return Container(
      key: AiSettingsSection.keyRowKey(key.id),
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.md,
        NexorSpacing.xs,
        NexorSpacing.xs,
        NexorSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(NexorRadii.medium),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.key_outlined,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: NexorSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  key.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: NexorSpacing.xxs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(statusIcon, size: 14, color: statusColor),
                    ),
                    const SizedBox(width: NexorSpacing.xs),
                    Expanded(
                      child: Text(
                        _healthLabel(context, key),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (controller.isTestingKey(key.id))
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: NexorSpacing.md),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              key: AiSettingsSection.testKeyButtonKey(key.id),
              tooltip: 'Test key',
              onPressed: isSaving ? null : () => unawaited(_testKey(key)),
              icon: const Icon(Icons.fact_check_outlined, size: 20),
            ),
          IconButton(
            key: AiSettingsSection.removeKeyButtonKey(key.id),
            tooltip: 'Remove key',
            onPressed: isSaving ? null : () => unawaited(_removeKey(key)),
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskRow(
    BuildContext context,
    AiConfigurationController controller,
    AiTask task,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final config = controller.configuration;
    final override = config.taskOverrides[task];
    final globalDefault = config.defaultModel;
    final subtitle = override != null
        ? 'Override: ${controller.describeModel(override)}'
        : globalDefault != null
            ? 'Uses global default (${controller.describeModel(globalDefault)})'
            : 'Uses global default (not set)';
    final isSaving = controller.isSaving;

    return Container(
      padding: const EdgeInsets.all(NexorSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(NexorRadii.medium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: override != null
                      ? colorScheme.primaryContainer
                      : colorScheme.surface,
                  borderRadius: BorderRadius.circular(NexorRadii.medium),
                ),
                child: Icon(
                  _taskIcon(task),
                  size: 20,
                  color: override != null
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: NexorSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: NexorSpacing.xxs),
                    Text(
                      _taskDescription(task),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: NexorSpacing.xs),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: override != null
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (override != null) ...[
                const SizedBox(width: NexorSpacing.xs),
                IconButton(
                  key: AiSettingsSection.removeTaskOverrideButtonKey(task),
                  tooltip: 'Remove ${task.label.toLowerCase()} override',
                  onPressed: isSaving
                      ? null
                      : () => unawaited(
                            _removeTaskOverride(task),
                          ),
                  icon: const Icon(Icons.close),
                ),
              ],
            ],
          ),
          const SizedBox(height: NexorSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: AiSettingsSection.taskOverrideButtonKey(task),
              onPressed:
                  isSaving ? null : () => unawaited(_pickTaskOverride(task)),
              icon: Icon(override != null ? Icons.swap_horiz : Icons.add),
              label: Text(override != null ? 'Change model' : 'Choose model'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiLoadingView extends StatelessWidget {
  const _AiLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Text(
                'Loading AI settings…',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiLoadErrorView extends StatelessWidget {
  const _AiLoadErrorView({
    required this.error,
    required this.operationError,
    required this.isSaving,
    required this.onRetry,
    required this.onReset,
  });

  final AiConfigurationException? error;
  final AiConfigurationException? operationError;
  final bool isSaving;
  final VoidCallback onRetry;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(NexorRadii.medium),
                  ),
                  child: Icon(
                    Icons.error_outline,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: NexorSpacing.xs),
                    child: Text(
                      "Couldn't load AI settings",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: NexorSpacing.md),
            Text(
              _describeLoadError(error),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (operationError != null) ...[
              const SizedBox(height: NexorSpacing.sm),
              Text(
                operationError!.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: NexorSpacing.lg),
            Wrap(
              spacing: NexorSpacing.sm,
              runSpacing: NexorSpacing.sm,
              children: [
                FilledButton.icon(
                  key: AiSettingsSection.retryButtonKey,
                  onPressed: isSaving ? null : onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
                OutlinedButton.icon(
                  key: AiSettingsSection.resetButtonKey,
                  onPressed: isSaving ? null : onReset,
                  icon: const Icon(Icons.restore),
                  label: const Text('Reset AI settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _describeLoadError(AiConfigurationException? error) {
  return switch (error) {
    InvalidAiConfigurationException() =>
      'The saved AI configuration appears to be damaged. Retry, or reset AI '
          'settings to start fresh.',
    UnsupportedAiConfigurationSchemaException() =>
      'The saved AI configuration was created by a newer version of NEXOR. '
          'Retry after updating, or reset AI settings (this replaces the newer '
          'configuration).',
    AiOperationException() =>
      'AI settings could not be loaded from local storage. Please try again.',
    null => 'AI settings could not be loaded.',
  };
}

String _healthLabel(BuildContext context, AiApiKeyMetadata key) {
  final base = switch (key.status) {
    AiKeyHealthStatus.untested => 'Not tested',
    AiKeyHealthStatus.healthy => 'Healthy',
    AiKeyHealthStatus.failed => 'Check failed',
  };
  final checkedAt = key.checkedAt;
  if (checkedAt == null) {
    return base;
  }
  final date = MaterialLocalizations.of(context).formatShortDate(
    checkedAt.toLocal(),
  );
  return '$base · last checked $date';
}

enum _ProviderMenuAction { refresh, remove }

enum _ProviderStatus { active, needsAttention, untested, notConfigured }

_ProviderStatus _providerStatus(List<AiApiKeyMetadata> keys) {
  if (keys.isEmpty) {
    return _ProviderStatus.notConfigured;
  }
  if (keys.any((key) => key.status == AiKeyHealthStatus.failed)) {
    return _ProviderStatus.needsAttention;
  }
  if (keys.any((key) => key.status == AiKeyHealthStatus.healthy)) {
    return _ProviderStatus.active;
  }
  return _ProviderStatus.untested;
}

extension on _ProviderStatus {
  String get label => switch (this) {
        _ProviderStatus.active => 'Active',
        _ProviderStatus.needsAttention => 'Needs attention',
        _ProviderStatus.untested => 'Untested',
        _ProviderStatus.notConfigured => 'Not configured',
      };
}

IconData _providerIcon(AiProviderType type) {
  return switch (type) {
    AiProviderType.gemini => Icons.auto_awesome,
    AiProviderType.openRouter => Icons.alt_route,
    AiProviderType.groq => Icons.bolt,
    AiProviderType.openAiCompatible => Icons.dns_outlined,
  };
}

String _providerTypeDescription(AiProviderType type) {
  return switch (type) {
    AiProviderType.gemini => 'Google AI models through the Gemini API',
    AiProviderType.openRouter => 'One API for many hosted model providers',
    AiProviderType.groq => 'Low-latency hosted inference',
    AiProviderType.openAiCompatible => 'Your own OpenAI-compatible endpoint',
  };
}

IconData _taskIcon(AiTask task) {
  return switch (task) {
    AiTask.assistant => Icons.chat_bubble_outline,
    AiTask.translator => Icons.translate,
    AiTask.editor => Icons.edit_note,
  };
}

String _taskDescription(AiTask task) {
  return switch (task) {
    AiTask.assistant => 'Chat and assistant features',
    AiTask.translator => 'Translation features',
    AiTask.editor => 'Document editing help',
  };
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    this.size = 36,
    this.backgroundColor,
    this.foregroundColor,
  });

  final IconData icon;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor ?? colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(NexorRadii.medium),
      ),
      child: Icon(
        icon,
        size: size * 0.55,
        color: foregroundColor ?? colorScheme.onSecondaryContainer,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.description,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        _IconBadge(icon: icon),
        const SizedBox(width: NexorSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: NexorSpacing.xxs),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: NexorSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final _ProviderStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (background, foreground) = switch (status) {
      _ProviderStatus.active => (
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer
        ),
      _ProviderStatus.needsAttention => (
          colorScheme.errorContainer,
          colorScheme.onErrorContainer
        ),
      _ProviderStatus.untested => (
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer
        ),
      _ProviderStatus.notConfigured => (
          colorScheme.surfaceContainerHighest,
          colorScheme.onSurfaceVariant,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NexorSpacing.sm,
        vertical: NexorSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(NexorRadii.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: NexorSpacing.xs),
          Text(
            status.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyProvidersCard extends StatelessWidget {
  const _EmptyProvidersCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NexorSpacing.lg,
          vertical: NexorSpacing.xl,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconBadge(
              icon: Icons.cloud_off_outlined,
              backgroundColor: colorScheme.surfaceContainerHighest,
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: NexorSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No AI providers configured yet.',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xxs),
                  Text(
                    'Add a provider to connect a model service and store its '
                    'API keys securely.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(NexorSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(NexorRadii.medium),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.lock_outline,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: NexorSpacing.sm),
          Expanded(
            child: Text(
              'API keys are stored in secure device storage, are never shown '
              'again, and are never included in settings backups or logs. '
              'NEXOR sends content to a provider only when you start an AI '
              'action.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _ProviderDraft {
  const _ProviderDraft({
    required this.type,
    required this.label,
    required this.baseUrl,
  });

  final AiProviderType type;
  final String? label;
  final String? baseUrl;
}

final class _AddProviderDialog extends StatefulWidget {
  const _AddProviderDialog();

  @override
  State<_AddProviderDialog> createState() => _AddProviderDialogState();
}

class _AddProviderDialogState extends State<_AddProviderDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _baseUrlController = TextEditingController();
  AiProviderType _type = AiProviderType.gemini;

  @override
  void dispose() {
    _labelController.dispose();
    _baseUrlController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final trimmedLabel = _labelController.text.trim();
    Navigator.of(context).pop(
      _ProviderDraft(
        type: _type,
        label: trimmedLabel.isEmpty ? null : trimmedLabel,
        baseUrl: _type == AiProviderType.openAiCompatible
            ? _baseUrlController.text.trim()
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCustom = _type == AiProviderType.openAiCompatible;
    return AlertDialog(
      title: const Text('Add AI provider'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose a provider to connect.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: NexorSpacing.md),
              Container(
                key: AiSettingsSection.providerTypeFieldKey,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(NexorRadii.medium),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0;
                        index < AiProviderType.values.length;
                        index++) ...[
                      if (index > 0) const Divider(height: 1),
                      _ProviderTypeOption(
                        type: AiProviderType.values[index],
                        selected: AiProviderType.values[index] == _type,
                        onTap: () {
                          setState(() {
                            _type = AiProviderType.values[index];
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: NexorSpacing.lg),
              TextFormField(
                key: AiSettingsSection.providerLabelFieldKey,
                controller: _labelController,
                maxLength: 100,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Display name (optional)',
                  hintText: 'Defaults to the provider type',
                ),
              ),
              if (isCustom) ...[
                const SizedBox(height: NexorSpacing.md),
                TextFormField(
                  key: AiSettingsSection.providerBaseUrlFieldKey,
                  controller: _baseUrlController,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    hintText: 'https://api.example.com/v1',
                  ),
                  validator: (value) {
                    try {
                      AiProvider.normalizeCustomBaseUrl(value ?? '');
                      return null;
                    } on InvalidAiConfigurationException catch (error) {
                      return error.message;
                    }
                  },
                ),
                const SizedBox(height: NexorSpacing.sm),
                Text(
                  'HTTPS is required except for localhost/loopback hosts. '
                  'Model discovery uses /models on this base URL.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: AiSettingsSection.providerSaveButtonKey,
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _ProviderTypeOption extends StatelessWidget {
  const _ProviderTypeOption({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final AiProviderType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground =
        selected ? colorScheme.onSecondaryContainer : colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colorScheme.secondaryContainer : colorScheme.surface,
        child: InkWell(
          key: AiSettingsSection.providerTypeOptionKey(type),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Row(
              children: [
                _IconBadge(
                  icon: _providerIcon(type),
                  backgroundColor: selected
                      ? colorScheme.surface
                      : colorScheme.surfaceContainerHigh,
                  foregroundColor: selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: NexorSpacing.xxs),
                      Text(
                        _providerTypeDescription(type),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: selected
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: NexorSpacing.sm),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 22,
                  color: selected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _KeyDraft {
  const _KeyDraft({
    required this.label,
    required this.secret,
  });

  final String? label;
  final String secret;
}

final class _AddKeyDialog extends StatefulWidget {
  const _AddKeyDialog({required this.provider});

  final AiProvider provider;

  @override
  State<_AddKeyDialog> createState() => _AddKeyDialogState();
}

class _AddKeyDialogState extends State<_AddKeyDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _secretController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final trimmedLabel = _labelController.text.trim();
    Navigator.of(context).pop(
      _KeyDraft(
        label: trimmedLabel.isEmpty ? null : trimmedLabel,
        secret: _secretController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add key for ${widget.provider.label}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: AiSettingsSection.keyLabelFieldKey,
                controller: _labelController,
                maxLength: 100,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Key name (optional)',
                  hintText: 'For example, Personal',
                ),
              ),
              const SizedBox(height: NexorSpacing.md),
              TextFormField(
                key: AiSettingsSection.keySecretFieldKey,
                controller: _secretController,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const <String>[AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'API key',
                  helperText: 'Stored securely on this device.',
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) {
                    return 'Enter an API key';
                  }
                  if (trimmed.length > 4096 ||
                      trimmed.contains('\n') ||
                      trimmed.contains('\r')) {
                    return 'API key contains unsupported characters';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: AiSettingsSection.keySaveButtonKey,
          onPressed: _submit,
          child: const Text('Save key'),
        ),
      ],
    );
  }
}

final class _ModelSelection {
  const _ModelSelection(this.ref);

  final AiModelRef? ref;
}

final class _ModelPickerDialog extends StatefulWidget {
  const _ModelPickerDialog({
    required this.controller,
    required this.title,
    required this.current,
    required this.allowUseGlobalDefault,
    this.globalDefault,
  });

  final AiConfigurationController controller;
  final String title;
  final AiModelRef? current;
  final bool allowUseGlobalDefault;
  final AiModelRef? globalDefault;

  @override
  State<_ModelPickerDialog> createState() => _ModelPickerDialogState();
}

class _ModelPickerDialogState extends State<_ModelPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = widget.controller;
    final options = controller.availableModels;
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? options
        : options.where((option) {
            final provider =
                controller.configuration.providerById(option.providerId);
            final providerLabel = provider?.label ?? option.providerId;
            return option.label.toLowerCase().contains(query) ||
                option.modelId.toLowerCase().contains(query) ||
                providerLabel.toLowerCase().contains(query);
          }).toList(growable: false);
    final showSearch = options.isNotEmpty;
    final showEmptySearch = showSearch && filtered.isEmpty;
    final showNoModels = !showSearch;
    const noModelsMessage =
        'No models available yet. Add a provider and API key, then refresh '
        'models.';

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showSearch) ...[
              TextField(
                key: AiSettingsSection.modelSearchFieldKey,
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _query = value;
                  });
                },
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search models',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: AiSettingsSection.modelSearchClearKey,
                          tooltip: 'Clear search',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: NexorSpacing.md),
            ],
            if (showEmptySearch)
              _ModelPickerMessage(
                icon: Icons.search_off,
                message:
                    'No models match "${_query.trim()}". Try a different name '
                    'or provider.',
              )
            else if (showNoModels && !widget.allowUseGlobalDefault)
              const _ModelPickerMessage(
                icon: Icons.memory,
                message: noModelsMessage,
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (widget.allowUseGlobalDefault) ...[
                      _ModelChoiceTile(
                        tileKey: AiSettingsSection.useGlobalDefaultOptionKey,
                        icon: Icons.auto_awesome_outlined,
                        title: 'Use global default',
                        subtitle: widget.globalDefault == null
                            ? 'Not set'
                            : controller.describeModel(widget.globalDefault!),
                        selected: widget.current == null,
                        onTap: () => Navigator.of(context).pop(
                          const _ModelSelection(null),
                        ),
                      ),
                      if (filtered.isNotEmpty)
                        const SizedBox(height: NexorSpacing.sm),
                    ],
                    for (var index = 0; index < filtered.length; index++) ...[
                      _ModelChoiceTile(
                        tileKey: AiSettingsSection.modelOptionKey(
                          filtered[index].ref,
                        ),
                        icon: Icons.memory,
                        title: filtered[index].label,
                        subtitle: _optionSubtitle(
                          controller,
                          filtered[index],
                        ),
                        selected: widget.current == filtered[index].ref,
                        onTap: () => Navigator.of(context).pop(
                          _ModelSelection(filtered[index].ref),
                        ),
                      ),
                      if (index < filtered.length - 1)
                        const SizedBox(height: NexorSpacing.sm),
                    ],
                    if (showNoModels && widget.allowUseGlobalDefault) ...[
                      const SizedBox(height: NexorSpacing.sm),
                      Text(
                        noModelsMessage,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  String _optionSubtitle(
    AiConfigurationController controller,
    AiModelOption option,
  ) {
    final provider = controller.configuration.providerById(option.providerId);
    final providerLabel = provider?.label ?? option.providerId;
    return '$providerLabel · ${option.modelId}';
  }
}

class _ModelPickerMessage extends StatelessWidget {
  const _ModelPickerMessage({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.symmetric(
        horizontal: NexorSpacing.md,
        vertical: NexorSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(NexorRadii.medium),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: NexorSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelChoiceTile extends StatelessWidget {
  const _ModelChoiceTile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground =
        selected ? colorScheme.onSecondaryContainer : colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colorScheme.secondaryContainer : colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NexorRadii.medium),
          side: BorderSide(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: tileKey,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.surface
                        : colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(NexorRadii.small),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: NexorSpacing.xxs),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: selected
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: NexorSpacing.sm),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 22,
                  color: selected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _OverrideTaskPickerDialog extends StatelessWidget {
  const _OverrideTaskPickerDialog({required this.tasks});

  final List<AiTask> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return AlertDialog(
      title: const Text('Add model override'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose which task should use a specific model.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: NexorSpacing.md),
            for (var index = 0; index < tasks.length; index++) ...[
              if (index > 0) const SizedBox(height: NexorSpacing.sm),
              _OverrideTaskOption(task: tasks[index]),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _OverrideTaskOption extends StatelessWidget {
  const _OverrideTaskOption({required this.task});

  final AiTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NexorRadii.medium),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: AiSettingsSection.overrideTaskOptionKey(task),
          onTap: () => Navigator.of(context).pop(task),
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Row(
              children: [
                _IconBadge(icon: _taskIcon(task)),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: NexorSpacing.xxs),
                      Text(
                        _taskDescription(task),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: NexorSpacing.sm),
                Icon(
                  Icons.chevron_right,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
