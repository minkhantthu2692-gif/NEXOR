import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';

void main() {
  testWidgets('app starts on the document library home', (tester) async {
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: KeyValueSettingsRepository(
          InMemoryKeyValueStore(),
        ),
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.text('Your document workspace'), findsNothing);
  });
}
