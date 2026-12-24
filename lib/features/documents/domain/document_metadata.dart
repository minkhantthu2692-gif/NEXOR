import 'document_equality.dart';
import 'document_exceptions.dart';
import 'document_validation.dart';

final class DocumentMetadata {
  DocumentMetadata({
    required String title,
    List<String> authors = const <String>[],
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : this._(
          title: validateNonBlankDocumentValue(title, 'title'),
          authors: List<String>.unmodifiable(
            authors.map(
              (author) => validateNonBlankDocumentValue(author, 'author'),
            ),
          ),
          createdAt: validateUtcDocumentDateTime(createdAt, 'createdAt'),
          updatedAt: validateUtcDocumentDateTime(updatedAt, 'updatedAt'),
        );

  DocumentMetadata._({
    required this.title,
    required this.authors,
    required this.createdAt,
    required this.updatedAt,
  }) {
    if (updatedAt.isBefore(createdAt)) {
      throw const InvalidDocumentException(
        'updatedAt must not be before createdAt',
      );
    }
  }

  final String title;
  final List<String> authors;
  final DateTime createdAt;
  final DateTime updatedAt;

  DocumentMetadata copyWith({
    String? title,
    List<String>? authors,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DocumentMetadata(
      title: title ?? this.title,
      authors: authors ?? this.authors,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentMetadata &&
            runtimeType == other.runtimeType &&
            title == other.title &&
            documentListEquals(authors, other.authors) &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        title,
        documentListHash(authors),
        createdAt,
        updatedAt,
      );

  @override
  String toString() {
    return 'DocumentMetadata(title: $title, authors: $authors, '
        'createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}
