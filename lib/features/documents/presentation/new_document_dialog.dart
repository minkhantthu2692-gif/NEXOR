import 'package:flutter/material.dart';

/// Modal Material 3 prompt that collects a title for a new document.
///
/// Returns the trimmed title when confirmed, or `null` when cancelled.
Future<String?> showNewDocumentDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const NewDocumentDialog(),
  );
}

class NewDocumentDialog extends StatefulWidget {
  const NewDocumentDialog({super.key});

  static const Key titleFieldKey = Key('new-document-title-field');
  static const Key cancelButtonKey = Key('new-document-cancel-button');
  static const Key createButtonKey = Key('new-document-create-button');

  @override
  State<NewDocumentDialog> createState() => _NewDocumentDialogState();
}

class _NewDocumentDialogState extends State<NewDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      return;
    }
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New document'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: TextFormField(
            key: NewDocumentDialog.titleFieldKey,
            controller: _titleController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'e.g., Meeting notes',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a title';
              }
              return null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        TextButton(
          key: NewDocumentDialog.cancelButtonKey,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: NewDocumentDialog.createButtonKey,
          onPressed: _submit,
          child: const Text('Create'),
        ),
      ],
    );
  }
}
