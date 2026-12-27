import 'ai_configuration_exceptions.dart';

/// Health state of a stored API key reference. Secret material is never stored
/// in this metadata.
enum AiKeyHealthStatus {
  untested('untested'),
  healthy('healthy'),
  failed('failed');

  const AiKeyHealthStatus(this.storageKey);

  final String storageKey;

  static AiKeyHealthStatus? fromStorageKey(String key) {
    for (final value in values) {
      if (value.storageKey == key) {
        return value;
      }
    }
    return null;
  }
}

/// Non-secret metadata for one API key entry.
final class AiApiKeyMetadata {
  factory AiApiKeyMetadata({
    required String id,
    required String providerId,
    required String label,
    AiKeyHealthStatus status = AiKeyHealthStatus.untested,
    DateTime? checkedAt,
  }) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'API key id must not be blank.',
      );
    }
    final trimmedProviderId = providerId.trim();
    if (trimmedProviderId.isEmpty) {
      throw const InvalidAiConfigurationException(
        'API key provider id must not be blank.',
      );
    }
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) {
      throw const InvalidAiConfigurationException(
        'API key label must not be blank.',
      );
    }
    if (trimmedLabel.length > 100) {
      throw const InvalidAiConfigurationException(
        'API key label is too long.',
      );
    }
    if (status == AiKeyHealthStatus.untested) {
      if (checkedAt != null) {
        throw const InvalidAiConfigurationException(
          'Untested API keys must not include a check timestamp.',
        );
      }
    } else if (checkedAt == null || !checkedAt.isUtc) {
      throw const InvalidAiConfigurationException(
        'Checked API key health requires a UTC timestamp.',
      );
    }
    return AiApiKeyMetadata._(
      id: trimmedId,
      providerId: trimmedProviderId,
      label: trimmedLabel,
      status: status,
      checkedAt: checkedAt,
    );
  }

  const AiApiKeyMetadata._({
    required this.id,
    required this.providerId,
    required this.label,
    required this.status,
    required this.checkedAt,
  });

  final String id;
  final String providerId;
  final String label;
  final AiKeyHealthStatus status;
  final DateTime? checkedAt;

  /// Returns a copy with updated health metadata.
  AiApiKeyMetadata withHealth(
    AiKeyHealthStatus status, {
    DateTime? checkedAt,
  }) {
    return AiApiKeyMetadata(
      id: id,
      providerId: providerId,
      label: label,
      status: status,
      checkedAt: checkedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiApiKeyMetadata &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            providerId == other.providerId &&
            label == other.label &&
            status == other.status &&
            checkedAt == other.checkedAt;
  }

  @override
  int get hashCode => Object.hash(id, providerId, label, status, checkedAt);

  @override
  String toString() {
    return 'AiApiKeyMetadata(id: $id, providerId: $providerId, '
        'label: $label, status: $status, checkedAt: $checkedAt)';
  }
}
