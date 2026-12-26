import 'document_note.dart';

/// Local, per-document storage for reader notes.
///
/// Notes are kept apart from the canonical document JSON so reading and
/// annotating a document never changes the document content. Implementations
/// throw typed document exceptions on failure.
abstract interface class DocumentNoteRepository {
  /// Returns the notes saved for [documentId].
  ///
  /// Returns an empty list when no notes were saved for the document.
  Future<List<DocumentNote>> read(String documentId);

  /// Replaces the notes saved for [documentId] with [notes].
  Future<void> write(String documentId, List<DocumentNote> notes);

  /// Removes all notes saved for [documentId].
  ///
  /// Does nothing when the document has no saved notes.
  Future<void> delete(String documentId);
}
