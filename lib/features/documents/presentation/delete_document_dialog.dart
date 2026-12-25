import 'package:flutter/material.dart';

/// Modal Material 3 confirmation dialog for deleting a local document.
///
/// Returns `true` only when the user confirms deletion.
Future<bool> showDeleteDocumentDialog(
  BuildContext context, {
  required String documentTitle,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => DeleteDocumentDialog(documentTitle: documentTitle),
  );
  return confirmed ?? false;
}

class DeleteDocumentDialog extends StatelessWidget {
  const DeleteDocumentDialog({super.key, required this.documentTitle});

  final String documentTitle;

  static const Key cancelButtonKey = Key('delete-document-cancel-button');
  static const Key deleteButtonKey = Key('delete-document-delete-button');

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.delete_outline, color: colorScheme.error),
      title: const Text('Delete document?'),
      content: Text(
        'Delete "$documentTitle" from this device? This can\'t be undone.',
      ),
      actions: [
        TextButton(
          key: cancelButtonKey,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: deleteButtonKey,
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
