import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../domain/custom_translation_prompt.dart';
import '../domain/custom_translation_prompt_repository.dart';
import '../domain/translator_exceptions.dart';

/// [CustomTranslationPromptRepository] backed by schema-versioned JSON in a
/// [KeyValueStore].
final class KeyValueCustomTranslationPromptRepository
    implements CustomTranslationPromptRepository {
  KeyValueCustomTranslationPromptRepository(
    this._store, {
    this.storageKey = defaultStorageKey,
  });

  static const String defaultStorageKey = 'app.translator.prompts';
  static const int currentSchemaVersion = 1;

  final KeyValueStore _store;
  final String storageKey;

  @override
  Future<List<CustomTranslationPrompt>> load() async {
    final String? raw;
    try {
      raw = await _store.read(storageKey);
    } on Object {
      throw const TranslatorOperationException(
        'Custom translation prompts could not be read from local storage.',
      );
    }
    if (raw == null) {
      return const <CustomTranslationPrompt>[];
    }
    return _decode(raw);
  }

  @override
  Future<void> save(List<CustomTranslationPrompt> prompts) async {
    try {
      await _store.write(storageKey, _encode(prompts));
    } on Object {
      throw const TranslatorOperationException(
        'Custom translation prompts could not be saved to local storage.',
      );
    }
  }

  String _encode(List<CustomTranslationPrompt> prompts) {
    return jsonEncode(<String, Object>{
      'schemaVersion': currentSchemaVersion,
      'prompts': <Map<String, Object>>[
        for (final prompt in prompts)
          <String, Object>{
            'id': prompt.id,
            'label': prompt.label,
            'instruction': prompt.instruction,
            'createdAt': prompt.createdAt.toUtc().toIso8601String(),
          },
      ],
    });
  }

  List<CustomTranslationPrompt> _decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      throw const InvalidTranslationDataException(
        'Custom prompt payload is malformed JSON.',
      );
    }
    if (parsed is! Map<String, Object?>) {
      throw const InvalidTranslationDataException(
        'Custom prompt payload must be a JSON object.',
      );
    }
    final schemaVersion = parsed['schemaVersion'];
    if (schemaVersion is! int) {
      throw const InvalidTranslationDataException(
        'Custom prompt schemaVersion must be an integer.',
      );
    }
    if (schemaVersion != currentSchemaVersion) {
      throw UnsupportedTranslationSchemaException(
        foundVersion: schemaVersion,
        supportedVersion: currentSchemaVersion,
      );
    }
    const allowedTopLevel = <String>{'schemaVersion', 'prompts'};
    if (parsed.keys.any((key) => !allowedTopLevel.contains(key))) {
      throw const InvalidTranslationDataException(
        'Custom prompt payload has an unknown field.',
      );
    }
    final rawPrompts = parsed['prompts'];
    if (rawPrompts is! List<Object?>) {
      throw const InvalidTranslationDataException(
        'Custom prompts must be a list.',
      );
    }
    final prompts = <CustomTranslationPrompt>[];
    for (final rawPrompt in rawPrompts) {
      if (rawPrompt is! Map<String, Object?>) {
        throw const InvalidTranslationDataException(
          'Each custom prompt must be an object.',
        );
      }
      prompts.add(_decodePrompt(rawPrompt));
    }
    return List<CustomTranslationPrompt>.unmodifiable(prompts);
  }

  CustomTranslationPrompt _decodePrompt(Map<String, Object?> raw) {
    const allowed = <String>{'id', 'label', 'instruction', 'createdAt'};
    for (final key in raw.keys) {
      if (!allowed.contains(key)) {
        throw InvalidTranslationDataException(
          'Custom prompt has an unknown field: $key',
        );
      }
    }
    final createdAtRaw = _requireString(raw, 'createdAt');
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null || !createdAt.isUtc) {
      throw const InvalidTranslationDataException(
        'Custom prompt createdAt must be a UTC ISO-8601 timestamp.',
      );
    }
    return CustomTranslationPrompt(
      id: _requireString(raw, 'id'),
      label: _requireString(raw, 'label'),
      instruction: _requireString(raw, 'instruction'),
      createdAt: createdAt,
    );
  }

  String _requireString(Map<String, Object?> raw, String key) {
    if (!raw.containsKey(key)) {
      throw InvalidTranslationDataException(
        'Custom prompt is missing field: $key',
      );
    }
    final value = raw[key];
    if (value is! String || value.trim().isEmpty) {
      throw InvalidTranslationDataException(
        'Custom prompt field $key must be a non-empty string.',
      );
    }
    return value;
  }
}
