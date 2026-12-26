import 'dart:math';

import '../domain/document_exceptions.dart';
import '../domain/document_note.dart';

typedef DocumentNoteIdGenerator = String Function(DateTime timestamp);

/// Applies note edits in memory before they are saved.
///
/// This is pure Dart so note identity, timestamps, and validation rules can be
/// unit tested without widgets. The resulting lists are unmodifiable and keep
/// their stored order; a new note is appended. A paragraph can hold more than
/// one note; notes are identified by [DocumentNote.id].
final class DocumentNoteEditor {
  DocumentNoteEditor({
    DateTime Function()? clock,
    DocumentNoteIdGenerator? idGenerator,
  })  : _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator ?? _generateId;

  final DateTime Function() _clock;
  final DocumentNoteIdGenerator _idGenerator;

  /// Returns [notes] with a new note for [paragraphId] built from [text].
  ///
  /// Throws [InvalidDocumentException] when [text] is blank or too long, or
  /// when the generated note ID is already in use.
  List<DocumentNote> add(
    List<DocumentNote> notes, {
    required String paragraphId,
    required String text,
  }) {
    final normalized = _validateText(text);
    final now = _clock().toUtc();
    final note = DocumentNote(
      id: _idGenerator(now),
      paragraphId: paragraphId,
      text: normalized,
      createdAt: now,
      updatedAt: now,
    );
    if (notes.any((existing) => existing.id == note.id)) {
      throw InvalidDocumentException('duplicate note id: ${note.id}');
    }
    return List<DocumentNote>.unmodifiable(<DocumentNote>[...notes, note]);
  }

  /// Returns [notes] with the note identified by [noteId] updated from [text].
  ///
  /// The note keeps its ID, paragraph, and `createdAt`; its position in the
  /// list is unchanged. Throws [InvalidDocumentException] when [noteId] is not
  /// found or [text] is blank or too long.
  List<DocumentNote> update(
    List<DocumentNote> notes, {
    required String noteId,
    required String text,
  }) {
    final normalized = _validateText(text);
    final index = notes.indexWhere((note) => note.id == noteId);
    if (index < 0) {
      throw InvalidDocumentException('note not found: $noteId');
    }
    final existing = notes[index];
    final now = _clock().toUtc();
    final updatedAt =
        now.isBefore(existing.createdAt) ? existing.createdAt : now;
    final updated = existing.copyWith(text: normalized, updatedAt: updatedAt);
    return List<DocumentNote>.unmodifiable(<DocumentNote>[
      for (var i = 0; i < notes.length; i++) i == index ? updated : notes[i],
    ]);
  }

  /// Returns [notes] without the note identified by [noteId].
  List<DocumentNote> remove(
    List<DocumentNote> notes, {
    required String noteId,
  }) {
    final remaining = <DocumentNote>[
      for (final note in notes)
        if (note.id != noteId) note,
    ];
    if (remaining.length == notes.length) {
      return notes;
    }
    return List<DocumentNote>.unmodifiable(remaining);
  }

  static String _validateText(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      throw const InvalidDocumentException('note text must not be empty');
    }
    if (normalized.length > DocumentNote.maxTextLength) {
      throw const InvalidDocumentException(
        'note text must not exceed ${DocumentNote.maxTextLength} characters',
      );
    }
    return normalized;
  }

  static String _generateId(DateTime timestamp) {
    final random = Random.secure();
    final randomHex = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final timePart = timestamp.microsecondsSinceEpoch.toRadixString(36);
    return 'note-$timePart-$randomHex';
  }
}
