/// Purpose category for built-in translation prompt styles.
enum TranslationPromptCategory {
  general('General'),
  business('Business'),
  academic('Academic'),
  technical('Technical'),
  creative('Creative'),
  personal('Personal');

  const TranslationPromptCategory(this.label);

  final String label;
}

/// Built-in translation prompt style with a purpose category and instruction.
final class TranslationPromptStyle {
  const TranslationPromptStyle({
    required this.id,
    required this.label,
    required this.category,
    required this.instruction,
  });

  static const String defaultStyleId = 'natural';

  final String id;
  final String label;
  final TranslationPromptCategory category;
  final String instruction;

  /// Built-in styles grouped by purpose in [TranslationPromptCategory] order.
  static const List<TranslationPromptStyle> builtIn = <TranslationPromptStyle>[
    TranslationPromptStyle(
      id: 'natural',
      label: 'Natural',
      category: TranslationPromptCategory.general,
      instruction:
          'Translate naturally and accurately, using tone and register that '
          'fit the original text.',
    ),
    TranslationPromptStyle(
      id: 'faithful',
      label: 'Faithful',
      category: TranslationPromptCategory.general,
      instruction:
          'Stay close to the original wording and sentence structure while '
          'keeping the translation grammatical.',
    ),
    TranslationPromptStyle(
      id: 'concise',
      label: 'Concise',
      category: TranslationPromptCategory.general,
      instruction:
          'Translate as clearly and concisely as possible without losing '
          'meaning.',
    ),
    TranslationPromptStyle(
      id: 'business',
      label: 'Business',
      category: TranslationPromptCategory.business,
      instruction: 'Use professional business language suitable for workplace '
          'communication.',
    ),
    TranslationPromptStyle(
      id: 'marketing',
      label: 'Marketing',
      category: TranslationPromptCategory.business,
      instruction:
          'Use persuasive, polished marketing language while keeping the '
          'meaning accurate.',
    ),
    TranslationPromptStyle(
      id: 'legal',
      label: 'Legal',
      category: TranslationPromptCategory.business,
      instruction:
          'Use precise, formal legal-style wording. Preserve terminology '
          'consistently and do not add legal interpretation.',
    ),
    TranslationPromptStyle(
      id: 'academic',
      label: 'Academic',
      category: TranslationPromptCategory.academic,
      instruction:
          'Use formal academic language with precise terminology suitable for '
          'scholarly writing.',
    ),
    TranslationPromptStyle(
      id: 'educational',
      label: 'Educational',
      category: TranslationPromptCategory.academic,
      instruction:
          'Use clear, simple language suitable for learners and general '
          'readers.',
    ),
    TranslationPromptStyle(
      id: 'technical',
      label: 'Technical',
      category: TranslationPromptCategory.technical,
      instruction:
          'Use accurate technical terminology and keep code, commands, and '
          'identifiers unchanged.',
    ),
    TranslationPromptStyle(
      id: 'documentation',
      label: 'Documentation',
      category: TranslationPromptCategory.technical,
      instruction: 'Use clear, consistent documentation style with direct '
          'instructions.',
    ),
    TranslationPromptStyle(
      id: 'literary',
      label: 'Literary',
      category: TranslationPromptCategory.creative,
      instruction:
          'Use expressive, natural literary language that preserves style and '
          'imagery.',
    ),
    TranslationPromptStyle(
      id: 'subtitles',
      label: 'Subtitles',
      category: TranslationPromptCategory.creative,
      instruction:
          'Produce concise, easy-to-read subtitles that preserve meaning and '
          'fit subtitle timing.',
    ),
    TranslationPromptStyle(
      id: 'casual',
      label: 'Casual',
      category: TranslationPromptCategory.personal,
      instruction:
          'Use friendly conversational language, like a native speaker '
          'writing informally.',
    ),
    TranslationPromptStyle(
      id: 'message',
      label: 'Message',
      category: TranslationPromptCategory.personal,
      instruction: 'Use natural, polite everyday messaging language.',
    ),
  ];

  static TranslationPromptStyle? byId(String id) {
    for (final style in builtIn) {
      if (style.id == id) {
        return style;
      }
    }
    return null;
  }
}
