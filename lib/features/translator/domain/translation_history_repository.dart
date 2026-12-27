import 'translation_history_entry.dart';

/// Local persistence contract for translation history (newest first).
abstract interface class TranslationHistoryRepository {
  Future<List<TranslationHistoryEntry>> load();

  Future<void> save(List<TranslationHistoryEntry> entries);
}
