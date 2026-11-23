import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    await _tts.awaitSpeakCompletion(true);
    await _tts.setSpeechRate(0.46);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _ready=true;
  }

  Future<void> speak(String text, {required bool spanish}) async {
    if (text.trim().isEmpty) return;
    await init();
    await _tts.stop();
    await _tts.setLanguage(spanish ? 'es-ES' : 'en-US');
    await _tts.speak(text);
  }

  Future<void> stop() async { await _tts.stop(); }
}
