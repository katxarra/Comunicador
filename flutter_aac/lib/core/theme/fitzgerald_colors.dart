import 'package:flutter/material.dart';

import '../models/aac_button.dart';

/// Fitzgerald Key pastels used by the reference board.
///
/// The palette is fixed to the light theme: pronouns yellow, verbs green,
/// descriptors blue, questions purple, social words pink, little words beige,
/// nouns orange and folders cream.
abstract final class AacPalette {
  static const Color page = Color(0xFFFFFFFF);
  static const Color hudBorder = Color(0xFFDFE4E8);
  static const Color tileBorder = Color(0xFFC9D2D8);
  static const Color label = Color(0xFF3B444B);

  static const Color pronoun = Color(0xFFF5EFA3);
  static const Color verb = Color(0xFFA9D6A4);
  static const Color noun = Color(0xFFFBD8A8);
  static const Color adjective = Color(0xFFA8D3F1);
  static const Color question = Color(0xFFE9B9EC);
  static const Color social = Color(0xFFFAD0DA);
  static const Color littleWord = Color(0xFFE6DDC9);
  static const Color folder = Color(0xFFF6E7CB);

  // HUD action colours, taken from the reference bar.
  static const Color home = Color(0xFFBFE3C0);
  static const Color speak = Color(0xFF4A90D9);
  static const Color back = Color(0xFF6B7A85);
  static const Color clear = Color(0xFFE86A6A);
  static const Color history = Color(0xFFC86BB0);
  static const Color type = Color(0xFF6FA8DC);
  static const Color neutral = Color(0xFFE4E8EB);
}

Color wordColor(WordType type) => switch (type) {
      WordType.pronoun => AacPalette.pronoun,
      WordType.verb => AacPalette.verb,
      WordType.noun => AacPalette.noun,
      WordType.adjective => AacPalette.adjective,
      WordType.question => AacPalette.question,
      WordType.social => AacPalette.social,
      WordType.littleWord => AacPalette.littleWord,
      WordType.folder => AacPalette.folder,
    };

/// Subtle top-to-bottom gradient used by grid tiles, mirroring the reference.
LinearGradient wordGradient(WordType type) {
  final base = wordColor(type);
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      Color.lerp(base, Colors.white, 0.45)!,
      base,
    ],
  );
}
