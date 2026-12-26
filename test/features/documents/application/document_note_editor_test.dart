import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_note_editor.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';

final _createdAt = DateTime.utc(2026, 12, 26, 9);
final _editedAt = DateTime.utc(2026, 12, 26, 10);

DocumentNote _note(String paragraphId, String text, {DateTime? createdAt}) {
  return DocumentNote(
    paragraphId: paragraphId,
    text: text,
    createdAt: createdAt ?? _createdAt,
    updatedAt: createdAt ?? _createdAt,
  );
}

void main() {
  group('DocumentNoteEditor', () {
    test('creates a trimmed UTC note with the clock time', () {
      final editor = DocumentNoteEditor(clock: () => _createdAt);
      final notes = editor.save(
        const <DocumentNote>[],
        paragraphId: 'block-1',
        text: '  Check this figure  ',
      );

      expect(notes, hasLength(1));
      final note = notes.single;
      expect(note.paragraphId, 'block-1');
      expect(note.text, 'Check this figure');
      expect(note.createdAt, _createdAt);
      expect(note.updatedAt, _createdAt);
      expect(() => notes.add(note), throwsUnsupportedError);
    });

    test('appends new notes after existing notes', () {
      final editor = DocumentNoteEditor(clock: () => _editedAt);
      final notes = editor.save(
        <DocumentNote>[_note('block-1', 'First')],
        paragraphId: 'block-2',
        text: 'Second',
      );

      expect(notes.map((note) => note.paragraphId), <String>[
        'block-1',
        'block-2',
      ]);
      expect(notes.first, _note('block-1', 'First'));
    });

    test('updates a note in place and keeps createdAt', () {
      final editor = DocumentNoteEditor(clock: () => _editedAt);
      final notes = editor.save(
        <DocumentNote>[
          _note('block-1', 'First'),
          _note('block-2', 'Second'),
        ],
        paragraphId: 'block-1',
        text: '  Revised  ',
      );

      expect(notes.map((note) => note.paragraphId), <String>[
        'block-1',
        'block-2',
      ]);
      expect(notes.first.text, 'Revised');
      expect(notes.first.createdAt, _createdAt);
      expect(notes.first.updatedAt, _editedAt);
      expect(notes.last, _note('block-2', 'Second'));
    });

    test('keeps updatedAt at createdAt when the clock is earlier', () {
      final editor = DocumentNoteEditor(
        clock: () => _createdAt.subtract(const Duration(hours: 1)),
      );
      final notes = editor.save(
        <DocumentNote>[_note('block-1', 'First')],
        paragraphId: 'block-1',
        text: 'Revised',
      );

      expect(notes.single.createdAt, _createdAt);
      expect(notes.single.updatedAt, _createdAt);
    });

    test('rejects blank and oversized note text', () {
      final editor = DocumentNoteEditor(clock: () => _editedAt);

      expect(
        () => editor.save(
          const <DocumentNote>[],
          paragraphId: 'block-1',
          text: '   ',
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.save(
          const <DocumentNote>[],
          paragraphId: 'block-1',
          text: 'a' * (DocumentNote.maxTextLength + 1),
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('removes the note for a paragraph and keeps the others', () {
      final editor = DocumentNoteEditor(clock: () => _editedAt);
      final original = <DocumentNote>[
        _note('block-1', 'First'),
        _note('block-2', 'Second'),
      ];

      final removed = editor.remove(original, paragraphId: 'block-1');

      expect(removed, <DocumentNote>[_note('block-2', 'Second')]);
      expect(removed, isNot(same(original)));
      final unchanged = editor.remove(original, paragraphId: 'missing');
      expect(unchanged, same(original));
    });
  });
}
