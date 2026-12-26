import 'package:flutter/material.dart';

import '../domain/document_note.dart';

/// Outcome of [showDocumentNoteDialog]: either save trimmed text or delete the
/// paragraph's note.
sealed class DocumentNoteDialogResult {
  const DocumentNoteDialogResult();
}

final class SaveDocumentNoteResult extends DocumentNoteDialogResult {
  const SaveDocumentNoteResult(this.text);

  final String text;
}

final class DeleteDocumentNoteResult extends DocumentNoteDialogResult {
  const DeleteDocumentNoteResult();
}

Future<DocumentNoteDialogResult?> showDocumentNoteDialog(
  BuildContext context, {
  required String initialText,
  required bool hasNote,
}) {
  return showDialog<DocumentNoteDialogResult>(
    context: context,
    builder: (_) => DocumentNoteDialog(
      initialText: initialText,
      hasNote: hasNote,
    ),
  );
}

class DocumentNoteDialog extends StatefulWidget {
  const DocumentNoteDialog({
    super.key,
    required this.initialText,
    required this.hasNote,
  });

  final String initialText;
  final bool hasNote;

  static const Key textFieldKey = Key('document-note-text-field');
  static const Key cancelButtonKey = Key('document-note-cancel-button');
  static const Key saveButtonKey = Key('document-note-save-button');
  static const Key deleteButtonKey = Key('document-note-delete-button');

  @override
  State<DocumentNoteDialog> createState() => _DocumentNoteDialogState();
}

class _DocumentNoteDialogState extends State<DocumentNoteDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final text = _noteController.text.trim();
    if (text.isEmpty) {
      return;
    }
    Navigator.of(context).pop(SaveDocumentNoteResult(text));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.hasNote ? 'Edit note' : 'Add note'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: TextFormField(
            key: DocumentNoteDialog.textFieldKey,
            controller: _noteController,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: DocumentNote.maxTextLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note',
              hintText: 'Write a note about this paragraph',
              alignLabelWithHint: true,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a note';
              }
              return null;
            },
          ),
        ),
      ),
      actions: [
        if (widget.hasNote)
          TextButton(
            key: DocumentNoteDialog.deleteButtonKey,
            onPressed: () =>
                Navigator.of(context).pop(const DeleteDocumentNoteResult()),
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: const Text('Delete'),
          ),
        TextButton(
          key: DocumentNoteDialog.cancelButtonKey,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: DocumentNoteDialog.saveButtonKey,
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
