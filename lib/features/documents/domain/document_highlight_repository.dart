import 'document_highlight.dart';

/// Local, per-document storage for reader highlights.
///
/// Highlights are kept apart from the canonical document JSON so highlighting
/// a paragraph never changes the document content. Implementations throw
/// typed document exceptions on failure.
abstract interface class DocumentHighlightRepository {
  /// Returns the highlights saved for [documentId].
  ///
  /// Returns an empty list when no highlights were saved for the document.
  Future<List<DocumentHighlight>> read(String documentId);

  /// Replaces the highlights saved for [documentId] with [highlights].
  Future<void> write(
    String documentId,
    List<DocumentHighlight> highlights,
  );

  /// Removes all highlights saved for [documentId].
  ///
  /// Does nothing when the document has no saved highlights.
  Future<void> delete(String documentId);
}
