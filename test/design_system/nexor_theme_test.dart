import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_file_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_highlight_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_note_repository.dart';
import 'package:universal_document_studio/features/documents/data/file_store_document_repository.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_custom_translation_prompt_repository.dart';
import 'package:universal_document_studio/features/translator/data/key_value_translation_history_repository.dart';

void main() {
  group('NexorTheme', () {
    test('light theme uses Material 3 with seed-derived light roles', () {
      final theme = NexorTheme.light();
      final expected = ColorScheme.fromSeed(
        seedColor: NexorColors.seed,
        brightness: Brightness.light,
      );

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);
      expect(theme.visualDensity, VisualDensity.standard);
      expect(theme.colorScheme.primary, expected.primary);
      expect(theme.colorScheme.secondary, expected.secondary);
      expect(theme.colorScheme.tertiary, expected.tertiary);
    });

    test('dark theme uses Material 3 with seed-derived dark roles', () {
      final theme = NexorTheme.dark();
      final expected = ColorScheme.fromSeed(
        seedColor: NexorColors.seed,
        brightness: Brightness.dark,
      );

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, expected.primary);
      expect(theme.colorScheme.surface, expected.surface);
      expect(
        theme.colorScheme.primary,
        isNot(NexorTheme.light().colorScheme.primary),
      );
    });

    test('component themes reference centralized token radii and roles', () {
      for (final theme in [NexorTheme.light(), NexorTheme.dark()]) {
        final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;
        final dialogShape = theme.dialogTheme.shape as RoundedRectangleBorder;

        expect(
          cardShape.borderRadius,
          BorderRadius.circular(NexorRadii.large),
        );
        expect(
          dialogShape.borderRadius,
          BorderRadius.circular(NexorRadii.extraLarge),
        );
        expect(
          theme.navigationBarTheme.indicatorColor,
          theme.colorScheme.secondaryContainer,
        );
        expect(
          theme.navigationBarTheme.backgroundColor,
          theme.colorScheme.surfaceContainer,
        );
        expect(theme.dividerTheme.color, theme.colorScheme.outlineVariant);
        expect(theme.appBarTheme.backgroundColor, theme.colorScheme.surface);
        expect(theme.textTheme.bodyMedium, isNotNull);
        expect(theme.textTheme.titleLarge, isNotNull);
        expect(theme.progressIndicatorTheme.color, theme.colorScheme.primary);
        expect(
          theme.dialogTheme.backgroundColor,
          theme.colorScheme.surfaceContainerHigh,
        );
        expect(
          theme.snackBarTheme.backgroundColor,
          theme.colorScheme.inverseSurface,
        );
      }
    });
  });

  test('spacing and radius tokens expose an ordered scale', () {
    expect(NexorSpacing.xs, lessThan(NexorSpacing.sm));
    expect(NexorSpacing.sm, lessThan(NexorSpacing.md));
    expect(NexorSpacing.md, lessThan(NexorSpacing.lg));
    expect(NexorSpacing.lg, lessThan(NexorSpacing.xl));
    expect(NexorRadii.small, lessThan(NexorRadii.medium));
    expect(NexorRadii.medium, lessThan(NexorRadii.large));
    expect(NexorRadii.large, lessThan(NexorRadii.extraLarge));
    expect(NexorMotion.fast, lessThan(NexorMotion.medium));
    expect(NexorMotion.medium, lessThan(NexorMotion.slow));
  });

  testWidgets('app wires light and dark NEXOR themes', (tester) async {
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

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.title, 'NEXOR');
    expect(app.theme?.useMaterial3, isTrue);
    expect(app.theme?.colorScheme.brightness, Brightness.light);
    expect(app.darkTheme?.useMaterial3, isTrue);
    expect(app.darkTheme?.colorScheme.brightness, Brightness.dark);
    expect(app.themeMode, ThemeMode.system);
  });
}
