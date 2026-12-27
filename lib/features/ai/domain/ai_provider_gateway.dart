import 'ai_configuration_exceptions.dart';
import 'ai_provider.dart';

/// One model returned by provider model discovery.
final class AiDiscoveredModel {
  factory AiDiscoveredModel({
    required String modelId,
    String? displayName,
  }) {
    final trimmedModelId = modelId.trim();
    if (trimmedModelId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Discovered model id must not be blank.',
      );
    }
    final trimmedDisplayName = displayName?.trim();
    return AiDiscoveredModel._(
      modelId: trimmedModelId,
      displayName: trimmedDisplayName == null || trimmedDisplayName.isEmpty
          ? null
          : trimmedDisplayName,
    );
  }

  const AiDiscoveredModel._({
    required this.modelId,
    required this.displayName,
  });

  final String modelId;
  final String? displayName;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiDiscoveredModel &&
            runtimeType == other.runtimeType &&
            modelId == other.modelId &&
            displayName == other.displayName;
  }

  @override
  int get hashCode => Object.hash(modelId, displayName);

  @override
  String toString() {
    return 'AiDiscoveredModel(modelId: $modelId, displayName: $displayName)';
  }
}

/// Classification for provider network/discovery failures without exposing
/// response bodies, API keys, or other secret material.
enum AiProviderErrorKind {
  unauthorized,
  network,
  notFound,
  rateLimited,
  server,
  invalidResponse,
}

/// Typed provider failure suitable for user-facing guidance.
final class AiProviderException implements Exception {
  const AiProviderException(
    this.kind, {
    this.statusCode,
  });

  final AiProviderErrorKind kind;
  final int? statusCode;

  @override
  String toString() {
    return 'AiProviderException(kind: $kind, statusCode: $statusCode)';
  }
}

/// Fetches available models for a provider using a stored API key.
///
/// Implementations discover models from provider APIs and must not hardcode a
/// model catalog. Providers without a supported discovery API should surface a
/// typed failure instead of fabricated models.
abstract interface class AiProviderGateway {
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  });
}
