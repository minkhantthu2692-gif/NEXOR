import 'ai_model.dart';

/// Selectable model reference with an optional provider-supplied display name.
final class AiModelOption {
  const AiModelOption({
    required this.ref,
    this.displayName,
  });

  final AiModelRef ref;
  final String? displayName;

  String get modelId => ref.modelId;
  String get providerId => ref.providerId;

  /// Prefers the provider-supplied display name, falling back to the model ID.
  String get label {
    final name = displayName?.trim();
    return name == null || name.isEmpty ? modelId : name;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AiModelOption &&
            runtimeType == other.runtimeType &&
            ref == other.ref &&
            displayName == other.displayName;
  }

  @override
  int get hashCode => Object.hash(ref, displayName);

  @override
  String toString() {
    return 'AiModelOption(ref: $ref, displayName: $displayName)';
  }
}
