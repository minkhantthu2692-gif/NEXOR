import '../domain/document_highlight.dart';

/// Applies whole-paragraph highlight edits in memory before they are saved.
///
/// This is pure Dart so highlight toggling and validation rules can be unit
/// tested without widgets. Each paragraph can be highlighted at most once; the
/// returned lists are unmodifiable and keep their order.
final class DocumentHighlightEditor {
  const DocumentHighlightEditor();

  /// Returns [highlights] with [paragraphId] added when it is absent, or with
  /// its highlight removed when it is present.
  ///
  /// Throws [InvalidDocumentException] when [paragraphId] is blank.
  List<DocumentHighlight> toggle(
    List<DocumentHighlight> highlights, {
    required String paragraphId,
  }) {
    final highlight = DocumentHighlight(paragraphId: paragraphId);
    final index = highlights.indexWhere(
      (existing) => existing.paragraphId == highlight.paragraphId,
    );
    if (index < 0) {
      return List<DocumentHighlight>.unmodifiable(
        <DocumentHighlight>[...highlights, highlight],
      );
    }
    return List<DocumentHighlight>.unmodifiable(<DocumentHighlight>[
      for (var i = 0; i < highlights.length; i++)
        if (i != index) highlights[i],
    ]);
  }

  /// Returns true when [highlights] contains a highlight for [paragraphId].
  bool contains(List<DocumentHighlight> highlights, String paragraphId) {
    return highlights.any((highlight) => highlight.paragraphId == paragraphId);
  }
}
