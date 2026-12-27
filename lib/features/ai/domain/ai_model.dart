import 'ai_configuration_exceptions.dart';

/// Reference to one discovered or manually selected provider model.
///
/// Model identifiers are configuration values, never a hardcoded catalog.
final class AiModelRef {
  factory AiModelRef({
    required String providerId,
    required String modelId,
  }) {
    final trimmedProviderId = providerId.trim();
    if (trimmedProviderId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Model provider id must not be blank.',
      );
    }
    final trimmedModelId = modelId.trim();
    if (trimmedModelId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'Model id must not be blank.',
      );
    }
    if (trimmedModelId.length > 200) {
      throw const InvalidAiConfigurationException('Model id is too long.');
    }
    return AiModelRef._(
      providerId: trimmedProviderId,
      modelId: trimmedModelId,
    );
  }

  const AiModelRef._({
    required this.providerId,
    required this.modelId,
  });

  final String providerId;
  final String modelId;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiModelRef &&
            runtimeType == other.runtimeType &&
            providerId == other.providerId &&
            modelId == other.modelId;
  }

  @override
  int get hashCode => Object.hash(providerId, modelId);

  @override
  String toString() => 'AiModelRef(providerId: $providerId, modelId: $modelId)';
}
