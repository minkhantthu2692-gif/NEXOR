import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../application/translator_controller.dart';
import '../domain/custom_translation_prompt.dart';
import '../domain/translation_prompt_style.dart';

/// Keys exposed for prompt picker widget tests.
abstract final class TranslatorPromptPickerKeys {
  static const Key listKey = Key('translator-prompt-list');
  static const Key addCustomPromptKey = Key('translator-add-custom-prompt');

  static Key builtInStyleKey(String id) => Key('translator-prompt-style-$id');

  static Key customPromptKey(String id) => Key('translator-prompt-custom-$id');

  static Key deleteCustomPromptKey(String id) =>
      Key('translator-prompt-delete-$id');

  static const Key customLabelFieldKey = Key('translator-prompt-label-field');
  static const Key customInstructionFieldKey =
      Key('translator-prompt-instruction-field');
  static const Key customSaveKey = Key('translator-prompt-save');
  static const Key customCancelKey = Key('translator-prompt-cancel');
}

Future<void> showTranslatorPromptPicker(
  BuildContext context, {
  required TranslatorController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: 0.88,
        child: _TranslatorPromptPickerSheet(controller: controller),
      );
    },
  );
}

class _TranslatorPromptPickerSheet extends StatefulWidget {
  const _TranslatorPromptPickerSheet({required this.controller});

  final TranslatorController controller;

  @override
  State<_TranslatorPromptPickerSheet> createState() =>
      _TranslatorPromptPickerSheetState();
}

class _TranslatorPromptPickerSheetState
    extends State<_TranslatorPromptPickerSheet> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant _TranslatorPromptPickerSheet oldWidget) {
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

  void _selectBuiltIn(TranslationPromptStyle style) {
    widget.controller.selectBuiltInPromptStyle(style.id);
    Navigator.of(context).pop();
  }

  void _selectCustom(CustomTranslationPrompt prompt) {
    widget.controller.selectCustomPrompt(prompt.id);
    Navigator.of(context).pop();
  }

  Future<void> _deleteCustom(CustomTranslationPrompt prompt) async {
    final removed = await widget.controller.removeCustomPrompt(prompt.id);
    if (!mounted) {
      return;
    }
    if (!removed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The prompt could not be removed.')),
      );
    }
  }

  Future<void> _addCustom() async {
    await showDialog<bool>(
      context: context,
      builder: (context) => _CustomPromptDialog(controller: widget.controller),
    );
  }

  Widget _sectionHeader(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.lg,
        NexorSpacing.xs,
      ),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final customPrompts = controller.customPrompts;
    final items = <Widget>[
      for (final category in TranslationPromptCategory.values) ...[
        _sectionHeader(context, category.label),
        for (final style in TranslationPromptStyle.builtIn
            .where((style) => style.category == category))
          ListTile(
            key: TranslatorPromptPickerKeys.builtInStyleKey(style.id),
            selected: !controller.isUsingCustomPrompt &&
                controller.selectedPromptStyleId == style.id,
            selectedTileColor: theme.colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NexorRadii.medium),
            ),
            title: Text(
              style.label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Text(
              style.instruction,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: !controller.isUsingCustomPrompt &&
                    controller.selectedPromptStyleId == style.id
                ? Icon(Icons.check, color: theme.colorScheme.primary)
                : null,
            onTap: () => _selectBuiltIn(style),
          ),
      ],
      _sectionHeader(context, 'Custom prompts'),
      if (customPrompts.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: NexorSpacing.lg,
            vertical: NexorSpacing.sm,
          ),
          child: Text(
            'No custom prompts yet. Add one to use your own style '
            'instruction.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        )
      else
        for (final prompt in customPrompts)
          ListTile(
            key: TranslatorPromptPickerKeys.customPromptKey(prompt.id),
            selected: controller.selectedCustomPromptId == prompt.id,
            selectedTileColor: theme.colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NexorRadii.medium),
            ),
            title: Text(
              prompt.label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Text(
              prompt.instruction,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.selectedCustomPromptId == prompt.id)
                  Icon(
                    Icons.check,
                    color: theme.colorScheme.primary,
                  ),
                IconButton(
                  key: TranslatorPromptPickerKeys.deleteCustomPromptKey(
                    prompt.id,
                  ),
                  tooltip: 'Delete prompt',
                  onPressed: () => unawaited(_deleteCustom(prompt)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            onTap: () => _selectCustom(prompt),
          ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          NexorSpacing.lg,
          NexorSpacing.md,
          NexorSpacing.lg,
          NexorSpacing.lg,
        ),
        child: OutlinedButton.icon(
          key: TranslatorPromptPickerKeys.addCustomPromptKey,
          onPressed: () => unawaited(_addCustom()),
          icon: const Icon(Icons.add),
          label: const Text('Add custom prompt'),
        ),
      ),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            NexorSpacing.lg,
            NexorSpacing.md,
            NexorSpacing.sm,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Translation style',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: TranslatorPromptPickerKeys.listKey,
            padding: const EdgeInsets.only(bottom: NexorSpacing.xxxl),
            itemCount: items.length,
            itemBuilder: (context, index) => items[index],
          ),
        ),
      ],
    );
  }
}

class _CustomPromptDialog extends StatefulWidget {
  const _CustomPromptDialog({required this.controller});

  final TranslatorController controller;

  @override
  State<_CustomPromptDialog> createState() => _CustomPromptDialogState();
}

class _CustomPromptDialogState extends State<_CustomPromptDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _instructionController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _labelController.dispose();
    _instructionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final saved = await widget.controller.addCustomPrompt(
      label: _labelController.text,
      instruction: _instructionController.text,
    );
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _isSaving = false;
      _error = 'The custom prompt could not be saved. Check the text and '
          'try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('New custom prompt'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                key: TranslatorPromptPickerKeys.customLabelFieldKey,
                controller: _labelController,
                autofocus: true,
                maxLength: CustomTranslationPrompt.maxLabelLength,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter a name for the prompt.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: NexorSpacing.sm),
              TextFormField(
                key: TranslatorPromptPickerKeys.customInstructionFieldKey,
                controller: _instructionController,
                minLines: 3,
                maxLines: 5,
                maxLength: CustomTranslationPrompt.maxInstructionLength,
                decoration: const InputDecoration(
                  labelText: 'Style instruction',
                  hintText: 'Example: Use a warm, formal tone.',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter a style instruction.';
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: NexorSpacing.sm),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: TranslatorPromptPickerKeys.customCancelKey,
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: TranslatorPromptPickerKeys.customSaveKey,
          onPressed: _isSaving ? null : () => unawaited(_save()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
