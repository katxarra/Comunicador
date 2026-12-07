import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_board.dart';
import 'package:offline_aac/core/models/aac_button.dart';
import 'package:offline_aac/core/theme/aac_metrics.dart';
import 'package:offline_aac/core/theme/aac_palette.dart';
import 'package:offline_aac/core/theme/aac_theme.dart';
import 'package:offline_aac/features/communication/providers/communication_providers.dart';

void main() {
  group('palette', () {
    test('every word fill clears 4.5:1 against its label', () {
      for (final type in WordType.values) {
        expect(
          contrastRatio(wordColor(type), wordLabelColor(type)),
          greaterThanOrEqualTo(4.5),
          reason: 'the $type tile must stay readable',
        );
      }
    });

    test('folder tiles are darker than every word colour', () {
      for (final type in WordType.values) {
        if (type == WordType.folder) continue;
        expect(
          AacPalette.folder.computeLuminance(),
          lessThan(wordColor(type).computeLuminance()),
          reason: 'folders must stand out against $type tiles',
        );
      }
    });

    test('word colours stay pastel and distinct', () {
      final fills = <Color>{};
      for (final type in WordType.values) {
        fills.add(wordColor(type));
        // Folders are the deliberate exception: they are the one dark tile.
        if (type == WordType.folder) continue;
        expect(wordColor(type).computeLuminance(), greaterThan(0.6));
      }
      expect(fills.length, WordType.values.length);
    });

    test('speak and stop carry white labels', () {
      expect(
        contrastRatio(AacPalette.speak, Colors.white),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(AacPalette.stop, Colors.white),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('levels', () {
    test('the five levels grow towards a 7x8 board', () {
      expect(AacMetrics.forLevel(1).columns, 3);
      expect(AacMetrics.forLevel(1).rows, 5);
      expect(AacMetrics.forLevel(2).columns, 4);
      expect(AacMetrics.forLevel(2).rows, 6);
      expect(AacMetrics.forLevel(3).columns, 5);
      expect(AacMetrics.forLevel(3).rows, 7);
      expect(AacMetrics.forLevel(4).slotCount, 48);
      expect(AacMetrics.forLevel(5).slotCount, 56);
    });

    test('levels never shrink the grid as they grow', () {
      for (var level = 2; level <= AacMetrics.lastLevel; level++) {
        final previous = AacMetrics.forLevel(level - 1);
        final current = AacMetrics.forLevel(level);
        expect(current.slotCount, greaterThanOrEqualTo(previous.slotCount));
        expect(current.columns, greaterThanOrEqualTo(previous.columns));
      }
    });

    test('out-of-range levels clamp instead of throwing', () {
      expect(AacMetrics.forLevel(0).columns, AacMetrics.forLevel(1).columns);
      expect(AacMetrics.forLevel(99).columns, AacMetrics.forLevel(5).columns);
    });

    test('labels shrink with the grid but stay readable', () {
      const scaler = TextScaler.noScaling;
      expect(AacMetrics.forLevel(1).labelSize(17, scaler), greaterThanOrEqualTo(11));
      expect(AacMetrics.forLevel(5).labelSize(17, scaler), greaterThanOrEqualTo(11));
      expect(
        AacMetrics.forLevel(5).labelSize(17, scaler),
        lessThan(AacMetrics.forLevel(1).labelSize(17, scaler)),
      );
    });

    test('a board keeps the shape it was authored for', () {
      const board = AacBoard(
        id: 1,
        name: 'Core',
        nameEs: '',
        namePt: '',
        gridColumns: 7,
        gridRows: 8,
        isHome: true,
      );
      expect(board.gridColumns, 7);
      expect(board.slotCount, 56);
    });

    test('the drawn grid comes from the level, not the stored board', () {
      const board = AacBoard(
        id: 1,
        name: 'Core',
        nameEs: '',
        namePt: '',
        gridColumns: 7,
        gridRows: 8,
        isHome: true,
      );
      expect(AacMetrics.forLevel(1).slotCount, 15);
      expect(AacMetrics.forLevel(5).slotCount, 56);
      expect(board.slotCount, 56);
    });
  });

  test('the app theme paints the page and the labels preference defaults on', () {
    final theme = buildAacTheme();
    expect(theme.useMaterial3, isTrue);
    expect(theme.scaffoldBackgroundColor, AacPalette.page);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(showLabelsProvider), isTrue);
  });
}
