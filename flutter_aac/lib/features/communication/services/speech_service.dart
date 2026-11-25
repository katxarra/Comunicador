import 'package:flutter_tts/flutter_tts.dart';

class _PhraseRange {
  const _PhraseRange(this.start, this.end, this.index);
  final int start;
  final int end;
  final int index;
}

class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  String? _preparedLocale;
  double _rate = 0.45;

  /// Current speech speed, 0.2 (very slow) to 0.8 (fast). 0.45 is the default
  /// and sounds slightly slower than Android's normal rate.
  double get rate => _rate;

  Future<void> _init() async {
    if (_initialized) return;
    await _tts.setSpeechRate(_rate);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }

  /// Changes the speed of every later utterance. Called from Settings and from
  /// the persisted preferences on start-up.
  Future<void> setRate(double rate) async {
    _rate = rate.clamp(0.2, 0.8).toDouble();
    await _init();
    await _tts.setSpeechRate(_rate);
  }

  /// Speaks a short sample so the caregiver can judge the speed and confirm
  /// that the offline voice for the selected language is installed.
  Future<void> speakTest(String language) async {
    await _prepareOfflineVoice(language);
    await _tts.stop();
    await _tts.speak(
      language == 'es'
          ? 'Hola. Así suena mi voz cuando hablo contigo.'
          : 'Hello. This is how my voice sounds when I talk with you.',
    );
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
    final cleanedWords = words.map((word) => word.trim()).where((word) => word.isNotEmpty).toList();
    if (cleanedWords.isEmpty) return;

    await _prepareOfflineVoice(language);
    await _tts.stop();

    final sentence = cleanedWords.join(' ');
    final ranges = <_PhraseRange>[];
    var cursor = 0;
    for (var index = 0; index < cleanedWords.length; index++) {
      final word = cleanedWords[index];
      ranges.add(_PhraseRange(cursor, cursor + word.length, index));
      cursor += word.length + 1;
    }

    // Speak one natural sentence. Android's range callbacks let the UI highlight
    // the AAC button phrase corresponding to the spoken word without pauses
    // between separate TTS requests. On older Android releases, progress marks
    // may not be available; the whole sentence still speaks normally.
    _tts.setProgressHandler((String text, int startOffset, int endOffset, String word) {
      for (final range in ranges) {
        if (startOffset < range.end && endOffset > range.start) {
          onWord(range.index);
          return;
        }
      }
    });

    onWord(0);
    try {
      await _tts.speak(sentence);
    } finally {
      onWord(-1);
    }
  }

  Future<void> stop() => _tts.stop();
}
