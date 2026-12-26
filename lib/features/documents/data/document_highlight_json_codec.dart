import 'dart:convert';

import '../domain/document_exceptions.dart';
import '../domain/document_highlight.dart';

/// Strict JSON codec for one document's saved highlights.
///
/// The payload is versioned independently from the canonical document schema:
/// `{"schemaVersion":2,"documentId":"...","highlights":[{"paragraphId":"..."},
/// {"paragraphId":"...","start":0,"end":4}]}`.
/// Version 2 allows text-range highlights (`start`/`end` in UTF-16 code units)
/// next to whole-paragraph highlights. Decoding also accepts version 1 payloads
/// (whole-paragraph highlights with `paragraphId` only). Decoding rejects
/// unknown fields, wrong types, highlights for a different document, duplicate
/// highlights (same paragraph and range), and invalid ranges.
final class DocumentHighlightJsonCodec {
  const DocumentHighlightJsonCodec();

  static const int currentSchemaVersion = 2;

  static const Set<String> _collectionKeys = <String>{
    'schemaVersion',
    'documentId',
    'highlights',
  };
  static const Set<String> _highlightV1Keys = <String>{'paragraphId'};
  static const Set<String> _highlightV2Keys = <String>{
    'paragraphId',
    'start',
    'end',
  };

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
          <String, Object?>{
            'paragraphId': highlight.paragraphId,
            if (highlight.isRange) 'start': highlight.start,
            if (highlight.isRange) 'end': highlight.end,
          },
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
    if (schemaVersion != 1 && schemaVersion != currentSchemaVersion) {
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
    return schemaVersion == 1
        ? _decodeV1Highlights(rawHighlights)
        : _decodeV2Highlights(rawHighlights);
  }

  List<DocumentHighlight> _decodeV1Highlights(List<Object?> rawHighlights) {
    final highlights = <DocumentHighlight>[];
    final seenParagraphIds = <String>{};
    for (var i = 0; i < rawHighlights.length; i++) {
      final context = 'highlights.highlights[$i]';
      final object = _object(rawHighlights[i], context);
      _requireOnlyKeys(object, _highlightV1Keys, context);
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

  List<DocumentHighlight> _decodeV2Highlights(List<Object?> rawHighlights) {
    final highlights = <DocumentHighlight>[];
    final seen = <DocumentHighlight>{};
    for (var i = 0; i < rawHighlights.length; i++) {
      final context = 'highlights.highlights[$i]';
      final object = _object(rawHighlights[i], context);
      _requireOnlyKeys(object, _highlightV2Keys, context);
      final paragraphId = _string(object, 'paragraphId', context);
      final hasStart = object.containsKey('start');
      final hasEnd = object.containsKey('end');
      if (hasStart != hasEnd) {
        throw InvalidDocumentException(
          '$context must have both "start" and "end" or neither',
        );
      }
      final DocumentHighlight highlight;
      if (hasStart) {
        highlight = DocumentHighlight(
          paragraphId: paragraphId,
          start: _int(object, 'start', context),
          end: _int(object, 'end', context),
        );
      } else {
        highlight = DocumentHighlight(paragraphId: paragraphId);
      }
      if (!seen.add(highlight)) {
        throw InvalidDocumentException(
          'duplicate highlight for paragraph ${highlight.paragraphId}',
        );
      }
      highlights.add(highlight);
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

  static int _int(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final value = _required(object, key, context);
    if (value is int) {
      return value;
    }
    throw InvalidDocumentException('$context.$key must be an integer');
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
