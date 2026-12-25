import 'package:flutter/material.dart';

Future<String?> showRenameDocumentDialog(
  BuildContext context, {
  required String initialTitle,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => RenameDocumentDialog(initialTitle: initialTitle),
  );
}

class RenameDocumentDialog extends StatefulWidget {
  const RenameDocumentDialog({super.key, required this.initialTitle});

  final String initialTitle;

  static const Key titleFieldKey = Key('rename-document-title-field');
  static const Key cancelButtonKey = Key('rename-document-cancel-button');
  static const Key renameButtonKey = Key('rename-document-rename-button');

  @override
  State<RenameDocumentDialog> createState() => _RenameDocumentDialogState();
}

class _RenameDocumentDialogState extends State<RenameDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
  }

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
      title: const Text('Rename document'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: TextFormField(
            key: RenameDocumentDialog.titleFieldKey,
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
          key: RenameDocumentDialog.cancelButtonKey,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: RenameDocumentDialog.renameButtonKey,
          onPressed: _submit,
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
