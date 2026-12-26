import '../domain/document_highlight.dart';

/// Applies paragraph highlight edits in memory before they are saved.
///
/// This is pure Dart so highlight toggling and validation rules can be unit
/// tested without widgets. A paragraph can hold one whole-paragraph highlight
/// and any number of text-range highlights; the returned lists are
/// unmodifiable and keep their order.
final class DocumentHighlightEditor {
  const DocumentHighlightEditor();

  /// Returns [highlights] with the whole-paragraph highlight for [paragraphId]
  /// added when absent, or removed when present. Range highlights are kept.
  ///
  /// Throws [InvalidDocumentException] when [paragraphId] is blank.
  List<DocumentHighlight> toggle(
    List<DocumentHighlight> highlights, {
    required String paragraphId,
  }) {
    return _toggle(highlights, DocumentHighlight(paragraphId: paragraphId));
  }

  /// Returns [highlights] with the text-range highlight for [paragraphId]
  /// from [start] (inclusive) to [end] (exclusive) added when absent, or
  /// removed when present. Whole-paragraph and other range highlights are
  /// kept.
  ///
  /// Throws [InvalidDocumentException] when [paragraphId] is blank or the
  /// range is invalid.
  List<DocumentHighlight> toggleRange(
    List<DocumentHighlight> highlights, {
    required String paragraphId,
    required int start,
    required int end,
  }) {
    return _toggle(
      highlights,
      DocumentHighlight(paragraphId: paragraphId, start: start, end: end),
    );
  }

  /// Returns true when [highlights] contains a whole-paragraph highlight for
  /// [paragraphId].
  bool contains(List<DocumentHighlight> highlights, String paragraphId) {
    return highlights.contains(DocumentHighlight(paragraphId: paragraphId));
  }

  /// Returns true when [highlights] contains a text-range highlight for
  /// [paragraphId] with exactly [start] and [end].
  bool containsRange(
    List<DocumentHighlight> highlights, {
    required String paragraphId,
    required int start,
    required int end,
  }) {
    return highlights.contains(
      DocumentHighlight(paragraphId: paragraphId, start: start, end: end),
    );
  }

  List<DocumentHighlight> _toggle(
    List<DocumentHighlight> highlights,
    DocumentHighlight highlight,
  ) {
    final index = highlights.indexOf(highlight);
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
}
