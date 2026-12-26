import 'document_exceptions.dart';
import 'document_validation.dart';

/// A reader's note attached to one paragraph of a document.
///
/// Notes are stored apart from the canonical document JSON. Each note has its
/// own non-blank [id] and names its paragraph with [paragraphId], so a
/// paragraph can hold more than one note. [text] is trimmed, non-blank, and
/// bounded to [maxTextLength] characters.
final class DocumentNote {
  DocumentNote({
    required String id,
    required String paragraphId,
    required String text,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : this._(
          id: validateNonBlankDocumentValue(id, 'id'),
          paragraphId:
              validateNonBlankDocumentValue(paragraphId, 'paragraphId'),
          text: _validateText(text),
          createdAt: validateUtcDocumentDateTime(createdAt, 'createdAt'),
          updatedAt: validateUtcDocumentDateTime(updatedAt, 'updatedAt'),
        );

  DocumentNote._({
    required this.id,
    required this.paragraphId,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
  }) {
    if (updatedAt.isBefore(createdAt)) {
      throw const InvalidDocumentException(
        'updatedAt must not be before createdAt',
      );
    }
  }

  static const int maxTextLength = 2000;

  final String id;
  final String paragraphId;
  final String text;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String _validateText(String text) {
    final value = text.trim();
    if (value.isEmpty) {
      throw const InvalidDocumentException('note text must not be empty');
    }
    if (value.length > maxTextLength) {
      throw const InvalidDocumentException(
        'note text must not exceed $maxTextLength characters',
      );
    }
    return value;
  }

  DocumentNote copyWith({
    String? text,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DocumentNote(
      id: id,
      paragraphId: paragraphId,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentNote &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            paragraphId == other.paragraphId &&
            text == other.text &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(id, paragraphId, text, createdAt, updatedAt);

  @override
  String toString() {
    return 'DocumentNote(id: $id, paragraphId: $paragraphId, text: $text, '
        'createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}
