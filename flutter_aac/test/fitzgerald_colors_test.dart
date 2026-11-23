import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_aac/core/models/aac_button.dart';
import 'package:offline_aac/core/theme/fitzgerald_colors.dart';

void main() {
  test('kids Fitzgerald colours match the requested accessible palette', () {
    expect(wordColor(WordType.pronoun, adult: false), const Color(0xFFFFF59D));
    expect(wordColor(WordType.verb, adult: false), const Color(0xFFA5D6A7));
    expect(wordColor(WordType.noun, adult: false), const Color(0xFFFFCC80));
    expect(wordColor(WordType.adjective, adult: false), const Color(0xFF90CAF9));
    expect(wordColor(WordType.social, adult: false), const Color(0xFFF48FB1));
  });
}
