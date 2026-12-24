import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/documents/application/document_library_controller.dart';
import 'package:universal_document_studio/features/documents/domain/document.dart';
import 'package:universal_document_studio/features/documents/domain/document_block.dart';
import 'package:universal_document_studio/features/documents/domain/document_exceptions.dart';
import 'package:universal_document_studio/features/documents/domain/document_metadata.dart';
import 'package:universal_document_studio/features/documents/domain/document_provenance.dart';
import 'package:universal_document_studio/features/documents/domain/document_repository.dart';
import 'package:universal_document_studio/features/documents/domain/document_section.dart';
import 'package:universal_document_studio/features/documents/domain/text_run.dart';

typedef _ListHandler = Future<List<Document>> Function();
typedef _ReadHandler = Future<Document> Function(String id);
typedef _DocumentHandler = Future<void> Function(Document document);
typedef _DeleteHandler = Future<void> Function(String id);

final class _FakeDocumentRepository implements DocumentRepository {
  _FakeDocumentRepository({List<Document> initialDocuments = const []})
      : documents = List<Document>.of(initialDocuments);

  final List<Document> documents;
  _ListHandler? onList;
  _ReadHandler? onRead;
  _DocumentHandler? onCreate;
  _DocumentHandler? onUpdate;
  _DeleteHandler? onDelete;

  int listCalls = 0;
  final List<String> readIds = <String>[];
  final List<Document> createCalls = <Document>[];
  final List<Document> updateCalls = <Document>[];
  final List<String> deleteIds = <String>[];

  @override
  Future<void> create(Document document) async {
    createCalls.add(document);
    final handler = onCreate;
    if (handler != null) {
      await handler(document);
      return;
    }
    if (documents.any((existing) => existing.id == document.id)) {
      throw DocumentAlreadyExistsException(document.id);
    }
    documents.add(document);
  }

  @override
  Future<Document> read(String id) async {
    readIds.add(id);
    final handler = onRead;
    if (handler != null) {
      return handler(id);
    }
    final index = documents.indexWhere((document) => document.id == id);
    if (index == -1) {
      throw DocumentNotFoundException(id);
    }
    return documents[index];
  }

  @override
  Future<void> update(Document document) async {
    updateCalls.add(document);
    final handler = onUpdate;
    if (handler != null) {
      await handler(document);
      return;
    }
    final index = documents.indexWhere(
      (existing) => existing.id == document.id,
    );
    if (index == -1) {
      throw DocumentNotFoundException(document.id);
    }
    documents[index] = document;
  }

  @override
  Future<void> delete(String id) async {
    deleteIds.add(id);
    final handler = onDelete;
    if (handler != null) {
      await handler(id);
      return;
    }
    final index = documents.indexWhere((document) => document.id == id);
    if (index == -1) {
      throw DocumentNotFoundException(id);
    }
    documents.removeAt(index);
  }

  @override
  Future<List<Document>> list() async {
    listCalls++;
    final handler = onList;
    if (handler != null) {
      return handler();
    }
    return List<Document>.of(documents);
  }
}

final _createdAt = DateTime.utc(2026, 12, 24, 10, 30);

Document _document(
  String id, {
  String title = 'Note',
  String body = 'Body',
}) {
  return Document(
    id: id,
    metadata: DocumentMetadata(
      title: title,
      createdAt: _createdAt,
      updatedAt: _createdAt,
    ),
    provenance: DocumentProvenance(source: DocumentSourceType.created),
    sections: <DocumentSection>[
      DocumentSection(
        id: 'sec-1',
        blocks: <DocumentBlock>[
          ParagraphBlock(
            id: 'p-1',
            runs: <TextRun>[TextRun(text: body)],
          ),
        ],
      ),
    ],
  );
}

