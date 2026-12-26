import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/documents/data/file_store_document_highlight_repository.dart';
import 'features/documents/data/file_store_document_note_repository.dart';
import 'features/documents/data/file_store_document_repository.dart';
import 'features/settings/data/key_value_settings_repository.dart';
import 'platform/storage/file_system_file_store.dart';
import 'platform/storage/shared_preferences_key_value_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    NexorApp(
      settingsRepository: KeyValueSettingsRepository(
        SharedPreferencesKeyValueStore(),
      ),
      documentRepository: FileStoreDocumentRepository(
        FileSystemFileStore(),
      ),
      documentNoteRepository: FileStoreDocumentNoteRepository(
        FileSystemFileStore(),
      ),
      documentHighlightRepository: FileStoreDocumentHighlightRepository(
        FileSystemFileStore(),
      ),
    ),
  );
}
