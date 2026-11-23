import 'package:flutter/material.dart';
import '../models/aac_button.dart';

Color wordColor(WordType type, {required bool adult}) {
  if (adult) {
    return switch (type) {
      WordType.pronoun => const Color(0xFFF4E8A5),
      WordType.verb => const Color(0xFFB6D8B8),
      WordType.noun => const Color(0xFFFFD6A3),
      WordType.adjective => const Color(0xFFB5D5F4),
      WordType.social => const Color(0xFFF1B7C7),
      WordType.folder => const Color(0xFFD6DCE5),
    };
  }
  return switch (type) {
    WordType.pronoun => const Color(0xFFFFF59D),
    WordType.verb => const Color(0xFFA5D6A7),
    WordType.noun => const Color(0xFFFFCC80),
    WordType.adjective => const Color(0xFF90CAF9),
    WordType.social => const Color(0xFFF48FB1),
    WordType.folder => const Color(0xFFE4D7A8),
  };
}
