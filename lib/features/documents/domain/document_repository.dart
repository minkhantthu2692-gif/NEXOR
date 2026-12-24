import 'document.dart';

abstract interface class DocumentRepository {
  Future<void> create(Document document);

  Future<Document> read(String id);

  Future<void> update(Document document);

  Future<void> delete(String id);

  Future<List<Document>> list();
}
