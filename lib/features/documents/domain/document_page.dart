import 'document_validation.dart';

final class DocumentPage {
  DocumentPage({required String id, String? label})
      : id = validateNonBlankDocumentValue(id, 'id'),
        label = label == null
            ? null
            : validateNonBlankDocumentValue(label, 'label');

  final String id;
  final String? label;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DocumentPage &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            label == other.label;
  }

  @override
  int get hashCode => Object.hash(id, label);

  @override
  String toString() => 'DocumentPage(id: $id, label: $label)';
}
