import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/settings/data/key_value_settings_repository.dart';
import 'platform/storage/shared_preferences_key_value_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    NexorApp(
      settingsRepository: KeyValueSettingsRepository(
        SharedPreferencesKeyValueStore(),
      ),
    ),
  );
}
