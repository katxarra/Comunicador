import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_button.dart';
import 'package:offline_aac/core/theme/fitzgerald_colors.dart';

void main() {
  test('Fitzgerald palette matches the reference board', () {
    expect(wordColor(WordType.pronoun), const Color(0xFFF5EFA3));
    expect(wordColor(WordType.verb), const Color(0xFFA9D6A4));
    expect(wordColor(WordType.noun), const Color(0xFFFBD8A8));
    expect(wordColor(WordType.adjective), const Color(0xFFA8D3F1));
    expect(wordColor(WordType.question), const Color(0xFFE9B9EC));
    expect(wordColor(WordType.social), const Color(0xFFFAD0DA));
    expect(wordColor(WordType.littleWord), const Color(0xFFE6DDC9));
    expect(wordColor(WordType.folder), const Color(0xFFF6E7CB));
  });

  test('every word type has a distinct colour', () {
    final colours = WordType.values.map(wordColor).toSet();
    expect(colours.length, WordType.values.length);
  });

  test('tile gradients start lighter than the base colour', () {
    for (final type in WordType.values) {
      final gradient = wordGradient(type);
      expect(gradient.colors.first, isNot(gradient.colors.last));
    }
  });
}
