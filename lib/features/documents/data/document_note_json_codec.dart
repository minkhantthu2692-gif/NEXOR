import 'dart:convert';

import '../domain/document_exceptions.dart';
import '../domain/document_note.dart';

/// Strict JSON codec for one document's saved notes.
///
/// The payload is versioned independently from the canonical document schema:
/// `{"schemaVersion":2,"documentId":"...","notes":[{"id":"...",
/// "paragraphId":"...","text":"...","createdAt":"...","updatedAt":"..."}]}`.
/// Version 2 allows several notes per paragraph and identifies each note by
/// its own `id`. Decoding also accepts version 1 payloads (one note per
/// paragraph, no note `id`); each version 1 note is read with its paragraph ID
/// as its note ID. Decoding rejects unknown fields, wrong types, non-UTC
/// timestamps, notes for a different document, duplicate note IDs, and
/// duplicate version 1 paragraph notes.
final class DocumentNoteJsonCodec {
  const DocumentNoteJsonCodec();

  static const int currentSchemaVersion = 2;

  static const Set<String> _collectionKeys = <String>{
    'schemaVersion',
    'documentId',
    'notes',
  };
  static const Set<String> _noteV2Keys = <String>{
    'id',
    'paragraphId',
    'text',
    'createdAt',
    'updatedAt',
  };
  static const Set<String> _noteV1Keys = <String>{
    'paragraphId',
    'text',
    'createdAt',
    'updatedAt',
  };

  String encode({
    required String documentId,
    required List<DocumentNote> notes,
  }) {
    return jsonEncode(toJson(documentId: documentId, notes: notes));
  }

  Map<String, Object?> toJson({
    required String documentId,
    required List<DocumentNote> notes,
  }) {
    if (documentId.trim().isEmpty) {
      throw const InvalidDocumentException('documentId must not be empty');
    }
    return <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'documentId': documentId,
      'notes': <Object?>[
        for (final note in notes)
          <String, Object?>{
            'id': note.id,
            'paragraphId': note.paragraphId,
            'text': note.text,
            'createdAt': note.createdAt.toUtc().toIso8601String(),
            'updatedAt': note.updatedAt.toUtc().toIso8601String(),
          },
      ],
    };
  }

  List<DocumentNote> decode(String raw, {required String documentId}) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (error) {
      throw InvalidDocumentException('malformed JSON: ${error.message}');
    }

    final root = _object(parsed, 'notes');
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
    _requireOnlyKeys(root, _collectionKeys, 'notes');
    final storedDocumentId = _string(root, 'documentId', 'notes');
    if (storedDocumentId != documentId) {
      throw const InvalidDocumentException(
        'stored notes belong to a different document',
      );
    }

    final rawNotes = _array(
      _required(root, 'notes', 'notes'),
      'notes.notes',
    );
    return schemaVersion == 1
        ? _decodeV1Notes(rawNotes)
        : _decodeV2Notes(rawNotes);
  }

  List<DocumentNote> _decodeV1Notes(List<Object?> rawNotes) {
    final notes = <DocumentNote>[];
    final seenParagraphIds = <String>{};
    for (var i = 0; i < rawNotes.length; i++) {
      final context = 'notes.notes[$i]';
      final object = _object(rawNotes[i], context);
      _requireOnlyKeys(object, _noteV1Keys, context);
      final paragraphId = _string(object, 'paragraphId', context);
      if (!seenParagraphIds.add(paragraphId)) {
        throw InvalidDocumentException(
          'duplicate note for paragraph $paragraphId',
        );
      }
      notes.add(
        DocumentNote(
          id: paragraphId,
          paragraphId: paragraphId,
          text: _string(object, 'text', context),
          createdAt: _dateTime(object, 'createdAt', context),
          updatedAt: _dateTime(object, 'updatedAt', context),
        ),
      );
    }
    return List<DocumentNote>.unmodifiable(notes);
  }

  List<DocumentNote> _decodeV2Notes(List<Object?> rawNotes) {
    final notes = <DocumentNote>[];
    final seenIds = <String>{};
    for (var i = 0; i < rawNotes.length; i++) {
      final context = 'notes.notes[$i]';
      final object = _object(rawNotes[i], context);
      _requireOnlyKeys(object, _noteV2Keys, context);
      final note = DocumentNote(
        id: _string(object, 'id', context),
        paragraphId: _string(object, 'paragraphId', context),
        text: _string(object, 'text', context),
        createdAt: _dateTime(object, 'createdAt', context),
        updatedAt: _dateTime(object, 'updatedAt', context),
      );
      if (!seenIds.add(note.id)) {
        throw InvalidDocumentException('duplicate note id: ${note.id}');
      }
      notes.add(note);
    }
    return List<DocumentNote>.unmodifiable(notes);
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

  static DateTime _dateTime(
    Map<String, Object?> object,
    String key,
    String context,
  ) {
    final raw = _string(object, key, context);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null || !parsed.isUtc) {
      throw InvalidDocumentException(
        '$context.$key must be an ISO-8601 UTC timestamp',
      );
    }
    return parsed.toUtc();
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
