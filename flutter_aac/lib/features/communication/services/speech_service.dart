import 'package:flutter_tts/flutter_tts.dart';

class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  String? _preparedLocale;

  Future<void> _init() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }

  Future<void> _prepareOfflineVoice(String language) async {
    await _init();
    final requestedLocale = language == 'es' ? 'es-ES' : 'en-US';
    if (_preparedLocale == requestedLocale) return;

    await _tts.setLanguage(requestedLocale);
    final dynamic availableVoices = await _tts.getVoices;
    if (availableVoices is! List) {
      throw StateError('Android did not return its installed speech voices.');
    }

    final candidates = availableVoices.whereType<Map>().where((voice) {
      final locale = voice['locale']?.toString().replaceAll('_', '-').toLowerCase();
      return locale == requestedLocale.toLowerCase();
    }).toList();

    final localVoices = candidates.where((voice) => voice['network_required'] == false).toList();
    if (localVoices.isEmpty) {
      final languageName = language == 'es' ? 'Spanish (Spain)' : 'English (United States)';
      throw StateError(
        'No offline $languageName voice is installed. Download it in Android '
        'Settings → Text-to-speech output, then reopen the communicator.',
      );
    }

    localVoices.sort((a, b) {
      final latencyA = a['latency'] is num ? (a['latency'] as num).toInt() : 999;
      final latencyB = b['latency'] is num ? (b['latency'] as num).toInt() : 999;
      return latencyA.compareTo(latencyB);
    });

    final selected = localVoices.first;
    final name = selected['name']?.toString();
    final locale = selected['locale']?.toString().replaceAll('_', '-');
    if (name == null || locale == null) {
      throw StateError('The installed offline TTS voice has incomplete metadata.');
    }
    await _tts.setVoice({'name': name, 'locale': locale});
    _preparedLocale = requestedLocale;
  }

  Future<void> speakSequence(
    List<String> words,
    String language,
    void Function(int) onWord,
  ) async {
    if (words.isEmpty) return;
    await _prepareOfflineVoice(language);
    await _tts.stop();
    for (var index = 0; index < words.length; index++) {
      onWord(index);
      await _tts.speak(words[index]);
    }
    onWord(-1);
  }

  Future<void> stop() => _tts.stop();
}
