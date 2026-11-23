import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:piper_phonemize/piper_phonemize.dart' as piper;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  static const _englishAsset =
      'assets/tts/vits-piper-en_US-joe-medium-int8/en_US-joe-medium.int8.onnx';
  static const _englishTokens =
      'assets/tts/vits-piper-en_US-joe-medium-int8/tokens.txt';
  static const _spanishAsset =
      'assets/tts/vits-piper-es_ES-davefx-medium-int8/es_ES-davefx-medium.int8.onnx';
  static const _spanishTokens =
      'assets/tts/vits-piper-es_ES-davefx-medium-int8/tokens.txt';

  final AudioPlayer _player = AudioPlayer();
  final Map<int, Completer<Map<String, Object?>>> _pending = {};
  ReceivePort? _workerMessages;
  Isolate? _worker;
  SendPort? _workerSendPort;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<void>? _completionSubscription;
  Completer<void>? _playbackFinished;
  File? _activeWavFile;
  void Function(int)? _activeWordCallback;
  Future<void>? _initializing;
  Completer<void>? _workerReady;
  bool _phonemizerReady = false;
  int _requestId = 0;
  int _activeRequest = 0;

  Future<void> _ensureInitialized() {
    return _initializing ??= _initialize();
  }

  Future<void> _initialize() async {
    // Voice assets are shipped inside the APK. Copy them once to app-private
    // storage because sherpa-onnx opens model files by filesystem path.
    final supportDirectory = await getApplicationSupportDirectory();
    final modelRoot = Directory(p.join(supportDirectory.path, 'offline_voices'));
    await modelRoot.create(recursive: true);

    final paths = <String, String>{
      'enModel': await _copyAsset(_englishAsset, modelRoot),
      'enTokens': await _copyAsset(_englishTokens, modelRoot),
      'esModel': await _copyAsset(_spanishAsset, modelRoot),
      'esTokens': await _copyAsset(_spanishTokens, modelRoot),
    };

    // Piper phonemization is local and bundled with the app; it does not call
    // Android Text-to-Speech or any network service.
    await piper.initBindingsAsync();
    final espeakData = await piper.extractEspeakNgData();
    final phonemizerStatus = piper.PiperPhonemize.initialize(espeakData);
    if (phonemizerStatus < 0) {
      throw StateError('The bundled offline speech phonemizer could not start.');
    }
    _phonemizerReady = true;

    _workerMessages = ReceivePort();
    _workerReady = Completer<void>();
    _workerMessages!.listen(_handleWorkerMessage);
    _worker = await Isolate.spawn(
      _speechWorkerMain,
      <String, Object>{
        'replyPort': _workerMessages!.sendPort,
        ...paths,
      },
      debugName: 'aac-offline-speech',
    );

    // ReceivePort is single-subscription; the shared handler completes this
    // readiness future when the worker announces its command port.
    await _workerReady!.future.timeout(const Duration(seconds: 30));
  }

  Future<String> _copyAsset(String assetPath, Directory root) async {
    final relativePath = assetPath.replaceFirst('assets/tts/', '');
    final target = File(p.join(root.path, relativePath));
    if (await target.exists() && await target.length() > 0) return target.path;

    final data = await rootBundle.load(assetPath);
    await target.parent.create(recursive: true);
    await target.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return target.path;
  }

  void _handleWorkerMessage(dynamic message) {
    if (message is SendPort) {
      _workerSendPort = message;
      if (_workerReady != null && !_workerReady!.isCompleted) {
        _workerReady!.complete();
      }
      return;
    }
    if (message is! Map) return;
    final id = message['id'];
    if (id is! int) return;
    final completer = _pending.remove(id);
    if (completer == null || completer.isCompleted) return;
    completer.complete(Map<String, Object?>.from(message));
  }

  Future<void> speakSequence(
    List<String> words,
    String language,
    void Function(int) onWord,
  ) async {
    final cleanedWords = words
        .map((word) => word.trim())
        .where((word) => word.isNotEmpty)
        .toList();
    if (cleanedWords.isEmpty) return;

    await stop();
    await _ensureInitialized();
    if (!_phonemizerReady || _workerSendPort == null) {
      throw StateError('The built-in offline voices are not ready.');
    }

    final isSpanish = language == 'es';
    final sentence = cleanedWords.join(' ');
    final phonemes = piper.PiperPhonemize.phonemize(
      sentence,
      voice: isSpanish ? 'es' : 'en-us',
    ).where((sentence) => sentence.isNotEmpty).toList();
    if (phonemes.isEmpty) {
      throw StateError('The selected offline voice could not process this phrase.');
    }

    final id = ++_requestId;
    _activeRequest = id;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    _workerSendPort!.send(<String, Object>{
      'id': id,
      'language': isSpanish ? 'es' : 'en',
      'phonemes': phonemes,
    });

    final result = await completer.future;
    if (_activeRequest != id) return;
    if (result['error'] case final String error) {
      throw StateError(error);
    }

    final transferred = result['audio'];
    final sampleRate = result['sampleRate'];
    if (transferred is! TransferableTypedData || sampleRate is! int) {
      throw StateError('The built-in voice returned invalid audio data.');
    }

    final samples = transferred.materialize().asFloat32List();
    if (samples.isEmpty) {
      throw StateError('The built-in voice did not generate any audio.');
    }

    final wav = _encodeWav(samples, sampleRate);
    final tempDirectory = await getTemporaryDirectory();
    final wavFile = File(p.join(tempDirectory.path, 'aac_speech_$id.wav'));
    _activeWavFile = wavFile;
    await wavFile.writeAsBytes(wav, flush: true);

    final durationMs = samples.length * 1000 ~/ sampleRate;
    final weights = cleanedWords.map((word) => word.length.clamp(1, 30).toInt()).toList();
    final totalWeight = weights.fold<int>(0, (sum, value) => sum + value);
    var lastHighlighted = -1;

    await _positionSubscription?.cancel();
    _positionSubscription = _player.onPositionChanged.listen((position) {
      if (_activeRequest != id) return;
      final progress = (position.inMilliseconds / durationMs).clamp(0.0, 0.999);
      var target = progress * totalWeight;
      var index = 0;
      while (index < weights.length - 1 && target >= weights[index]) {
        target -= weights[index];
        index++;
      }
      if (index != lastHighlighted) {
        lastHighlighted = index;
        onWord(index);
      }
    });

    final completed = Completer<void>();
    await _completionSubscription?.cancel();
    _completionSubscription = _player.onPlayerComplete.listen((_) {
      if (!completed.isCompleted) completed.complete();
    });

    _playbackFinished = completed;
    _activeWordCallback = onWord;
    onWord(0);
    try {
      await _player.play(DeviceFileSource(wavFile.path));
      await completed.future;
    } finally {
      if (_activeRequest == id) onWord(-1);
      _activeWordCallback = null;
      if (identical(_activeWavFile, wavFile)) _activeWavFile = null;
      if (identical(_playbackFinished, completed)) _playbackFinished = null;
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      await _completionSubscription?.cancel();
      _completionSubscription = null;
      if (await wavFile.exists()) await wavFile.delete();
    }
  }

  Future<void> stop() async {
    _activeRequest = ++_requestId;
    _activeWordCallback?.call(-1);
    _activeWordCallback = null;
    if (_playbackFinished != null && !_playbackFinished!.isCompleted) {
      _playbackFinished!.complete();
    }
    await _player.stop();
    final oldWav = _activeWavFile;
    _activeWavFile = null;
    if (oldWav != null && await oldWav.exists()) await oldWav.delete();
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    await _completionSubscription?.cancel();
    _completionSubscription = null;
  }

  Future<void> dispose() async {
    await stop();
    _workerSendPort?.send(<String, Object>{'dispose': true});
    _worker?.kill(priority: Isolate.immediate);
    _workerMessages?.close();
    await _player.dispose();
  }
}

