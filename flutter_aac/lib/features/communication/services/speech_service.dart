import 'package:flutter_tts/flutter_tts.dart';
class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  Future<void> _init() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }
  Future<void> speakSequence(List<String> words, String language, void Function(int) onWord) async {
    await _init();
    await _tts.stop();
    await _tts.setLanguage(language == 'es' ? 'es-ES' : 'en-US');
    for (var i = 0; i < words.length; i++) {
      onWord(i);
      await _tts.speak(words[i]);
    }
    onWord(-1);
  }
}
