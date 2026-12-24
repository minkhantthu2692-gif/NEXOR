import 'document_exceptions.dart';

final class TextRun {
  TextRun({required String text}) : text = _validateText(text);

  final String text;

  static String _validateText(String text) {
    if (text.isEmpty) {
      throw const InvalidDocumentException('text must not be empty');
    }
    return text;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TextRun &&
            runtimeType == other.runtimeType &&
            text == other.text;
  }

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'TextRun(text: $text)';
}
