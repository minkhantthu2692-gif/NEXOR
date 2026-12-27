import 'ai_configuration_exceptions.dart';

/// Built-in BYOK provider kinds plus a configurable OpenAI-compatible endpoint.
enum AiProviderType {
  gemini('gemini', 'Gemini'),
  openRouter('openRouter', 'OpenRouter'),
  groq('groq', 'Groq'),
  openAiCompatible('openAiCompatible', 'OpenAI-compatible');

  const AiProviderType(this.storageKey, this.label);

  /// Stable key used in persisted JSON.
  final String storageKey;

  /// User-facing provider type label.
  final String label;

  static AiProviderType? fromStorageKey(String key) {
    for (final value in values) {
      if (value.storageKey == key) {
        return value;
      }
    }
    return null;
  }
}

/// Configured AI provider endpoint metadata (never an API key).
final class AiProvider {
  factory AiProvider({
    required String id,
    required AiProviderType type,
    required String label,
    String? baseUrl,
  }) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Provider id must not be blank.',
      );
    }
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Provider name must not be blank.',
      );
    }
    if (trimmedLabel.length > 100) {
      throw const InvalidAiConfigurationException(
        'Provider name is too long.',
      );
    }

    final normalizedBaseUrl = _normalizeBaseUrlForType(type, baseUrl);
    return AiProvider._(
      id: trimmedId,
      type: type,
      label: trimmedLabel,
      baseUrl: normalizedBaseUrl,
    );
  }

  const AiProvider._({
    required this.id,
    required this.type,
    required this.label,
    required this.baseUrl,
  });

  final String id;
  final AiProviderType type;
  final String label;

  /// Normalized base URL for [AiProviderType.openAiCompatible]; `null` for
  /// built-in providers whose endpoints are fixed by the gateway.
  final String? baseUrl;

  /// Normalizes and validates a custom OpenAI-compatible base URL.
  ///
  /// HTTPS is required except for loopback hosts (useful for local model
  /// servers). Credentials, query strings, fragments, and blank values are
  /// rejected.
  static String normalizeCustomBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Base URL is required for an OpenAI-compatible provider.',
      );
    }
    if (trimmed.length > 2048) {
      throw const InvalidAiConfigurationException('Base URL is too long.');
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        !parsed.hasScheme ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        parsed.hasQuery ||
        parsed.hasFragment) {
      throw const InvalidAiConfigurationException(
        'Base URL must be an absolute URL without credentials, query, or '
        'fragment.',
      );
    }
    final scheme = parsed.scheme.toLowerCase();
    final isLoopback = parsed.host == 'localhost' ||
        parsed.host == '127.0.0.1' ||
        parsed.host == '::1';
    if (scheme != 'https' && !(scheme == 'http' && isLoopback)) {
      throw const InvalidAiConfigurationException(
        'Base URL must use HTTPS (HTTP is allowed only for loopback hosts).',
      );
    }
    final normalizedPath = parsed.path.replaceAll(RegExp(r'/+$'), '');
    final normalized = parsed.replace(
      scheme: scheme,
      path: normalizedPath,
      query: null,
      fragment: null,
    );
    return normalized.toString();
  }

  static String? _normalizeBaseUrlForType(
    AiProviderType type,
    String? baseUrl,
  ) {
    if (type == AiProviderType.openAiCompatible) {
      if (baseUrl == null) {
        throw const InvalidAiConfigurationException(
          'Base URL is required for an OpenAI-compatible provider.',
        );
      }
      return normalizeCustomBaseUrl(baseUrl);
    }
    if (baseUrl != null) {
      throw const InvalidAiConfigurationException(
        'Built-in providers use fixed endpoints and do not accept a base URL.',
      );
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiProvider &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            type == other.type &&
            label == other.label &&
            baseUrl == other.baseUrl;
  }

  @override
  int get hashCode => Object.hash(id, type, label, baseUrl);

  @override
  String toString() {
    return 'AiProvider(id: $id, type: $type, label: $label, '
        'baseUrl: $baseUrl)';
  }
}
