import 'translator_exceptions.dart';

/// User-defined translation prompt stored locally.
final class CustomTranslationPrompt {
  factory CustomTranslationPrompt({
    required String id,
    required String label,
    required String instruction,
    required DateTime createdAt,
  }) {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const InvalidTranslationDataException(
        'Custom prompt id must not be blank.',
      );
    }
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) {
      throw const InvalidTranslationDataException(
        'Custom prompt label must not be blank.',
      );
    }
    if (trimmedLabel.length > maxLabelLength) {
      throw const InvalidTranslationDataException(
        'Custom prompt label is too long.',
      );
    }
    final trimmedInstruction = instruction.trim();
    if (trimmedInstruction.isEmpty) {
      throw const InvalidTranslationDataException(
        'Custom prompt instruction must not be blank.',
      );
    }
    if (trimmedInstruction.length > maxInstructionLength) {
      throw const InvalidTranslationDataException(
        'Custom prompt instruction is too long.',
      );
    }
    return CustomTranslationPrompt._(
      id: trimmedId,
      label: trimmedLabel,
      instruction: trimmedInstruction,
      createdAt: createdAt.toUtc(),
    );
  }

  const CustomTranslationPrompt._({
    required this.id,
    required this.label,
    required this.instruction,
    required this.createdAt,
  });

  static const int maxLabelLength = 80;
  static const int maxInstructionLength = 600;

  final String id;
  final String label;
  final String instruction;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CustomTranslationPrompt &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            label == other.label &&
            instruction == other.instruction &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(id, label, instruction, createdAt);

  @override
  String toString() {
    return 'CustomTranslationPrompt(id: $id, label: $label)';
  }
}
