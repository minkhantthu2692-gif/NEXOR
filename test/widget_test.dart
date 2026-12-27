import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

void main() {
  testWidgets('app starts on the document library home', (tester) async {
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: KeyValueSettingsRepository(
          InMemoryKeyValueStore(),
        ),
        aiConfigurationRepository: KeyValueAiConfigurationRepository(
          InMemoryKeyValueStore(),
        ),
        secretStore: InMemorySecretStore(),
        aiProviderGateway: const HttpAiProviderGateway(),
        documentRepository: FileStoreDocumentRepository(
          InMemoryFileStore(),
        ),
        documentNoteRepository: FileStoreDocumentNoteRepository(
          InMemoryFileStore(),
        ),
        documentHighlightRepository: FileStoreDocumentHighlightRepository(
          InMemoryFileStore(),
        ),
        translationHistoryRepository: KeyValueTranslationHistoryRepository(
          InMemoryKeyValueStore(),
        ),
        customTranslationPromptRepository:
            KeyValueCustomTranslationPromptRepository(
          InMemoryKeyValueStore(),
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
