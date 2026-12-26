import 'document_exceptions.dart';
import 'document_validation.dart';

/// A reader's highlight on one paragraph of a document.
///
/// A highlight without [start]/[end] marks the whole paragraph. A highlight
/// with [start] and [end] marks the text range from [start] (inclusive) to
/// [end] (exclusive) in the paragraph's visible text, using UTF-16 code unit
/// offsets. Highlights are stored apart from the canonical document JSON and
/// do not change the paragraph text or the document model.
final class DocumentHighlight {
  DocumentHighlight({
    required String paragraphId,
    int? start,
    int? end,
  }) : this._(
          paragraphId:
              validateNonBlankDocumentValue(paragraphId, 'paragraphId'),
          start: start,
          end: end,
        );

  DocumentHighlight._({
    required this.paragraphId,
    required this.start,
    required this.end,
  }) {
    final start = this.start;
    final end = this.end;
    if ((start == null) != (end == null)) {
      throw const InvalidDocumentException(
        'highlight start and end must both be set or both be null',
      );
    }
    if (start != null && end != null) {
      if (start < 0) {
        throw const InvalidDocumentException('highlight start must be >= 0');
      }
      if (end <= start) {
        throw const InvalidDocumentException(
          'highlight end must be greater than start',
        );
      }
    }
  }

  final String paragraphId;

  /// First UTF-16 code unit offset of a text-range highlight, or null for a
  /// whole-paragraph highlight.
  final int? start;

  /// Exclusive end UTF-16 code unit offset of a text-range highlight, or null
  /// for a whole-paragraph highlight.
  final int? end;

  /// True when this highlight marks a text range instead of the whole
  /// paragraph.
  bool get isRange => start != null && end != null;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentHighlight &&
            runtimeType == other.runtimeType &&
            paragraphId == other.paragraphId &&
            start == other.start &&
            end == other.end;
  }

  @override
  int get hashCode => Object.hash(paragraphId, start, end);

  @override
  String toString() {
    return isRange
        ? 'DocumentHighlight(paragraphId: $paragraphId, start: $start, end: $end)'
        : 'DocumentHighlight(paragraphId: $paragraphId)';
  }
}
