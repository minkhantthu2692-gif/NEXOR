import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../design_system/design_system.dart';
import '../../ai/application/ai_configuration_controller.dart';
import '../../ai/domain/ai_task.dart';
import '../../settings/application/settings_controller.dart';
import '../application/translator_controller.dart';
import '../domain/translation_history_entry.dart';
import '../domain/translator_exceptions.dart';
import '../domain/translator_language.dart';
import 'translator_language_picker.dart';
import 'translator_prompt_picker.dart';

class TranslatorPage extends StatefulWidget {
  const TranslatorPage({
    super.key,
    required this.controller,
    required this.aiController,
    required this.settingsController,
    required this.onOpenSettings,
  });

  final TranslatorController controller;
  final AiConfigurationController aiController;
  final SettingsController settingsController;
  final VoidCallback onOpenSettings;

  static const Key sourceLanguageButtonKey = Key('translator-source-language');
  static const Key targetLanguageButtonKey = Key('translator-target-language');
  static const Key swapLanguagesButtonKey = Key('translator-swap-languages');
  static const Key textFieldKey = Key('translator-input-field');
  static const Key characterCounterKey = Key('translator-character-counter');
  static const Key promptStyleButtonKey = Key('translator-prompt-style');
  static const Key translateButtonKey = Key('translator-translate-button');
  static const Key errorCardKey = Key('translator-error-card');
  static const Key retryButtonKey = Key('translator-retry-button');
  static const Key resultCardKey = Key('translator-result-card');
  static const Key resultTextKey = Key('translator-result-text');
  static const Key copyResultButtonKey = Key('translator-copy-result');
  static const Key resultRetryButtonKey = Key('translator-result-retry');
  static const Key historyListKey = Key('translator-history-list');
  static const Key historyEmptyKey = Key('translator-history-empty');
  static const Key warningKey = Key('translator-warning');
  static const Key aiSetupCardKey = Key('translator-ai-setup-card');
  static const Key openSettingsButtonKey = Key('translator-open-settings');
  static const Key loadRetryButtonKey = Key('translator-load-retry');

  static Key historyEntryKey(String id) => Key('translator-history-entry-$id');

  static Key historyCopyKey(String id) => Key('translator-history-copy-$id');

  static Key historyRetryKey(String id) => Key('translator-history-retry-$id');

  @override
  State<TranslatorPage> createState() => _TranslatorPageState();
}

