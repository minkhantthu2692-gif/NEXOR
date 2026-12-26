import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';

final _createdAt = DateTime.utc(2026, 12, 26, 9);
final _updatedAt = DateTime.utc(2026, 12, 26, 10);

DocumentNote _note({
  String id = 'note-1',
  String paragraphId = 'block-1',
  String text = 'Check this figure',
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  return DocumentNote(
    id: id,
    paragraphId: paragraphId,
    text: text,
    createdAt: createdAt ?? _createdAt,
    updatedAt: updatedAt ?? _updatedAt,
  );
}

Matcher _invalidNote() => throwsA(isA<InvalidDocumentException>());

void main() {
  group('DocumentNote', () {
    test('trims note text and exposes value equality', () {
      final note = _note(text: '  Check this figure  ');

      expect(note.id, 'note-1');
      expect(note.paragraphId, 'block-1');
      expect(note.text, 'Check this figure');
      expect(note.createdAt, _createdAt);
      expect(note.updatedAt, _updatedAt);
      expect(note, _note());
      expect(note.hashCode, _note().hashCode);
      expect(note, isNot(_note(text: 'Different')));
      expect(note, isNot(_note(id: 'note-2')));
      expect(note, isNot(_note(paragraphId: 'block-2')));
    });

    test('accepts a note whose updatedAt equals createdAt', () {
      final note = _note(updatedAt: _createdAt);

      expect(note.updatedAt, _createdAt);
    });

    test('rejects blank ids, blank paragraph ids, blank text, and long text',
        () {
      expect(() => _note(id: '   '), _invalidNote());
      expect(() => _note(paragraphId: '   '), _invalidNote());
      expect(() => _note(text: '   '), _invalidNote());
      expect(
        () => _note(text: 'a' * (DocumentNote.maxTextLength + 1)),
        _invalidNote(),
      );
      expect(
        () => _note(
          text: 'a' * DocumentNote.maxTextLength,
        ),
        returnsNormally,
      );
    });

    test('rejects non-UTC timestamps and updatedAt before createdAt', () {
      expect(
        () => _note(createdAt: DateTime(2026, 12, 26, 9)),
        _invalidNote(),
      );
      expect(
        () => _note(updatedAt: _createdAt.subtract(const Duration(minutes: 1))),
        _invalidNote(),
      );
    });

    test('copyWith replaces only the given fields', () {
      final note = _note();

      final edited = note.copyWith(
        text: 'Revised note',
        updatedAt: _updatedAt.add(const Duration(minutes: 5)),
      );

      expect(edited.id, note.id);
      expect(edited.paragraphId, note.paragraphId);
      expect(edited.text, 'Revised note');
      expect(edited.createdAt, _createdAt);
      expect(
        edited.updatedAt,
        _updatedAt.add(const Duration(minutes: 5)),
      );
    });
  });
}
