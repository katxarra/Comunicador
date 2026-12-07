import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_button.dart';
import 'package:offline_aac/features/communication/services/phrase_history.dart';

AacButton _word(String en, String es, String pt) => AacButton(
  id: null,
  boardId: -1,
  positionIndex: -1,
  labelEn: en,
  labelEs: es,
  labelPt: pt,
  speechTextEn: en,
  speechTextEs: es,
  speechTextPt: pt,
  iconName: en.toLowerCase(),
  wordType: WordType.verb,
);

void main() {
  test('a phrase survives the json round trip that saved phrases use', () {
    final entry = PhraseHistoryEntry(
      words: <AacButton>[
        _word('I', 'Yo', 'Eu'),
        _word('Want', 'Quiero', 'Quero'),
        _word('Eat', 'Como', 'Como'),
      ],
    );

    final restored = PhraseHistoryEntry.fromJson(entry.toJson());

    expect(restored.text('en'), 'I Want Eat');
    expect(restored.text('es'), 'Yo Quiero Como');
    expect(restored.text('pt'), 'Eu Quero Como');
    expect(restored.words.length, 3);
  });

  test('saved phrases compare by their English text, so duplicates collapse', () {
    final first = PhraseHistoryEntry(
      words: <AacButton>[_word('I', 'Yo', 'Eu'), _word('Want', 'Quiero', 'Quero')],
    );
    final same = PhraseHistoryEntry(
      words: <AacButton>[_word('I', 'Yo', 'Eu'), _word('Want', 'Quiero', 'Quero')],
    );
    final other = PhraseHistoryEntry(
      words: <AacButton>[_word('Help', 'Ayuda', 'Ajuda')],
    );

    expect(first.text('en').toLowerCase(), same.text('en').toLowerCase());
    expect(first.text('en').toLowerCase(), isNot(other.text('en').toLowerCase()));
  });

  test('an empty phrase is not worth saving', () {
    final empty = PhraseHistoryEntry(words: const <AacButton>[]);
    expect(empty.text('en'), isEmpty);
  });
}
