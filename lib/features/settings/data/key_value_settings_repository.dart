import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../../../core/theme/color_palettes.dart';
import '../domain/app_settings.dart';
import '../domain/settings_exceptions.dart';
import '../domain/settings_repository.dart';

/// [SettingsRepository] that stores the whole settings object as one
/// schema-versioned JSON payload in a [KeyValueStore].
///
/// Missing fields within a supported schema version fall back to
/// [AppSettings.defaults]. Malformed payloads or unsupported schema versions
/// raise typed errors instead of being silently reset.
final class KeyValueSettingsRepository implements SettingsRepository {
  KeyValueSettingsRepository(
    this._store, {
    this.storageKey = defaultStorageKey,
  });

  /// Default key under which the JSON payload is stored.
  static const String defaultStorageKey = 'app.settings';

  /// Schema version written by this build and accepted on load.
  static const int currentSchemaVersion = 1;

  final KeyValueStore _store;
  final String storageKey;

  @override
  Future<AppSettings> load() async {
    final raw = await _store.read(storageKey);
    if (raw == null) {
      return const AppSettings.defaults();
    }
    return _decode(raw);
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _store.write(storageKey, _encode(settings));
  }

  String _encode(AppSettings settings) {
    return jsonEncode(<String, Object>{
      'schemaVersion': currentSchemaVersion,
      'themeMode': switch (settings.themeMode) {
        AppThemeMode.system => 'system',
        AppThemeMode.light => 'light',
        AppThemeMode.dark => 'dark',
      },
      'dynamicColorEnabled': settings.dynamicColorEnabled,
      'customColorEnabled': settings.customColorEnabled,
      'customColorPaletteId': settings.customColorPaletteId,
      'hapticsEnabled': settings.hapticsEnabled,
      'animationsEnabled': settings.animationsEnabled,
      'translatorInputLimit': settings.translatorInputLimit,
    });
  }

  AppSettings _decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException catch (error) {
      throw InvalidSettingsException('malformed JSON: ${error.message}');
    }

    if (parsed is! Map<String, Object?>) {
      throw const InvalidSettingsException('payload must be a JSON object');
    }

    final schemaVersion = parsed['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidSettingsException(
        'schemaVersion must be an integer',
      );
    }
    if (schemaVersion != currentSchemaVersion) {
      throw UnsupportedSettingsSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }

    const defaults = AppSettings.defaults();
    return AppSettings(
      themeMode: _decodeThemeMode(parsed, defaults.themeMode),
      dynamicColorEnabled: _decodeBool(
        parsed,
        'dynamicColorEnabled',
        defaults.dynamicColorEnabled,
      ),
      customColorEnabled: _decodeBool(
        parsed,
        'customColorEnabled',
        defaults.customColorEnabled,
      ),
      customColorPaletteId: _decodePaletteId(
        parsed,
        defaults.customColorPaletteId,
      ),
      hapticsEnabled: _decodeBool(
        parsed,
        'hapticsEnabled',
        defaults.hapticsEnabled,
      ),
      animationsEnabled: _decodeBool(
        parsed,
        'animationsEnabled',
        defaults.animationsEnabled,
      ),
      translatorInputLimit: _decodeTranslatorInputLimit(
        parsed,
        defaults.translatorInputLimit,
      ),
    );
  }

  int _decodeTranslatorInputLimit(
    Map<String, Object?> payload,
    int fallback,
  ) {
    const key = 'translatorInputLimit';
    if (!payload.containsKey(key)) {
      return fallback;
    }
    final value = payload[key];
    if (value is! int ||
        value < AppSettings.minTranslatorInputLimit ||
        value > AppSettings.maxTranslatorInputLimit) {
      throw const InvalidSettingsException(
        'translatorInputLimit must be an integer between '
        '${AppSettings.minTranslatorInputLimit} and '
        '${AppSettings.maxTranslatorInputLimit}',
      );
    }
    return value;
  }

  AppThemeMode _decodeThemeMode(
    Map<String, Object?> payload,
    AppThemeMode fallback,
  ) {
    if (!payload.containsKey('themeMode')) {
      return fallback;
    }
    return switch (payload['themeMode']) {
      'system' => AppThemeMode.system,
      'light' => AppThemeMode.light,
      'dark' => AppThemeMode.dark,
      final Object? other => throw InvalidSettingsException(
          'themeMode has unsupported value: $other',
        ),
    };
  }

  bool _decodeBool(
    Map<String, Object?> payload,
    String key,
    bool fallback,
  ) {
    if (!payload.containsKey(key)) {
      return fallback;
    }
    final value = payload[key];
    if (value is bool) {
      return value;
    }
    throw InvalidSettingsException('$key must be a boolean');
  }

  String _decodePaletteId(
    Map<String, Object?> payload,
    String fallback,
  ) {
    const key = 'customColorPaletteId';
    if (!payload.containsKey(key)) {
      return fallback;
    }
    final value = payload[key];
    if (value is! String || !ColorPalettes.isKnown(value)) {
      throw const InvalidSettingsException(
        'customColorPaletteId has an unknown palette',
      );
    }
    return value;
  }
}
