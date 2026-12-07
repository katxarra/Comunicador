import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_button.dart';
import 'package:offline_aac/core/theme/aac_metrics.dart';
import 'package:offline_aac/core/widgets/aac_tile.dart';

Future<void> _pumpTile(
  WidgetTester tester, {
  required String label,
  WordType type = WordType.verb,
  bool isFolder = false,
  double size = 86,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: size,
            height: size,
            child: AacTile(
              metrics: AacMetrics.forLevel(5),
              label: label,
              wordType: type,
              isFolder: isFolder,
              symbol: const Icon(Icons.circle),
              onTap: () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('fitLabelSize', () {
    test('never goes below the floor, whatever the box', () {
      expect(
        fitLabelSize('Necesito', 52, 40, 15),
        greaterThanOrEqualTo(kMinTileLabelSize),
      );
      expect(
        fitLabelSize('Personas', 18, 12, 22),
        greaterThanOrEqualTo(kMinTileLabelSize),
      );
    });

    test('keeps the base size when the word already fits', () {
      expect(fitLabelSize('Voy', 200, 60, 15), 15);
    });

    test('steps down for a word that does not fit at the base size', () {
      final fits = fitLabelSize('Necesito', 60, 24, 17);
      expect(fits, lessThan(17));
      expect(fits, greaterThanOrEqualTo(kMinTileLabelSize));
    });

    test('degenerate boxes and empty labels return the floor', () {
      expect(fitLabelSize('', 100, 40, 15), kMinTileLabelSize);
      expect(fitLabelSize('Necesito', 0, 40, 15), kMinTileLabelSize);
      expect(fitLabelSize('Necesito', 100, 0, 15), kMinTileLabelSize);
    });
  });

  testWidgets('a long label is shrunk to fit, never truncated', (tester) async {
    await _pumpTile(tester, label: 'Necesito');

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text('Necesito'));
    // Truncation is what turned "Quiero" into "Quie" on device.
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(text.maxLines, 2);
    expect(text.softWrap, isTrue);
    // The legibility floor: never smaller than 10 px whatever the tile size.
    expect(text.style!.fontSize, greaterThanOrEqualTo(kMinTileLabelSize));
  });

  testWidgets('a small phone tile keeps the label floor', (tester) async {
    await _pumpTile(tester, label: 'Necesito', size: 56);

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text('Necesito'));
    expect(text.style!.fontSize, greaterThanOrEqualTo(kMinTileLabelSize));
    // No FittedBox: it cannot hold a floor, so it must not be in the tile.
    expect(find.byType(FittedBox), findsNothing);
  });

  testWidgets('a short label renders whole on the largest tiles', (tester) async {
    await _pumpTile(tester, label: 'Voy', size: 60);

    expect(tester.takeException(), isNull);
    expect(find.text('Voy'), findsOneWidget);
  });

  testWidgets('a folder tile keeps its chevron marker', (tester) async {
    await _pumpTile(
      tester,
      label: 'Comida',
      type: WordType.folder,
      isFolder: true,
    );

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('an empty slot draws no text at all', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 80,
              height: 80,
              child: AacTile(
                metrics: AacMetrics.forLevel(5),
                isEmpty: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(Text), findsNothing);
  });
}
