import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/database/starter_boards.dart';
import 'package:offline_aac/core/models/aac_button.dart';

void main() {
  final boardKeys = starterBoards.map((board) => board.key).toSet();
  final validTypes = WordType.values.map((type) => type.name).toSet();

  test('the home board is the 7x7 reference grid', () {
    final home = starterBoards.firstWhere((board) => board.isHome);
    expect(home.columns, 7);
    expect(home.rows, 7);
    expect(home.buttons.length, home.columns * home.rows);
  });

  test('exactly one starter board is the home board', () {
    expect(starterBoards.where((board) => board.isHome).length, 1);
  });

  test('every starter board fills its slots exactly', () {
    for (final board in starterBoards) {
      expect(
        board.buttons.length,
        board.columns * board.rows,
        reason: '${board.name} declares ${board.columns}x${board.rows}',
      );
    }
  });

  test('folder buttons point at a starter board', () {
    for (final board in starterBoards) {
      for (final button in board.buttons) {
        if (button.type == 'folder') {
          expect(button.folder, isNotNull, reason: '${button.en} has no target');
          expect(boardKeys, contains(button.folder));
        } else {
          expect(button.folder, isNull, reason: '${button.en} is not a folder');
        }
      }
    }
  });

  test('every starter button uses a known word type and a bilingual label', () {
    for (final board in starterBoards) {
      for (final button in board.buttons) {
        expect(validTypes, contains(button.type), reason: button.en);
        expect(button.en.trim(), isNotEmpty);
        expect(button.es.trim(), isNotEmpty);
      }
    }
  });

  test('board dimensions fit the storage constraints', () {
    for (final board in starterBoards) {
      expect(const <int>[4, 6, 7, 8], contains(board.columns));
      expect(board.rows, inInclusiveRange(2, 8));
      expect(board.columns * board.rows, lessThanOrEqualTo(64));
    }
  });
}
