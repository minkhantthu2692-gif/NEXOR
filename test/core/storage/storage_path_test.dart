import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/storage_exceptions.dart';
import 'package:universal_document_studio/core/storage/storage.dart';

void main() {
  group('StoragePath', () {
    test('parses a valid nested relative path', () {
      final path = StoragePath.parse('originals/2026/report.pdf');

      expect(path.value, 'originals/2026/report.pdf');
      expect(path.segments, ['originals', '2026', 'report.pdf']);
      expect(path.name, 'report.pdf');
      expect(path.toString(), 'originals/2026/report.pdf');
    });

    test('supports value equality and child paths', () {
      final a = StoragePath.parse('working/doc-1.json');
      final b = StoragePath.parse('working/doc-1.json');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a.child('pages'),
        equals(StoragePath.parse('working/doc-1.json/pages')),
      );
    });

    test('rejects empty, absolute, and malformed paths', () {
      const invalid = [
        '',
        '/etc/passwd',
        'folder/',
        'a//b',
        '.',
        './file',
        'a/../b',
        '..',
        r'a\b',
        'bad\u0000name',
      ];

      for (final raw in invalid) {
        expect(
          () => StoragePath.parse(raw),
          throwsA(
            isA<InvalidStoragePathException>().having(
              (error) => error.rawPath,
              'rawPath',
              raw,
            ),
          ),
          reason: 'expected "$raw" to be rejected',
        );
      }
    });

    test('child validates the supplied segment', () {
      final root = StoragePath.parse('documents');

      expect(
        () => root.child('../escape'),
        throwsA(isA<InvalidStoragePathException>()),
      );
    });
  });
}
