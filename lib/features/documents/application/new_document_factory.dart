import 'dart:math';

import '../domain/document.dart';
import '../domain/document_block.dart';
import '../domain/document_exceptions.dart';
import '../domain/document_metadata.dart';
import '../domain/document_provenance.dart';
import '../domain/document_section.dart';

typedef NewDocumentIdGenerator = String Function(DateTime timestamp);

/// Builds a new locally created document with a generated ID and empty section.
///
/// This is pure Dart so new-document defaults and identity generation can be
/// tested without widgets. Callers collect and validate the user-facing title
/// before invoking [create].
final class NewDocumentFactory {
  NewDocumentFactory({
    DateTime Function()? clock,
    NewDocumentIdGenerator? idGenerator,
  })  : _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator ?? _generateId;

  final DateTime Function() _clock;
  final NewDocumentIdGenerator _idGenerator;

  Document create({required String title}) {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw const InvalidDocumentException('title must not be empty');
    }

    final timestamp = _clock().toUtc();
    return Document(
      id: _idGenerator(timestamp),
      metadata: DocumentMetadata(
        title: normalizedTitle,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
      provenance: DocumentProvenance(source: DocumentSourceType.created),
      sections: <DocumentSection>[
        DocumentSection(id: 'section-1', blocks: const <DocumentBlock>[]),
      ],
    );
  }

  static String _generateId(DateTime timestamp) {
    final random = Random.secure();
    final randomHex = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final timePart = timestamp.microsecondsSinceEpoch.toRadixString(36);
    return 'doc-$timePart-$randomHex';
  }
}
