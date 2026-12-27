import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../domain/translation_history_entry.dart';
import '../domain/translation_history_repository.dart';
import '../domain/translator_exceptions.dart';

/// [TranslationHistoryRepository] that stores translation history as one
/// schema-versioned JSON payload in a [KeyValueStore].
///
/// Payloads are validated strictly. Unknown fields, wrong types, malformed
/// timestamps, and unsupported schema versions raise typed errors instead of
/// silently discarding stored history.
final class KeyValueTranslationHistoryRepository
    implements TranslationHistoryRepository {
  KeyValueTranslationHistoryRepository(
    this._store, {
    this.storageKey = defaultStorageKey,
  });

  static const String defaultStorageKey = 'app.translator.history';
  static const int currentSchemaVersion = 1;

  final KeyValueStore _store;
  final String storageKey;

  @override
  Future<List<TranslationHistoryEntry>> load() async {
    final String? raw;
    try {
      raw = await _store.read(storageKey);
    } on Object {
      throw const TranslatorOperationException(
        'Translation history could not be read from local storage.',
      );
    }
    if (raw == null) {
      return const <TranslationHistoryEntry>[];
    }
    return _decode(raw);
  }

  @override
  Future<void> save(List<TranslationHistoryEntry> entries) async {
    try {
      await _store.write(storageKey, _encode(entries));
    } on Object {
      throw const TranslatorOperationException(
        'Translation history could not be saved to local storage.',
      );
    }
  }

  String _encode(List<TranslationHistoryEntry> entries) {
    return jsonEncode(<String, Object>{
      'schemaVersion': currentSchemaVersion,
      'entries': <Map<String, Object>>[
        for (final entry in entries)
          <String, Object>{
            'id': entry.id,
            'sourceText': entry.sourceText,
            'translatedText': entry.translatedText,
            'sourceLanguageCode': entry.sourceLanguageCode,
            'targetLanguageCode': entry.targetLanguageCode,
            'promptLabel': entry.promptLabel,
            'promptInstruction': entry.promptInstruction,
            'engineLabel': entry.engineLabel,
            'createdAt': entry.createdAt.toUtc().toIso8601String(),
          },
      ],
    });
  }

  List<TranslationHistoryEntry> _decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      throw const InvalidTranslationDataException(
        'Translation history payload is malformed JSON.',
      );
    }
    if (parsed is! Map<String, Object?>) {
      throw const InvalidTranslationDataException(
        'Translation history payload must be a JSON object.',
      );
    }
    final schemaVersion = parsed['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidTranslationDataException(
        'Translation history schemaVersion must be an integer.',
      );
    }
    if (schemaVersion != currentSchemaVersion) {
      throw UnsupportedTranslationSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }
    const allowedTopLevel = <String>{'schemaVersion', 'entries'};
    if (parsed.keys.any((key) => !allowedTopLevel.contains(key))) {
      throw const InvalidTranslationDataException(
        'Translation history payload has an unknown field.',
      );
    }
    final rawEntries = parsed['entries'];
    if (rawEntries is! List<Object?>) {
      throw const InvalidTranslationDataException(
        'Translation history entries must be a list.',
      );
    }
    final entries = <TranslationHistoryEntry>[];
    for (final rawEntry in rawEntries) {
      if (rawEntry is! Map<String, Object?>) {
        throw const InvalidTranslationDataException(
          'Each translation history entry must be an object.',
        );
      }
      entries.add(_decodeEntry(rawEntry));
    }
    return List<TranslationHistoryEntry>.unmodifiable(entries);
  }

  TranslationHistoryEntry _decodeEntry(Map<String, Object?> raw) {
    const allowed = <String>{
      'id',
      'sourceText',
      'translatedText',
      'sourceLanguageCode',
      'targetLanguageCode',
      'promptLabel',
      'promptInstruction',
      'engineLabel',
      'createdAt',
    };
    for (final key in raw.keys) {
      if (!allowed.contains(key)) {
        throw InvalidTranslationDataException(
          'Translation history entry has an unknown field: $key',
        );
      }
    }
    final createdAtRaw = _requireString(raw, 'createdAt');
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null || !createdAt.isUtc) {
      throw const InvalidTranslationDataException(
        'Translation history createdAt must be a UTC ISO-8601 timestamp.',
      );
    }
    return TranslationHistoryEntry(
      id: _requireString(raw, 'id'),
      sourceText: _requireString(raw, 'sourceText'),
      translatedText: _requireString(raw, 'translatedText'),
      sourceLanguageCode: _requireString(raw, 'sourceLanguageCode'),
      targetLanguageCode: _requireString(raw, 'targetLanguageCode'),
      promptLabel: _requireString(raw, 'promptLabel'),
      promptInstruction: _requireString(raw, 'promptInstruction'),
      engineLabel: _requireString(raw, 'engineLabel'),
      createdAt: createdAt,
    );
  }

  String _requireString(Map<String, Object?> raw, String key) {
    if (!raw.containsKey(key)) {
      throw InvalidTranslationDataException(
        'Translation history entry is missing field: $key',
      );
    }
    final value = raw[key];
    if (value is! String || value.trim().isEmpty) {
      throw InvalidTranslationDataException(
        'Translation history field $key must be a non-empty string.',
      );
    }
    return value;
  }
}
