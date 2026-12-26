import '../domain/document_exceptions.dart';
import '../domain/document_note.dart';

/// Applies note edits in memory before they are saved.
///
/// This is pure Dart so the timestamp and validation rules can be unit tested
/// without widgets. The resulting lists are unmodifiable and keep their order;
/// a new note is appended.
final class DocumentNoteEditor {
  DocumentNoteEditor({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Returns [notes] with the note for [paragraphId] created or updated from
  /// [text].
  ///
  /// Throws [InvalidDocumentException] when [text] is blank or too long.
  List<DocumentNote> save(
    List<DocumentNote> notes, {
    required String paragraphId,
    required String text,
  }) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      throw const InvalidDocumentException('note text must not be empty');
    }
    if (normalized.length > DocumentNote.maxTextLength) {
      throw const InvalidDocumentException(
        'note text must not exceed ${DocumentNote.maxTextLength} characters',
      );
    }

    final now = _clock().toUtc();
    final index = notes.indexWhere((note) => note.paragraphId == paragraphId);
    if (index < 0) {
      final created = DocumentNote(
        paragraphId: paragraphId,
        text: normalized,
        createdAt: now,
        updatedAt: now,
      );
      return List<DocumentNote>.unmodifiable(
        <DocumentNote>[...notes, created],
      );
    }

    final existing = notes[index];
    final updatedAt =
        now.isBefore(existing.createdAt) ? existing.createdAt : now;
    final updated = existing.copyWith(text: normalized, updatedAt: updatedAt);
    return List<DocumentNote>.unmodifiable(<DocumentNote>[
      for (var i = 0; i < notes.length; i++) i == index ? updated : notes[i],
    ]);
  }

  /// Returns [notes] without the note for [paragraphId].
  List<DocumentNote> remove(
    List<DocumentNote> notes, {
    required String paragraphId,
  }) {
    final remaining = <DocumentNote>[
      for (final note in notes)
        if (note.paragraphId != paragraphId) note,
    ];
    if (remaining.length == notes.length) {
      return notes;
    }
    return List<DocumentNote>.unmodifiable(remaining);
  }
}
