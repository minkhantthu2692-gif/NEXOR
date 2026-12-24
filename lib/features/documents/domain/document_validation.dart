import 'document_exceptions.dart';

String validateNonBlankDocumentValue(String value, String field) {
  if (value.trim().isEmpty) {
    throw InvalidDocumentException('$field must not be empty');
  }
  return value;
}

DateTime validateUtcDocumentDateTime(DateTime value, String field) {
  if (!value.isUtc) {
    throw InvalidDocumentException('$field must be UTC');
  }
  return value;
}
