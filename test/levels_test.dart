import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/database/starter_boards.dart';
import 'package:offline_aac/core/theme/aac_metrics.dart';

void main() {
  final home = starterBoards.firstWhere((board) => board.isHome);

  test('a fresh install starts at the smallest level', () {
    expect(kStarterLevel, AacMetrics.firstLevel);
    expect(AacMetrics.forLevel(kStarterLevel).slotCount, 15);
  });

  test('raising a level keeps every existing position reachable', () {
    for (var level = AacMetrics.firstLevel; level < AacMetrics.lastLevel; level++) {
      final current = AacMetrics.forLevel(level).slotCount;
      final next = AacMetrics.forLevel(level + 1).slotCount;
      for (var position = 0; position < current; position++) {
        expect(
          position < next,
          isTrue,
          reason: 'position $position must survive level ${level + 1}',
        );
      }
    }
  });

  test('level 1 is fifteen core words, with no folder to get lost in', () {
    final firstLevel = home.buttons
        .take(AacMetrics.forLevel(1).slotCount)
        .toList();
    expect(firstLevel.length, 15);
    expect(firstLevel.map((button) => button.en), containsAll(<String>[
      'I', 'You', 'My', 'Want', 'Go', 'More', 'Stop',
      'Help', 'Like', 'No', 'Yes', 'Please', 'Look', 'Eat', 'We',
    ]));
    expect(
      firstLevel.where((button) => button.type == 'folder'),
      isEmpty,
      reason: 'a beginner should not face folder navigation first',
    );
  });

  test('every level adds at least one new reachable word', () {
    var previous = 0;
    for (
      var level = AacMetrics.firstLevel;
      level <= AacMetrics.lastLevel;
      level++
    ) {
      final reachable = AacMetrics.forLevel(level).slotCount.clamp(
        0,
        home.buttons.length,
      );
      expect(reachable, greaterThan(previous));
      previous = reachable;
    }
  });

  test('the folder row arrives at level 4 and the quick words at level 5', () {
    final levelFour = home.buttons
        .take(AacMetrics.forLevel(4).slotCount)
        .toList();
    final levelFive = home.buttons
        .take(AacMetrics.forLevel(5).slotCount)
        .toList();
    expect(levelFour.where((button) => button.type == 'folder').length, 7);
    expect(levelFive.length, home.buttons.length);
    expect(levelFive.where((button) => button.type == 'folder').length, 8);
  });
}