void main() {
  group('DocumentLibraryController loading', () {
    test('starts loading with an empty library and no errors', () {
      final controller = DocumentLibraryController(_FakeDocumentRepository());

      expect(controller.status, DocumentLibraryStatus.loading);
      expect(controller.documents, isEmpty);
      expect(controller.loadError, isNull);
      expect(controller.operationError, isNull);
      expect(controller.isMutating, isFalse);
    });

    test('load notifies loading then ready with sorted, unmodifiable documents',
        () async {
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[
          _document('b'),
          _document('a'),
          _document('c'),
        ],
      );
      final controller = DocumentLibraryController(repository);
      final statuses = <DocumentLibraryStatus>[];
      controller.addListener(() => statuses.add(controller.status));

      await controller.load();

      expect(statuses, [
        DocumentLibraryStatus.loading,
        DocumentLibraryStatus.ready,
      ]);
      expect(
        controller.documents.map((document) => document.id),
        <String>['a', 'b', 'c'],
      );
      expect(controller.loadError, isNull);
      expect(controller.operationError, isNull);
      expect(repository.listCalls, 1);
      expect(
        () => controller.documents.add(_document('d')),
        throwsUnsupportedError,
      );
    });

    test('refresh re-lists the library and replaces the documents', () async {
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[_document('a')],
      );
      final controller = DocumentLibraryController(repository);
      await controller.load();

      repository.documents.add(_document('b'));
      await controller.refresh();

      expect(
        controller.documents.map((document) => document.id),
        <String>['a', 'b'],
      );
      expect(controller.status, DocumentLibraryStatus.ready);
      expect(repository.listCalls, 2);
    });

    test('stores typed load failures and keeps the previous documents',
        () async {
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[_document('a')],
      );
      final controller = DocumentLibraryController(repository);
      await controller.load();
      final statuses = <DocumentLibraryStatus>[];
      controller.addListener(() => statuses.add(controller.status));
      repository.onList =
          () async => throw const DocumentStorageException('list');

      await controller.refresh();

      expect(controller.status, DocumentLibraryStatus.error);
      expect(controller.loadError, isA<DocumentStorageException>());
      expect(
        controller.documents.map((document) => document.id),
        <String>['a'],
      );
      expect(statuses, [
        DocumentLibraryStatus.loading,
        DocumentLibraryStatus.error,
      ]);
    });

    test('wraps unexpected load failures in a typed operation error', () async {
      final repository = _FakeDocumentRepository();
      repository.onList = () async => throw StateError('unexpected');
      final controller = DocumentLibraryController(repository);

      await controller.load();

      expect(controller.status, DocumentLibraryStatus.error);
      expect(controller.loadError, isA<DocumentOperationException>());
      expect(controller.documents, isEmpty);
    });

    test('ignores stale load results when a newer load completes first',
        () async {
      final first = Completer<List<Document>>();
      final second = Completer<List<Document>>();
      var calls = 0;
      final repository = _FakeDocumentRepository();
      repository.onList = () {
        calls++;
        return calls == 1 ? first.future : second.future;
      };
      final controller = DocumentLibraryController(repository);

      final firstLoad = controller.load();
      final secondLoad = controller.refresh();
      second.complete(<Document>[_document('b')]);
      await secondLoad;

      expect(
        controller.documents.map((document) => document.id),
        <String>['b'],
      );
      expect(controller.status, DocumentLibraryStatus.ready);

      first.complete(<Document>[_document('a')]);
      await firstLoad;

      expect(
        controller.documents.map((document) => document.id),
        <String>['b'],
      );
      expect(controller.status, DocumentLibraryStatus.ready);
      expect(controller.loadError, isNull);
    });
  });

  group('DocumentLibraryController reading one document', () {
    test('loadDocument reads without requiring a loaded library', () async {
      final document = _document('a');
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[document],
      );
      final controller = DocumentLibraryController(repository);

      final loaded = await controller.loadDocument('a');

      expect(loaded, document);
      expect(repository.readIds, <String>['a']);
      expect(controller.status, DocumentLibraryStatus.loading);
      expect(controller.documents, isEmpty);
      expect(controller.operationError, isNull);
    });

    test('loadDocument exposes typed failures and clears them on success',
        () async {
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[_document('a')],
      );
      final controller = DocumentLibraryController(repository);
      var notifications = 0;
      controller.addListener(() => notifications++);

      final missing = await controller.loadDocument('missing');

      expect(missing, isNull);
      expect(controller.operationError, isA<DocumentNotFoundException>());
      expect(
        (controller.operationError! as DocumentNotFoundException).documentId,
        'missing',
      );
      expect(notifications, 1);

      final loaded = await controller.loadDocument('a');

      expect(loaded?.id, 'a');
      expect(controller.operationError, isNull);
      expect(notifications, 2);
    });

    test('loadDocument wraps unexpected failures in a typed operation error',
        () async {
      final repository = _FakeDocumentRepository();
      repository.onRead = (_) async => throw StateError('unexpected');
      final controller = DocumentLibraryController(repository);

      final loaded = await controller.loadDocument('a');

      expect(loaded, isNull);
      expect(controller.operationError, isA<DocumentOperationException>());
    });
  });

  group('DocumentLibraryController mutations', () {
    late _FakeDocumentRepository repository;
    late DocumentLibraryController controller;

    setUp(() async {
      repository = _FakeDocumentRepository(
        initialDocuments: <Document>[_document('b')],
      );
      controller = DocumentLibraryController(repository);
      await controller.load();
    });

    test('create persists a document and inserts it in sorted order', () async {
      final document = _document('a');
      final busyStates = <bool>[];
      controller.addListener(() => busyStates.add(controller.isMutating));

      final result = await controller.create(document);

      expect(result, isTrue);
      expect(repository.createCalls, <Document>[document]);
      expect(
        controller.documents.map((entry) => entry.id),
        <String>['a', 'b'],
      );
      expect(controller.operationError, isNull);
      expect(controller.isMutating, isFalse);
      expect(busyStates, <bool>[true, false]);
    });

    test('save updates an existing document in the library', () async {
      final updated = _document('b', title: 'Updated', body: 'New body');

      final result = await controller.save(updated);

      expect(result, isTrue);
      expect(repository.updateCalls, <Document>[updated]);
      expect(controller.documents, <Document>[updated]);
      expect(controller.operationError, isNull);
    });

    test('delete removes a document after the repository succeeds', () async {
      final result = await controller.delete('b');

      expect(result, isTrue);
      expect(repository.deleteIds, <String>['b']);
      expect(controller.documents, isEmpty);
      expect(controller.operationError, isNull);
    });

    test('create exposes typed failures and leaves the library unchanged',
        () async {
      final existing = _document('b', title: 'Different');

      final result = await controller.create(existing);

      expect(result, isFalse);
      expect(controller.operationError, isA<DocumentAlreadyExistsException>());
      expect(controller.documents, <Document>[_document('b')]);
      expect(controller.isMutating, isFalse);
    });

    test('save exposes typed failures and leaves the library unchanged',
        () async {
      final missing = _document('missing');
      controller.addListener(() {});

      final result = await controller.save(missing);

      expect(result, isFalse);
      expect(controller.operationError, isA<DocumentNotFoundException>());
      expect(
        (controller.operationError! as DocumentNotFoundException).documentId,
        'missing',
      );
      expect(controller.documents, <Document>[_document('b')]);
    });

    test('delete exposes typed failures and leaves the library unchanged',
        () async {
      final result = await controller.delete('missing');

      expect(result, isFalse);
      expect(controller.operationError, isA<DocumentNotFoundException>());
      expect(controller.documents, <Document>[_document('b')]);
    });

    test('mutations wrap unexpected failures in a typed operation error',
        () async {
      repository.onCreate = (_) async => throw StateError('unexpected');

      final result = await controller.create(_document('a'));

      expect(result, isFalse);
      expect(controller.operationError, isA<DocumentOperationException>());
      expect(controller.documents, <Document>[_document('b')]);
      expect(controller.isMutating, isFalse);
    });

    test('starting a new mutation clears the previous operation error',
        () async {
      await controller.delete('missing');
      expect(controller.operationError, isNotNull);

      final result = await controller.create(_document('a'));

      expect(result, isTrue);
      expect(controller.operationError, isNull);
    });

    test('ignores mutations while loading or after a load error', () async {
      final failingRepository = _FakeDocumentRepository();
      failingRepository.onList =
          () async => throw const DocumentStorageException('list');
      final failingController = DocumentLibraryController(failingRepository);

      expect(await failingController.create(_document('a')), isFalse);
      expect(await failingController.save(_document('a')), isFalse);
      expect(await failingController.delete('a'), isFalse);
      expect(failingRepository.createCalls, isEmpty);
      expect(failingRepository.updateCalls, isEmpty);
      expect(failingRepository.deleteIds, isEmpty);
      expect(failingController.operationError, isNull);

      await failingController.load();
      expect(failingController.status, DocumentLibraryStatus.error);

      expect(await failingController.create(_document('a')), isFalse);
      expect(failingRepository.createCalls, isEmpty);
    });

    test('runs one mutation at a time and ignores loads while busy', () async {
      final gate = Completer<void>();
      final createStarted = Completer<void>();
      repository.onCreate = (_) async {
        createStarted.complete();
        await gate.future;
      };
      final creating = controller.create(_document('a'));
      await createStarted.future;

      expect(controller.isMutating, isTrue);
      expect(await controller.delete('b'), isFalse);
      await controller.refresh();

      expect(repository.deleteIds, isEmpty);
      expect(repository.listCalls, 1);

      gate.complete();
      expect(await creating, isTrue);
      expect(controller.isMutating, isFalse);
      expect(
        controller.documents.map((document) => document.id),
        <String>['a', 'b'],
      );
    });

    test('does not apply a mutation result after dispose', () async {
      final gate = Completer<void>();
      final createStarted = Completer<void>();
      repository.onCreate = (_) async {
        createStarted.complete();
        await gate.future;
      };
      var notifications = 0;
      controller.addListener(() => notifications++);
      final creating = controller.create(_document('a'));
      await createStarted.future;
      notifications = 0;

      controller.dispose();
      gate.complete();

      expect(await creating, isFalse);
      expect(controller.documents, <Document>[_document('b')]);
      expect(notifications, 0);
    });
  });

  group('DocumentLibraryController lifecycle', () {
    test('dispose stops notifications and ignores subsequent calls', () async {
      final repository = _FakeDocumentRepository(
        initialDocuments: <Document>[_document('a')],
      );
      final controller = DocumentLibraryController(repository);
      await controller.load();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.dispose();

      expect(await controller.create(_document('b')), isFalse);
      expect(await controller.save(_document('a')), isFalse);
      expect(await controller.delete('a'), isFalse);
      expect(await controller.loadDocument('a'), isNull);
      await controller.load();
      await controller.refresh();

      expect(notifications, 0);
      expect(repository.listCalls, 1);
      expect(repository.createCalls, isEmpty);
      expect(repository.updateCalls, isEmpty);
      expect(repository.deleteIds, isEmpty);
      expect(repository.readIds, isEmpty);
    });

    test('removeListener stops delivery to only that listener', () async {
      final repository = _FakeDocumentRepository();
      final controller = DocumentLibraryController(repository);
      var first = 0;
      var second = 0;
      void firstListener() => first++;
      void secondListener() => second++;
      controller.addListener(firstListener);
      controller.addListener(secondListener);

      controller.removeListener(firstListener);
      await controller.load();

      expect(first, 0);
      expect(second, 2);
    });
  });
}
