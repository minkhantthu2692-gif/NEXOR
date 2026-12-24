import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/features/settings/data/key_value_settings_repository.dart';

void main() {
  testWidgets('foundation home page renders', (tester) async {
    await tester.pumpWidget(
      NexorApp(
        settingsRepository: KeyValueSettingsRepository(
          InMemoryKeyValueStore(),
        ),
      ),
    );

    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.text('Your document workspace'), findsOneWidget);
    expect(find.text('Import documents'), findsOneWidget);
  });
}