class _TranslatorPageState extends State<TranslatorPage> {
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    widget.aiController.addListener(_onChanged);
    widget.settingsController.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant TranslatorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
    if (oldWidget.aiController != widget.aiController) {
      oldWidget.aiController.removeListener(_onChanged);
      widget.aiController.addListener(_onChanged);
    }
    if (oldWidget.settingsController != widget.settingsController) {
      oldWidget.settingsController.removeListener(_onChanged);
      widget.settingsController.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    widget.aiController.removeListener(_onChanged);
    widget.settingsController.removeListener(_onChanged);
    _textController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickSourceLanguage() async {
    final selected = await showTranslatorLanguagePicker(
      context,
      title: 'Source language',
      includeAutoDetect: true,
      recent: widget.controller.recentLanguages(),
      frequent: widget.controller.frequentLanguages(),
      selectedCode: widget.controller.sourceLanguageCode,
    );
    if (selected != null) {
      widget.controller.setSourceLanguageCode(selected.code);
    }
  }

  Future<void> _pickTargetLanguage() async {
    final selected = await showTranslatorLanguagePicker(
      context,
      title: 'Target language',
      includeAutoDetect: false,
      recent: widget.controller.recentLanguages(),
      frequent: widget.controller.frequentLanguages(),
      selectedCode: widget.controller.targetLanguageCode,
    );
    if (selected != null) {
      widget.controller.setTargetLanguageCode(selected.code);
    }
  }

  Future<void> _pickPromptStyle() async {
    await showTranslatorPromptPicker(
      context,
      controller: widget.controller,
    );
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  void _retryHistoryEntry(TranslationHistoryEntry entry) {
    _textController.value = TextEditingValue(
      text: entry.sourceText,
      selection: TextSelection.collapsed(offset: entry.sourceText.length),
    );
    setState(() {});
    unawaited(widget.controller.retryEntry(entry));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return SafeArea(
      child: switch (controller.status) {
        TranslatorStatus.loading => const _TranslatorLoadingView(),
        TranslatorStatus.error => _TranslatorLoadErrorView(
            error: controller.loadError,
            onRetry: () => unawaited(controller.load()),
          ),
        TranslatorStatus.ready => _buildReady(context),
      },
    );
  }

  Widget _buildReady(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = widget.controller;
    final limit = controller.inputLimit;
    final characterCount = _textController.text.runes.length;
    final overLimit = characterCount > limit;
    final isTranslating = controller.isTranslating;
    final sourceCode = controller.sourceLanguageCode;
    final targetCode = controller.targetLanguageCode;
    final aiController = widget.aiController;
    final aiReady = aiController.status == AiConfigurationStatus.ready;
    final hasModel =
        aiReady && aiController.effectiveModelFor(AiTask.translator) != null;
    final result = controller.currentResult;
    final sectionStyle = theme.textTheme.titleSmall?.copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.w600,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.xxxl,
      ),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: colorScheme.primary),
                const SizedBox(width: NexorSpacing.md),
                Expanded(
                  child: Text(
                    'Translation uses your configured AI provider. Language '
                    'coverage and quality depend on the selected provider and '
                    'model. Text is sent only when you tap Translate.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!hasModel) ...[
          const SizedBox(height: NexorSpacing.md),
          Card(
            key: TranslatorPage.aiSetupCardKey,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aiController.status == AiConfigurationStatus.loading
                        ? 'Checking AI settings…'
                        : 'No translation model is configured. Add a provider, '
                            'API key, and model in Settings > AI. The '
                            'Translator task can also use its own model '
                            'override.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  FilledButton.tonalIcon(
                    key: TranslatorPage.openSettingsButtonKey,
                    onPressed: widget.onOpenSettings,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Open AI settings'),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: NexorSpacing.lg),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _LanguageSelectorButton(
                    key: TranslatorPage.sourceLanguageButtonKey,
                    label: 'Source',
                    languageName: TranslatorLanguages.nameFor(sourceCode),
                    onTap: () => unawaited(_pickSourceLanguage()),
                  ),
                ),
                IconButton(
                  key: TranslatorPage.swapLanguagesButtonKey,
                  tooltip: 'Swap languages',
                  onPressed: sourceCode == TranslatorLanguage.autoDetectCode
                      ? null
                      : controller.swapLanguages,
                  icon: const Icon(Icons.swap_horiz),
                ),
                Expanded(
                  child: _LanguageSelectorButton(
                    key: TranslatorPage.targetLanguageButtonKey,
                    label: 'Target',
                    languageName: TranslatorLanguages.nameFor(targetCode),
                    onTap: () => unawaited(_pickTargetLanguage()),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: NexorSpacing.lg),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(NexorSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: TranslatorPage.textFieldKey,
                  controller: _textController,
                  minLines: 4,
                  maxLines: 8,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Text to translate',
                    hintText: 'Enter or paste text here…',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: NexorSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$characterCount / ${_formatNumber(limit)} characters',
                        key: TranslatorPage.characterCounterKey,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: overLimit
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (overLimit)
                      Text(
                        'Over limit',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                if (overLimit) ...[
                  const SizedBox(height: NexorSpacing.xs),
                  Text(
                    'Shorten the text or change the limit in Settings before '
                    'translating.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: NexorSpacing.md),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            key: TranslatorPage.promptStyleButtonKey,
            leading: const Icon(Icons.tune),
            title: const Text('Style'),
            subtitle: Text(
              '${controller.activePromptLabel} · '
              '${controller.activePromptCategoryLabel}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => unawaited(_pickPromptStyle()),
          ),
        ),
        const SizedBox(height: NexorSpacing.lg),
        FilledButton.icon(
          key: TranslatorPage.translateButtonKey,
          onPressed: isTranslating
              ? null
              : () => unawaited(controller.translate(_textController.text)),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          icon: isTranslating
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.onPrimary,
                  ),
                )
              : const Icon(Icons.translate),
          label: Text(isTranslating ? 'Translating…' : 'Translate'),
        ),
        if (controller.errorMessage != null) ...[
          const SizedBox(height: NexorSpacing.lg),
          Card(
            key: TranslatorPage.errorCardKey,
            margin: EdgeInsets.zero,
            color: colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: NexorSpacing.sm),
                      Expanded(
                        child: Text(
                          controller.errorMessage!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (controller.canRetry) ...[
                    const SizedBox(height: NexorSpacing.sm),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        key: TranslatorPage.retryButtonKey,
                        onPressed: () => unawaited(controller.retry()),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (controller.warningMessage != null) ...[
          const SizedBox(height: NexorSpacing.sm),
          Text(
            controller.warningMessage!,
            key: TranslatorPage.warningKey,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
        if (result != null) ...[
          const SizedBox(height: NexorSpacing.lg),
          _TranslationResultCard(
            entry: result,
            onCopy: () => unawaited(_copy(result.translatedText)),
            onRetry: () => unawaited(controller.retry()),
          ),
        ],
        const SizedBox(height: NexorSpacing.xxl),
        Text('History', style: sectionStyle),
        const SizedBox(height: NexorSpacing.sm),
        if (controller.history.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.lg),
              child: Text(
                'No translations yet.',
                key: TranslatorPage.historyEmptyKey,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Column(
            key: TranslatorPage.historyListKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in controller.history)
                Padding(
                  padding: const EdgeInsets.only(bottom: NexorSpacing.sm),
                  child: _HistoryEntryCard(
                    key: TranslatorPage.historyEntryKey(entry.id),
                    entry: entry,
                    onCopy: () => unawaited(_copy(entry.translatedText)),
                    onRetry: () => _retryHistoryEntry(entry),
                  ),
                ),
            ],
          ),
        const SizedBox(height: NexorSpacing.md),
        Text(
          'History and custom prompts are saved on this device.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _LanguageSelectorButton extends StatelessWidget {
  const _LanguageSelectorButton({
    super.key,
    required this.label,
    required this.languageName,
    required this.onTap,
  });

  final String label;
  final String languageName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: NexorSpacing.md,
          vertical: NexorSpacing.sm,
        ),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NexorRadii.large),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: NexorSpacing.xxs),
          Text(
            languageName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

class _TranslationResultCard extends StatelessWidget {
  const _TranslationResultCard({
    required this.entry,
    required this.onCopy,
    required this.onRetry,
  });

  final TranslationHistoryEntry entry;
  final VoidCallback onCopy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      key: TranslatorPage.resultCardKey,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate, color: colorScheme.primary),
                const SizedBox(width: NexorSpacing.sm),
                Expanded(
                  child: Text(
                    'Translation',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: NexorSpacing.xs),
            Text(
              '${entry.promptLabel} · ${entry.engineLabel}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: NexorSpacing.md),
            SelectableText(
              entry.translatedText,
              key: TranslatorPage.resultTextKey,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: NexorSpacing.md),
            Wrap(
              spacing: NexorSpacing.sm,
              runSpacing: NexorSpacing.sm,
              children: [
                OutlinedButton.icon(
                  key: TranslatorPage.copyResultButtonKey,
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copy'),
                ),
                OutlinedButton.icon(
                  key: TranslatorPage.resultRetryButtonKey,
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({
    super.key,
    required this.entry,
    required this.onCopy,
    required this.onRetry,
  });

  final TranslationHistoryEntry entry;
  final VoidCallback onCopy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final localTime = entry.createdAt.toLocal();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(NexorSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${TranslatorLanguages.nameFor(entry.sourceLanguageCode)} '
                    '→ ${TranslatorLanguages.nameFor(entry.targetLanguageCode)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: NexorSpacing.sm),
                Text(
                  localizations.formatShortDate(localTime),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: NexorSpacing.sm),
            Text(
              entry.sourceText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: NexorSpacing.xs),
            Text(
              entry.translatedText,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: NexorSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${entry.promptLabel} · ${entry.engineLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                IconButton(
                  key: TranslatorPage.historyCopyKey(entry.id),
                  tooltip: 'Copy translation',
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined, size: 20),
                ),
                IconButton(
                  key: TranslatorPage.historyRetryKey(entry.id),
                  tooltip: 'Retry translation',
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TranslatorLoadingView extends StatelessWidget {
  const _TranslatorLoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: NexorSpacing.md),
          Text('Loading translator…', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _TranslatorLoadErrorView extends StatelessWidget {
  const _TranslatorLoadErrorView({
    required this.error,
    required this.onRetry,
  });

  final TranslatorException? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(NexorSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(NexorSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 40,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: NexorSpacing.md),
                  Text(
                    "Couldn't load translator",
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: NexorSpacing.sm),
                  Text(
                    _describeTranslatorLoadError(error),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: NexorSpacing.xl),
                  FilledButton.icon(
                    key: TranslatorPage.loadRetryButtonKey,
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _describeTranslatorLoadError(TranslatorException? error) {
  return switch (error) {
    InvalidTranslationDataException() =>
      'The saved translation history or custom prompts appear to be damaged. '
          'Retry to load them again.',
    UnsupportedTranslationSchemaException() =>
      'The saved translator data was created by a newer version of NEXOR. '
          'Update the app and retry.',
    TranslatorOperationException() =>
      'Translation history could not be loaded from local storage. Please '
          'try again.',
    null => 'Translator data could not be loaded.',
  };
}

String _formatNumber(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
