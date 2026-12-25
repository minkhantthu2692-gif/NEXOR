import '../domain/document.dart';
import '../domain/document_exceptions.dart';

final class DocumentRenamer {
  DocumentRenamer({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Document rename(Document document, {required String title}) {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw const InvalidDocumentException('title must not be empty');
    }
    return document.copyWith(
      metadata: document.metadata.copyWith(
        title: normalizedTitle,
        updatedAt: _clock().toUtc(),
      ),
    );
  }
}