Uint8List _encodeWav(Float32List samples, int sampleRate) {
  final pcmBytes = samples.length * 2;
  final data = ByteData(44 + pcmBytes);
  void writeAscii(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  data.setUint32(4, 36 + pcmBytes, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  data.setUint32(40, pcmBytes, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final sample = samples[i].clamp(-1.0, 1.0);
    final pcm = (sample < 0 ? sample * 32768 : sample * 32767).round();
    data.setInt16(44 + i * 2, pcm, Endian.little);
  }
  return data.buffer.asUint8List();
}

void _speechWorkerMain(Map<String, Object> args) {
  unawaited(_runSpeechWorker(args));
}

Future<void> _runSpeechWorker(Map<String, Object> args) async {
  final replyPort = args['replyPort'] as SendPort;
  await sherpa.initBindingsAsync();

  final commandPort = ReceivePort();
  replyPort.send(commandPort.sendPort);
  final engines = <String, sherpa.OfflineTts>{};

  await for (final message in commandPort) {
    if (message is! Map) continue;
    if (message['dispose'] == true) break;

    final id = message['id'];
    final language = message['language'];
    final phonemes = message['phonemes'];
    if (id is! int || language is! String || phonemes is! List) continue;

    try {
      final isSpanish = language == 'es';
      final key = isSpanish ? 'es' : 'en';
      final engine = engines.putIfAbsent(key, () {
        final modelPath = args[isSpanish ? 'esModel' : 'enModel'] as String;
        final tokensPath = args[isSpanish ? 'esTokens' : 'enTokens'] as String;
        return sherpa.OfflineTts(
          sherpa.OfflineTtsConfig(
            model: sherpa.OfflineTtsModelConfig(
              vits: sherpa.OfflineTtsVitsModelConfig(
                model: modelPath,
                tokens: tokensPath,
                noiseScale: 0.667,
                noiseScaleW: 0.8,
                lengthScale: 1.0,
              ),
              numThreads: 2,
              debug: false,
            ),
            maxNumSentences: 1,
          ),
        );
      });

      final codepoints = phonemes
          .whereType<List>()
          .map((sentence) => sentence.whereType<int>().toList())
          .where((sentence) => sentence.isNotEmpty)
          .toList();
      final audio = engine.generateWithConfig(
        text: '',
        config: sherpa.OfflineTtsGenerationConfig(
          phonemeCodepoints: codepoints,
          speed: 0.92,
        ),
      );
      if (audio.samples.isEmpty || audio.sampleRate <= 0) {
        throw StateError('The offline voice generated no audio.');
      }
      replyPort.send(<String, Object>{
        'id': id,
        'audio': TransferableTypedData.fromList([
          audio.samples.buffer.asUint8List(
            audio.samples.offsetInBytes,
            audio.samples.lengthInBytes,
          ),
        ]),
        'sampleRate': audio.sampleRate,
      });
    } catch (error) {
      replyPort.send(<String, Object>{
        'id': id,
        'error': error.toString(),
      });
    }
  }

  for (final engine in engines.values) {
    engine.free();
  }
  commandPort.close();
}
