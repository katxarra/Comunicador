import 'package:flutter_tts/flutter_tts.dart';

class _PhraseRange {
  const _PhraseRange(this.start, this.end, this.index);
  final int start;
  final int end;
  final int index;
}

/// One installed Android voice, as offered to the caregiver.
class TtsVoice {
  const TtsVoice({
    required this.name,
    required this.locale,
    required this.isNetwork,
    required this.quality,
  });

  final String name;
  final String locale;
  final bool isNetwork;
  final String quality;

  String get label => '$name ($locale)';

  Map<String, Object?> toJson() => {
        'name': name,
        'locale': locale,
      };
}

class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _warmedUp = false;
  String? _preparedLocale;
  double _rate = 0.45;
  double _volume = 1.0;
  double _pitch = 1.0;

  /// Voice the caregiver pinned in Settings, if any. `null` means "let the app
  /// pick the best installed offline voice for the language".
  TtsVoice? _pinnedVoice;

  /// Incremented for every utterance that starts or is cancelled.
  ///
  /// A stopped utterance still resolves its `speak` future later; without a
  /// generation check its `finally` block would clear the highlight of the
  /// sentence the user has *since* started, leaving the new phrase unlit.
  int _generation = 0;

  /// Current speech speed, 0.2 (very slow) to 0.8 (fast). 0.45 is the default
  /// and sounds slightly slower than Android's normal rate.
  double get rate => _rate;

  /// Output volume, 0.2 (quiet room) to 1.0 (noisy classroom).
  double get volume => _volume;

  /// Voice pitch, 0.6 (deeper) to 1.6 (lighter). Many caregivers tune this so the
  /// voice sounds closer to the person using the board.
  double get pitch => _pitch;

  /// The pinned voice, or null when the app chooses automatically.
  TtsVoice? get pinnedVoice => _pinnedVoice;

  /// Engine setup that speech cannot work without.
  ///
  /// Nothing optional belongs here: an optional call that throws would leave
  /// [_initialized] false, and every later utterance would fail too. Audio focus
  /// is already requested per utterance by the plugin
  /// (`AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK`), so music ducks under the voice
  /// without the app asking for anything extra.
  Future<void> _init() async {
    if (_initialized) return;
    await _tts.setSpeechRate(_rate);
    await _tts.setPitch(_pitch);
    await _tts.setVolume(_volume);
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }

  /// Binds the engine and selects the offline voice before the first tap.
  ///
  /// Without this the first Speak of every session pays engine binding plus
  /// voice enumeration, which is exactly the moment a new user is waiting for
  /// an answer. Failures are swallowed: a warm-up that cannot find a voice must
  /// not break start-up, and the first real Speak raises the readable error.
  Future<void> warmUp(String language) async {
    if (_warmedUp && _preparedLocale != null) return;
    try {
      await _prepareOfflineVoice(language);
      _warmedUp = true;
    } catch (_) {
      // Ignored on purpose: see the doc comment.
    }
  }

  /// Changes the speed of every later utterance. Called from Settings and from
  /// the persisted preferences on start-up.
  Future<void> setRate(double rate) async {
    _rate = rate.clamp(0.2, 0.8).toDouble();
    await _init();
    await _tts.setSpeechRate(_rate);
  }

  /// Changes the output volume of every later utterance. A quiet-room value is
  /// as important for AAC as speed: the board is used in classrooms and at home.
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.2, 1.0).toDouble();
    await _init();
    await _tts.setVolume(_volume);
  }

  /// Changes the voice pitch of every later utterance.
  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.6, 1.6).toDouble();
    await _init();
    await _tts.setPitch(_pitch);
  }

  /// Installed voices for [language], offline ones first and the closest locale
  /// first, so the list reads like a shortlist rather than a dump.
  Future<List<TtsVoice>> voicesFor(String language) async {
    await _init();
    final preferences = _localePreferences[language] ?? const ['en-US'];
    final languageCode = preferences
        .first
        .split('-')
        .first
        .toLowerCase();
    final dynamic raw = await _tts.getVoices;
    if (raw is! List) return const <TtsVoice>[];

    final voices = raw
        .whereType<Map>()
        .map(
          (voice) => TtsVoice(
            name: voice['name']?.toString() ?? '',
            locale: (voice['locale']?.toString() ?? '').replaceAll('_', '-'),
            isNetwork: voice['network_required'] == true,
            quality: voice['quality']?.toString() ?? 'unknown',
          ),
        )
        .where(
          (voice) =>
              voice.name.isNotEmpty &&
              voice.locale.toLowerCase().startsWith('$languageCode-'),
        )
        .toList();

    voices.sort((a, b) {
      if (a.isNetwork != b.isNetwork) return a.isNetwork ? 1 : -1;
      final rankA = preferences.indexWhere(
        (preference) =>
            preference.toLowerCase() == a.locale.toLowerCase(),
      );
      final rankB = preferences.indexWhere(
        (preference) =>
            preference.toLowerCase() == b.locale.toLowerCase(),
      );
      final normalisedA = rankA < 0 ? preferences.length : rankA;
      final normalisedB = rankB < 0 ? preferences.length : rankB;
      if (normalisedA != normalisedB) {
        return normalisedA.compareTo(normalisedB);
      }
      return a.name.compareTo(b.name);
    });
    return voices;
  }

  /// Pins an installed voice. Passing null returns to automatic selection.
  Future<void> selectVoice(TtsVoice? voice) async {
    await _init();
    _pinnedVoice = voice;
    _preparedLocale = null;
    if (voice == null) return;
    await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    _preparedLocale = voice.locale;
  }

  /// Speaks a short sample so the caregiver can judge the speed and confirm
  /// that the offline voice for the selected language is installed.
  Future<void> speakTest(String language) async {
    await _prepareOfflineVoice(language);
    await _tts.stop();
    await _tts.speak(
      switch (language) {
        'es' => 'Hola. Así suena mi voz cuando hablo contigo.',
        'pt' => 'Olá. É assim que a minha voz soa quando falo com você.',
        _ => 'Hello. This is how my voice sounds when I talk with you.',
      },
    );
  }

  /// Preferred Android locales per UI language. The first installed offline
  /// voice from this list wins, so a Portuguese tablet with only pt-PT still
  /// speaks instead of failing.
  static const Map<String, List<String>> _localePreferences = {
    'en': ['en-US', 'en-GB'],
    'es': ['es-ES', 'es-MX'],
    'pt': ['pt-BR', 'pt-PT'],
  };

  static String _languageName(String language) => switch (language) {
        'es' => 'Spanish (Spain)',
        'pt' => 'Portuguese (Brazil)',
        _ => 'English (United States)',
      };

  Future<void> _prepareOfflineVoice(String language) async {
    await _init();
    // A pinned voice wins over the automatic choice: the caregiver picked it on
    // this tablet, so it must not be silently replaced by a "better" one.
    final pinned = _pinnedVoice;
    if (pinned != null) {
      if (_preparedLocale != pinned.locale) {
        await _tts.setVoice({'name': pinned.name, 'locale': pinned.locale});
        _preparedLocale = pinned.locale;
      }
      return;
    }
    final preferences = _localePreferences[language] ?? const ['en-US'];
    final requestedLocale = preferences.first;
    if (_preparedLocale == requestedLocale) return;

    final requestedLocales = preferences
        .map((preference) => preference.toLowerCase())
        .toList();
    final languageCode = requestedLocales.first.split('-').first;

    await _tts.setLanguage(requestedLocale);
    final dynamic availableVoices = await _tts.getVoices;
    if (availableVoices is! List) {
      throw StateError('Android did not return its installed speech voices.');
    }

    /// Lower is better. Exact regional matches win, then any voice of the same
    /// language (a tablet with only es-AR or en-IN must still speak Spanish or
    /// English), and anything else is rejected.
    int rank(Map voice) {
      final locale = (voice['locale']?.toString() ?? '')
          .replaceAll('_', '-')
          .toLowerCase();
      final exact = requestedLocales.indexOf(locale);
      if (exact >= 0) return exact;
      if (locale.startsWith('$languageCode-')) return requestedLocales.length;
      return requestedLocales.length + 1;
    }

    final candidates = availableVoices
        .whereType<Map>()
        // Some engines omit `network_required` entirely. Treating a missing flag
        // as "needs the network" used to hide every installed voice on those
        // devices, which left the board silent with no explanation.
        .where((voice) => voice['network_required'] != true)
        .where((voice) => rank(voice) <= requestedLocales.length)
        .toList();

    if (candidates.isEmpty) {
      throw StateError(
        'No offline ${_languageName(language)} voice is installed. Download it '
        'in Android Settings → Text-to-speech output, then reopen the '
        'communicator.',
      );
    }

    candidates.sort((a, b) {
      final rankComparison = rank(a).compareTo(rank(b));
      if (rankComparison != 0) return rankComparison;
      final latencyA = a['latency'] is num ? (a['latency'] as num).toInt() : 999;
      final latencyB = b['latency'] is num ? (b['latency'] as num).toInt() : 999;
      return latencyA.compareTo(latencyB);
    });

    final selected = candidates.first;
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

    final generation = ++_generation;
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
    //
    // Every callback checks the generation: a callback from a sentence the user
    // already cancelled must not light up (or clear) the current one.
    _tts.setProgressHandler((String text, int startOffset, int endOffset, String word) {
      if (generation != _generation) return;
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
      if (generation == _generation) onWord(-1);
    }
  }

  Future<void> stop() async {
    // Cancel the in-flight utterance first: its own `finally` then sees a stale
    // generation and leaves the highlight of the next sentence alone.
    _generation++;
    await _tts.stop();
  }
}
