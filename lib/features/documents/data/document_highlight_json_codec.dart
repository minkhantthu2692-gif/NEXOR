import 'dart:convert';

import '../domain/document_exceptions.dart';
import '../domain/document_highlight.dart';

/// Strict JSON codec for one document's saved highlights.
///
/// The payload is versioned independently from the canonical document schema:
/// `{"schemaVersion":1,"documentId":"...","highlights":[{"paragraphId":"..."}]}`.
/// Decoding rejects unknown fields, wrong types, highlights for a different
/// document, duplicate highlights, and blank paragraph IDs.
final class DocumentHighlightJsonCodec {
  const DocumentHighlightJsonCodec();

  static const int currentSchemaVersion = 1;

  static const Set<String> _collectionKeys = <String>{
    'schemaVersion',
    'documentId',
    'highlights',
  };
  static const Set<String> _highlightKeys = <String>{'paragraphId'};

  String encode({
    required String documentId,
    required List<DocumentHighlight> highlights,
  }) {
    return jsonEncode(
      toJson(documentId: documentId, highlights: highlights),
    );
  }

  Map<String, Object?> toJson({
    required String documentId,
    required List<DocumentHighlight> highlights,
  }) {
    if (documentId.trim().isEmpty) {
      throw const InvalidDocumentException('documentId must not be empty');
    }
    return <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'documentId': documentId,
      'highlights': <Object?>[
        for (final highlight in highlights)
          <String, Object?>{'paragraphId': highlight.paragraphId},
      ],
    };
  }

  List<DocumentHighlight> decode(String raw, {required String documentId}) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (error) {
      throw InvalidDocumentException('malformed JSON: ${error.message}');
    }

    final root = _object(parsed, 'highlights');
    final schemaVersion = root['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidDocumentException('schemaVersion must be an integer');
    }
    if (schemaVersion != currentSchemaVersion) {
      throw UnsupportedDocumentSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }
    _requireOnlyKeys(root, _collectionKeys, 'highlights');
    final storedDocumentId = _string(root, 'documentId', 'highlights');
    if (storedDocumentId != documentId) {
      throw const InvalidDocumentException(
        'stored highlights belong to a different document',
      );
    }

    final rawHighlights = _array(
      _required(root, 'highlights', 'highlights'),
      'highlights.highlights',
    );
    final highlights = <DocumentHighlight>[];
    final seenParagraphIds = <String>{};
    for (var i = 0; i < rawHighlights.length; i++) {
      final context = 'highlights.highlights[$i]';
      final object = _object(rawHighlights[i], context);
      _requireOnlyKeys(object, _highlightKeys, context);
      final paragraphId = _string(object, 'paragraphId', context);
      if (!seenParagraphIds.add(paragraphId)) {
        throw InvalidDocumentException(
          'duplicate highlight for paragraph $paragraphId',
        );
      }
      highlights.add(DocumentHighlight(paragraphId: paragraphId));
    }
    return List<DocumentHighlight>.unmodifiable(highlights);
  }

  static Map<String, Object?> _object(Object? value, String context) {
    if (value is Map<String, Object?>) {
      return value;
    }
    throw InvalidDocumentException('$context must be a JSON object');
  }

  static List<Object?> _array(Object? value, String context) {
    if (value is List<Object?>) {
      return value;
    }
    throw InvalidDocumentException('$context must be a JSON array');
  }

  static Object? _required(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    if (!object.containsKey(key)) {
      throw InvalidDocumentException(
        '$context is missing required field "$key"',
      );
    }
    return object[key];
  }

  static String _string(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final value = _required(object, key, context);
    if (value is String) {
      return value;
    }
    throw InvalidDocumentException('$context.$key must be a string');
  }

  static void _requireOnlyKeys(
    Map<String, Object?> object,
    Set<String> allowed,
    String context,
  ) {
    for (final key in object.keys) {
      if (!allowed.contains(key)) {
        throw InvalidDocumentException('$context has unknown field "$key"');
      }
    }
  }
}
