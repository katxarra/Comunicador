import 'package:flutter/material.dart';

import '../models/aac_button.dart';

/// Part-of-speech colours. Pastel fills, near-black labels, every pairing at or
/// above 4.5:1. Replaces the Fitzgerald scheme, which was too saturated to read
/// as a modern AAC board.
class AacPalette {
  AacPalette._();

  static const Color page = Color(0xFFF7F7F5);
  static const Color chrome = Color(0xFFEDEDEA);
  static const Color sentenceBar = Color(0xFFFFFFFF);
  static const Color divider = Color(0xFFDCDCD8);
  static const Color label = Color(0xFF1A1A1A);
  static const Color labelMuted = Color(0xFF5C5C58);
  static const Color speak = Color(0xFF2E7D4F);
  static const Color stop = Color(0xFFB3261E);

  /// Mid grey, deliberately darker than any word colour, so a folder reads as
  /// "this leads somewhere" without a second colour language. It carries white
  /// labels: near-black on this grey would only reach 3.3:1.
  static const Color folder = Color(0xFF6E6E68);
  static const Color folderLabel = Color(0xFFFFFFFF);

  static const Color pronoun = Color(0xFFFFF6C9);
  static const Color verb = Color(0xFFDCF2DC);
  static const Color noun = Color(0xFFDCEAF7);
  static const Color adjective = Color(0xFFFCE6D2);
  static const Color social = Color(0xFFFADEE4);
  static const Color question = Color(0xFFE8E1F5);
  static const Color littleWord = Color(0xFFEDEDE7);

  static const Color pressOverlay = Color(0x14000000);
  static const Color editFill = Color(0xFFE4E4E0);

  /// Fill for a stored `word_type`. Folders win over their own type.
  static Color forType(String type, {bool isFolder = false}) {
    if (isFolder) return folder;
    return switch (type) {
      'pronoun' => pronoun,
      'verb' => verb,
      'noun' => noun,
      'adjective' => adjective,
      'social' => social,
      'question' => question,
      'littleWord' => littleWord,
      _ => noun,
    };
  }

  static Color labelForType(String type, {bool isFolder = false}) =>
      isFolder ? folderLabel : label;

  /// Typed convenience used by the models and widgets.
  static Color forWord(WordType type) =>
      forType(type.name, isFolder: type == WordType.folder);

  static Color labelForWord(WordType type) =>
      labelForType(type.name, isFolder: type == WordType.folder);
}

/// Fill for a [WordType].
Color wordColor(WordType type) => AacPalette.forWord(type);

/// Ink that stays readable on [wordColor] for the same [WordType].
Color wordLabelColor(WordType type) => AacPalette.labelForWord(type);

/// WCAG relative contrast between two opaque colours (1.0 – 21.0).
double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}
