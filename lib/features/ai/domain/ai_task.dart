/// AI usage surfaces that can optionally override the global default model.
enum AiTask {
  assistant('assistant', 'Assistant'),
  translator('translator', 'Translator'),
  editor('editor', 'Editor');

  const AiTask(this.storageKey, this.label);

  /// Stable key used in persisted JSON.
  final String storageKey;

  /// User-facing task label.
  final String label;

  static AiTask? fromStorageKey(String key) {
    for (final value in values) {
      if (value.storageKey == key) {
        return value;
      }
    }
    return null;
  }
}
