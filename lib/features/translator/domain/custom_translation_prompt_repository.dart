import 'custom_translation_prompt.dart';

/// Local persistence contract for user-defined translation prompts.
abstract interface class CustomTranslationPromptRepository {
  Future<List<CustomTranslationPrompt>> load();

  Future<void> save(List<CustomTranslationPrompt> prompts);
}
