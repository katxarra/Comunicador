 import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/models/aac_button.dart';
import 'phrase_history.dart';

/// Phrases a caregiver keeps on purpose — "I want to eat", "Help me please" —
/// as opposed to [PhraseHistory], which is by recency.
///
/// Stored as JSON in `app_settings` so the phrases travel inside backup archives
/// without a schema change, and shared with the history entry codec.
class SavedPhrases {
  SavedPhrases._();
  static final SavedPhrases instance = SavedPhrases._();

  static const String settingKey = 'saved_phrases';
  static const int maxEntries = 40;

  Future<List<PhraseHistoryEntry>> load() async {
    final settings = await AppDatabase.instance.settings();
    final raw = settings[settingKey];
    if (raw == null || raw.isEmpty) return const <PhraseHistoryEntry>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <PhraseHistoryEntry>[];
      return decoded
          .whereType<Map<String, Object?>>()
          .map(PhraseHistoryEntry.fromJson)
          .toList();
    } on FormatException {
      return const <PhraseHistoryEntry>[];
    }
  }

  /// Keeps [phrase] for later. Saving the same sentence twice does not create a
  /// duplicate: the existing entry moves to the top instead.
  Future<List<PhraseHistoryEntry>> save(List<AacButton> phrase) async {
    if (phrase.isEmpty) return load();
    final entries = await load();
    final candidate = PhraseHistoryEntry(
      words: List<AacButton>.unmodifiable(phrase),
    );
    final key = candidate.text('en').toLowerCase();
    final updated = <PhraseHistoryEntry>[
      candidate,
      ...entries.where((entry) => entry.text('en').toLowerCase() != key),
    ].take(maxEntries).toList();
    await _save(updated);
    return updated;
  }

  Future<List<PhraseHistoryEntry>> removeAt(int index) async {
    final entries = await load();
    if (index < 0 || index >= entries.length) return entries;
    final updated = List<PhraseHistoryEntry>.of(entries)..removeAt(index);
    await _save(updated);
    return updated;
  }

  Future<List<PhraseHistoryEntry>> clear() async {
    await _save(const <PhraseHistoryEntry>[]);
    return const <PhraseHistoryEntry>[];
  }

  Future<void> _save(List<PhraseHistoryEntry> entries) => AppDatabase.instance
      .saveSetting(
        settingKey,
        jsonEncode(entries.map((entry) => entry.toJson()).toList()),
      );
}
