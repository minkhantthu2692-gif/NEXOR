import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/ai/data/http_ai_provider_gateway.dart';
import 'features/ai/data/key_value_ai_configuration_repository.dart';
import 'features/documents/data/file_store_document_highlight_repository.dart';
import 'features/documents/data/file_store_document_note_repository.dart';
import 'features/documents/data/file_store_document_repository.dart';
import 'features/scanner/data/camera_permission_scanner_gateway.dart';
import 'features/settings/data/key_value_settings_repository.dart';
import 'features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'features/translator/data/key_value_translation_history_repository.dart';
import 'platform/scanner/permission_handler_camera_permission_source.dart';
import 'platform/storage/android_keystore_secret_store.dart';
import 'platform/storage/file_system_file_store.dart';
import 'platform/storage/shared_preferences_key_value_store.dart';
import 'platform/theme/android_dynamic_color_source.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    NexorApp(
      settingsRepository: KeyValueSettingsRepository(
        SharedPreferencesKeyValueStore(),
      ),
      aiConfigurationRepository: KeyValueAiConfigurationRepository(
        SharedPreferencesKeyValueStore(),
      ),
      secretStore: AndroidKeystoreSecretStore(),
      aiProviderGateway: const HttpAiProviderGateway(),
      documentRepository: FileStoreDocumentRepository(
        FileSystemFileStore(),
      ),
      documentNoteRepository: FileStoreDocumentNoteRepository(
        FileSystemFileStore(),
      ),
      documentHighlightRepository: FileStoreDocumentHighlightRepository(
        FileSystemFileStore(),
      ),
      translationHistoryRepository: KeyValueTranslationHistoryRepository(
        SharedPreferencesKeyValueStore(),
      ),
      customTranslationPromptRepository:
          KeyValueCustomTranslationPromptRepository(
        SharedPreferencesKeyValueStore(),
      ),
      scannerGateway: const CameraPermissionScannerGateway(
        permissionSource: PermissionHandlerCameraPermissionSource(),
      ),
      dynamicColorSource: AndroidDynamicColorSource(),
    ),
  );
}
