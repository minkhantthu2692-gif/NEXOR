import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_note_editor.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_note.dart';

final _createdAt = DateTime.utc(2026, 12, 26, 9);
final _editedAt = DateTime.utc(2026, 12, 26, 10);

DocumentNote _note(
  String id,
  String paragraphId,
  String text, {
  DateTime? createdAt,
}) {
  return DocumentNote(
    id: id,
    paragraphId: paragraphId,
    text: text,
    createdAt: createdAt ?? _createdAt,
    updatedAt: createdAt ?? _createdAt,
  );
}

DocumentNoteEditor _editor({
  DateTime? now,
  List<String> ids = const <String>[],
}) {
  var index = 0;
  return DocumentNoteEditor(
    clock: () => now ?? _createdAt,
    idGenerator: ids.isEmpty ? null : (_) => ids[index++ % ids.length],
  );
}

void main() {
  group('DocumentNoteEditor', () {
    test('adds a trimmed UTC note with the generated id', () {
      final editor = _editor(ids: <String>['note-1']);
      final notes = editor.add(
        const <DocumentNote>[],
        paragraphId: 'block-1',
        text: '  Check this figure  ',
      );

      expect(notes, hasLength(1));
      final note = notes.single;
      expect(note.id, 'note-1');
      expect(note.paragraphId, 'block-1');
      expect(note.text, 'Check this figure');
      expect(note.createdAt, _createdAt);
      expect(note.updatedAt, _createdAt);
      expect(() => notes.add(note), throwsUnsupportedError);
    });

    test('allows more than one note for the same paragraph and appends', () {
      var counter = 0;
      final editor = DocumentNoteEditor(
        clock: () => _createdAt,
        idGenerator: (_) => 'note-${++counter}',
      );

      final first = editor.add(
        const <DocumentNote>[],
        paragraphId: 'block-1',
        text: 'First',
      );
      final second = editor.add(
        first,
        paragraphId: 'block-1',
        text: 'Second',
      );
      final third = editor.add(
        second,
        paragraphId: 'block-2',
        text: 'Third',
      );

      expect(third.map((note) => note.id), <String>[
        'note-1',
        'note-2',
        'note-3',
      ]);
      expect(second.map((note) => note.text), <String>['First', 'Second']);
      expect(second.every((note) => note.paragraphId == 'block-1'), isTrue);
    });

    test('default id generator produces unique non-blank note ids', () {
      final editor = DocumentNoteEditor(clock: () => _createdAt);
      var notes = const <DocumentNote>[];
      for (var i = 0; i < 20; i++) {
        notes = editor.add(notes, paragraphId: 'block-1', text: 'Note $i');
      }

      final ids = notes.map((note) => note.id).toSet();
      expect(ids, hasLength(20));
      expect(ids.every((id) => id.startsWith('note-')), isTrue);
    });

    test('rejects a duplicate generated note id', () {
      final editor = _editor(ids: <String>['note-1']);

      expect(
        () => editor.add(
          <DocumentNote>[_note('note-1', 'block-1', 'Existing')],
          paragraphId: 'block-1',
          text: 'New',
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('rejects blank and oversized note text', () {
      final editor = _editor(ids: <String>['note-1']);

      expect(
        () => editor.add(
          const <DocumentNote>[],
          paragraphId: 'block-1',
          text: '   ',
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.add(
          const <DocumentNote>[],
          paragraphId: 'block-1',
          text: 'a' * (DocumentNote.maxTextLength + 1),
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('updates one note in place and keeps its id, paragraph, and createdAt',
        () {
      final editor = _editor(now: _editedAt);
      final original = <DocumentNote>[
        _note('note-1', 'block-1', 'First'),
        _note('note-2', 'block-2', 'Second'),
      ];

      final notes = editor.update(
        original,
        noteId: 'note-1',
        text: '  Revised  ',
      );

      expect(notes.map((note) => note.id), <String>['note-1', 'note-2']);
      expect(notes.first.paragraphId, 'block-1');
      expect(notes.first.text, 'Revised');
      expect(notes.first.createdAt, _createdAt);
      expect(notes.first.updatedAt, _editedAt);
      expect(notes.last, _note('note-2', 'block-2', 'Second'));
      expect(original.first.text, 'First');
    });

    test('updates only the chosen note when a paragraph has several notes', () {
      final editor = _editor(now: _editedAt);
      final original = <DocumentNote>[
        _note('note-1', 'block-1', 'First'),
        _note('note-2', 'block-1', 'Second'),
      ];

      final notes = editor.update(
        original,
        noteId: 'note-2',
        text: 'Second revised',
      );

      expect(notes.first, original.first);
      expect(notes.last.id, 'note-2');
      expect(notes.last.text, 'Second revised');
      expect(notes.last.createdAt, _createdAt);
      expect(notes.last.updatedAt, _editedAt);
    });

    test('update keeps updatedAt at createdAt when the clock is earlier', () {
      final editor = _editor(
        now: _createdAt.subtract(const Duration(hours: 1)),
      );
      final notes = editor.update(
        <DocumentNote>[_note('note-1', 'block-1', 'First')],
        noteId: 'note-1',
        text: 'Revised',
      );

      expect(notes.single.createdAt, _createdAt);
      expect(notes.single.updatedAt, _createdAt);
    });

    test('update rejects a missing note id and invalid text', () {
      final editor = _editor(now: _editedAt);
      final notes = <DocumentNote>[_note('note-1', 'block-1', 'First')];

      expect(
        () => editor.update(notes, noteId: 'missing', text: 'Revised'),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.update(notes, noteId: 'note-1', text: '   '),
        throwsA(isA<InvalidDocumentException>()),
      );
      expect(
        () => editor.update(
          notes,
          noteId: 'note-1',
          text: 'a' * (DocumentNote.maxTextLength + 1),
        ),
        throwsA(isA<InvalidDocumentException>()),
      );
    });

    test('removes only the note with the given id', () {
      final editor = _editor(now: _editedAt);
      final original = <DocumentNote>[
        _note('note-1', 'block-1', 'First'),
        _note('note-2', 'block-1', 'Second'),
      ];

      final removed = editor.remove(original, noteId: 'note-1');

      expect(removed, <DocumentNote>[_note('note-2', 'block-1', 'Second')]);
      expect(removed, isNot(same(original)));
      final unchanged = editor.remove(original, noteId: 'missing');
      expect(unchanged, same(original));
    });
  });
}
