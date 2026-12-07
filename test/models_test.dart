import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_board.dart';
import 'package:offline_aac/core/models/aac_button.dart';

void main() {
  group('AAC button model', () {
    test('switches visible labels and speech by language without changing slot', () {
      const button = AacButton(
        id: 7,
        boardId: 2,
        positionIndex: 13,
        labelEn: 'I want',
        labelEs: 'Quiero',
        labelPt: 'Quero',
        speechTextEn: 'I want',
        speechTextEs: 'Quiero',
        speechTextPt: 'Quero',
        iconName: 'favorite',
        wordType: WordType.verb,
      );

      expect(button.label('en'), 'I want');
      expect(button.label('es'), 'Quiero');
      expect(button.label('pt'), 'Quero');
      expect(button.speech('en'), 'I want');
      expect(button.speech('es'), 'Quiero');
      expect(button.speech('pt'), 'Quero');
      expect(button.positionIndex, 13);
    });

    test('falls back to English when a translation is missing', () {
      const button = AacButton(
        id: 8,
        boardId: 2,
        positionIndex: 4,
        labelEn: 'Help',
        labelEs: '',
        labelPt: '',
        speechTextEn: 'Help',
        speechTextEs: '',
        speechTextPt: '',
        iconName: 'help',
        wordType: WordType.verb,
      );

      expect(button.label('es'), 'Help');
      expect(button.label('pt'), 'Help');
      expect(button.speech('es'), 'Help');
      expect(button.speech('pt'), 'Help');
    });

    test('serializes stable position, word type and folder target', () {
      const button = AacButton(
        id: null,
        boardId: 1,
        positionIndex: 21,
        labelEn: 'Food',
        labelEs: 'Comida',
        labelPt: 'Comida',
        speechTextEn: 'Food',
        speechTextEs: 'Comida',
        speechTextPt: 'Comida',
        iconName: 'restaurant',
        wordType: WordType.folder,
        targetBoardId: 8,
      );

      final restored = AacButton.fromMap(button.toMap());

      expect(restored.positionIndex, 21);
      expect(restored.wordType, WordType.folder);
      expect(restored.targetBoardId, 8);
      expect(restored.labelEs, 'Comida');
    });
  });

  test('parses board dimensions and home flag', () {
    final board = AacBoard.fromMap({
      'id': 1,
      'name': 'Core Words',
      'grid_columns': 7,
      'grid_rows': 7,
      'is_home': 1,
    });

    expect(board.slotCount, 49);
    expect(board.isHome, isTrue);
  });

  test('keeps 6x4 boards created before the 7x7 layout', () {
    final board = AacBoard.fromMap({
      'id': 2,
      'name': 'Legacy Core',
      'grid_columns': 6,
      'grid_rows': 4,
      'is_home': 0,
    });

    expect(board.slotCount, 24);
    expect(board.isHome, isFalse);
  });

  test('typed words are transient and never target a board', () {
    final typed = AacButton.typed('hello');

    expect(typed.id, isNull);
    expect(typed.boardId, -1);
    expect(typed.positionIndex, -1);
    expect(typed.labelEn, 'hello');
    expect(typed.labelEs, 'hello');
    expect(typed.labelPt, 'hello');
    expect(typed.speech('en'), 'hello');
    expect(typed.speech('es'), 'hello');
    expect(typed.speech('pt'), 'hello');
    expect(typed.isFolder, isFalse);
  });

  test('folder names are translated and fall back to English', () {
    final translated = AacBoard.fromMap({
      'id': 3,
      'name': 'Food',
      'name_es': 'Comida',
      'name_pt': 'Comida',
      'grid_columns': 4,
      'grid_rows': 2,
      'is_home': 0,
    });
    final legacy = AacBoard.fromMap({
      'id': 4,
      'name': 'Places',
      'grid_columns': 4,
      'grid_rows': 2,
      'is_home': 0,
    });

    expect(translated.localizedName('en'), 'Food');
    expect(translated.localizedName('es'), 'Comida');
    expect(translated.localizedName('pt'), 'Comida');
    expect(legacy.localizedName('es'), 'Places');
    expect(legacy.localizedName('pt'), 'Places');
  });
}
