import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/database/starter_boards.dart';
import 'package:offline_aac/core/models/aac_button.dart';

void main() {
  final boardKeys = starterBoards.map((board) => board.key).toSet();
  final validTypes = WordType.values.map((type) => type.name).toSet();

  test('the home board is the 7x8 reference grid', () {
    final home = starterBoards.firstWhere((board) => board.isHome);
    expect(home.columns, 7);
    expect(home.rows, 8);
    expect(home.buttons.length, home.columns * home.rows);
  });

  test('the quick words row keeps the earlier core vocabulary available', () {
    final home = starterBoards.firstWhere((board) => board.isHome);
    final labels = home.buttons.map((button) => button.en).toSet();
    for (final word in <String>[
      'Thank you',
      'Sorry',
      'Bathroom',
      'I need',
      'Different',
      'Feel',
      'Wait',
    ]) {
      expect(labels, contains(word));
    }
  });

  test('the Verbs folder offers a broad, proloquo-style verb vocabulary', () {
    final verbs = starterBoards.firstWhere((board) => board.key == 'actions');
    expect(verbs.columns, 6);
    expect(verbs.rows, 4);
    expect(verbs.buttons.length, 24);
    expect(
      verbs.buttons.every((button) => button.type == 'verb'),
      isTrue,
      reason: 'the Verbs folder must not mix in other word types',
    );
    final labels = verbs.buttons.map((button) => button.en).toSet();
    for (final word in <String>[
      'Open',
      'Close',
      'Give',
      'Take',
      'Put',
      'Listen',
      'Ride',
      'Dance',
      'Cut',
      'Talk',
      'Sing',
      'Hug',
      'Push',
      'Pull',
      'Throw',
      'Catch',
    ]) {
      expect(labels, contains(word));
    }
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

  test('every starter button uses a known word type and a trilingual label', () {
    for (final board in starterBoards) {
      for (final button in board.buttons) {
        expect(validTypes, contains(button.type), reason: button.en);
        expect(button.en.trim(), isNotEmpty);
        expect(button.es.trim(), isNotEmpty);
        expect(button.pt.trim(), isNotEmpty);
      }
    }
  });

  test('every starter board carries Spanish and Portuguese names', () {
    for (final board in starterBoards) {
      expect(board.nameEs.trim(), isNotEmpty, reason: board.key);
      expect(board.namePt.trim(), isNotEmpty, reason: board.key);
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
