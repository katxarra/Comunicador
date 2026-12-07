import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/models/aac_button.dart';

/// Persists the most recent spoken phrases so the History button can replay
/// them. Entries are stored as JSON in `app_settings`, which keeps the history
/// on the tablet and inside backup archives without a separate table.
class PhraseHistory {
  PhraseHistory._();
  static final PhraseHistory instance = PhraseHistory._();

  static const String _settingKey = 'phrase_history';
  static const int maxEntries = 20;

  Future<List<PhraseHistoryEntry>> load() async {
    final settings = await AppDatabase.instance.settings();
    final raw = settings[_settingKey];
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

  Future<List<PhraseHistoryEntry>> record(List<AacButton> phrase) async {
    if (phrase.isEmpty) return load();
    final entries = await load();
    final updated = <PhraseHistoryEntry>[
      PhraseHistoryEntry(words: List<AacButton>.unmodifiable(phrase)),
      ...entries,
    ].take(maxEntries).toList();
    await _save(updated);
    return updated;
  }

  Future<void> clear() => AppDatabase.instance.saveSetting(_settingKey, '[]');

  Future<void> _save(List<PhraseHistoryEntry> entries) => AppDatabase.instance
      .saveSetting(_settingKey, jsonEncode(entries.map((e) => e.toJson()).toList()));
}

class PhraseHistoryEntry {
  const PhraseHistoryEntry({required this.words});

  final List<AacButton> words;

  String text(String language) => words.map((word) => word.label(language)).join(' ');

  Map<String, Object?> toJson() => {
        'words': words
            .map((word) => {
                  'en': word.labelEn,
                  'es': word.labelEs,
                  'pt': word.labelPt,
                  'speech_en': word.speechTextEn,
                  'speech_es': word.speechTextEs,
                  'speech_pt': word.speechTextPt,
                  'icon': word.iconName,
                  'type': word.wordType.dbValue,
                })
            .toList(),
      };

  factory PhraseHistoryEntry.fromJson(Map<String, Object?> json) {
    final words = (json['words'] as List? ?? const <Object?>[])
        .whereType<Map<String, Object?>>()
        .map(
          (word) => AacButton(
            id: null,
            boardId: -1,
            positionIndex: -1,
            labelEn: word['en'] as String? ?? '',
            labelEs: word['es'] as String? ?? '',
            labelPt: word['pt'] as String? ?? '',
            speechTextEn: word['speech_en'] as String? ?? '',
            speechTextEs: word['speech_es'] as String? ?? '',
            speechTextPt: word['speech_pt'] as String? ?? '',
            iconName: word['icon'] as String? ?? 'image',
            wordType: WordTypeCodec.fromDb(word['type'] as String? ?? 'noun'),
          ),
        )
        .toList();
    return PhraseHistoryEntry(words: words);
  }
}
