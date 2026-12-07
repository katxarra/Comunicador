import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/models/aac_board.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/aac_metrics.dart';
import '../../../core/theme/aac_palette.dart';
import '../../../core/theme/aac_theme.dart';
import '../../../core/widgets/aac_tile.dart';
import '../../../core/widgets/pictogram_view.dart';
import '../../backup/services/backup_service.dart';
import '../../caregiver/presentation/edit_button_sheet.dart';
import '../../caregiver/services/caregiver_auth_service.dart';
import '../../caregiver/services/image_storage.dart';
import '../../settings/presentation/settings_screen.dart';
import '../providers/communication_providers.dart';
import '../services/phrase_history.dart';
import '../services/saved_phrases.dart';
import '../services/speech_service.dart';
import 'aac_chrome.dart';
import 'sentence_bar.dart';

class CommunicationScreen extends ConsumerStatefulWidget {
  const CommunicationScreen({super.key});

  @override
  ConsumerState<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends ConsumerState<CommunicationScreen> {
  int? _currentBoardId;
  final List<AacButton> _phrase = <AacButton>[];
  int _speakingIndex = -1;
  bool _speaking = false;
  final Map<int, GlobalKey> _slotKeys = <int, GlobalKey>{};
  final Map<int, VoidCallback> _slotActions = <int, VoidCallback>{};
  final Set<int> _activePointers = <int>{};
  final ScrollController _phraseScroll = ScrollController();
  List<PhraseHistoryEntry> _history = const <PhraseHistoryEntry>[];
  List<PhraseHistoryEntry> _saved = const <PhraseHistoryEntry>[];
  DateTime? _lastActivation;
  bool _holdTriggered = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPersistedSettings());
    unawaited(_loadHistory());
    unawaited(_loadSaved());
  }

  @override
  void dispose() {
    _phraseScroll.dispose();
    super.dispose();
  }

  Future<void> _loadPersistedSettings() async {
    final saved = await AppDatabase.instance.settings();
    if (!mounted) return;
    final language = switch (saved['language']) {
      'es' => 'es',
      'pt' => 'pt',
      _ => 'en',
    };
    ref.read(languageProvider.notifier).state = language;
    ref.read(tapOnReleaseProvider.notifier).state = saved['tap_on_release'] == '1';
    // Bind the TTS engine and pick the offline voice now, so the first Speak of
    // the session answers immediately instead of paying engine start-up.
    unawaited(SpeechService.instance.warmUp(language));
    // Older installs have no stored preference yet, and a board with symbols
    // only is unusable for a learner who still reads whole words, so the
    // labels stay on unless the caregiver turned them off on purpose.
    ref.read(showLabelsProvider.notifier).state = saved['show_labels'] != '0';
    final delay = int.tryParse(saved['hold_delay_ms'] ?? '0') ?? 0;
    ref.read(holdDelayProvider.notifier).state = delay.clamp(0, 1000).toInt();
    ref.read(vocabLevelProvider.notifier).state = await AppDatabase.instance
        .vocabLevel();
    final rate = double.tryParse(saved['speech_rate'] ?? '') ?? 0.45;
    final clampedRate = rate.clamp(0.2, 0.8).toDouble();
    ref.read(speechRateProvider.notifier).state = clampedRate;
    unawaited(SpeechService.instance.setRate(clampedRate));
    final volume = double.tryParse(saved['speech_volume'] ?? '') ?? 1.0;
    final clampedVolume = volume.clamp(0.2, 1.0).toDouble();
    ref.read(speechVolumeProvider.notifier).state = clampedVolume;
    unawaited(SpeechService.instance.setVolume(clampedVolume));
    final pitch = double.tryParse(saved['speech_pitch'] ?? '') ?? 1.0;
    final clampedPitch = pitch.clamp(0.6, 1.6).toDouble();
    ref.read(speechPitchProvider.notifier).state = clampedPitch;
    unawaited(SpeechService.instance.setPitch(clampedPitch));
    // A voice pinned on this tablet overrides the automatic choice.
    final voiceName = saved['tts_voice_name'];
    final voiceLocale = saved['tts_voice_locale'];
    if (voiceName != null && voiceName.isNotEmpty && voiceLocale != null) {
      final pinned = TtsVoice(
        name: voiceName,
        locale: voiceLocale,
        isNetwork: false,
        quality: 'unknown',
      );
      ref.read(pinnedVoiceProvider.notifier).state = pinned;
      unawaited(SpeechService.instance.selectVoice(pinned));
    }
  }

  Future<void> _loadHistory() async {
    final entries = await PhraseHistory.instance.load();
    if (!mounted) return;
    setState(() => _history = entries);
  }

  Future<void> _loadSaved() async {
    final entries = await SavedPhrases.instance.load();
    if (!mounted) return;
    setState(() => _saved = entries);
  }

  void _activateWithDebounce(VoidCallback action, int delayMs) {
    final now = DateTime.now();
    final delay = Duration(milliseconds: delayMs);
    if (_lastActivation != null && now.difference(_lastActivation!) < delay) return;
    _lastActivation = now;
    action();
  }

  void _activateReleasedPointer(PointerEvent event, int delayMs) {
    if (!_activePointers.remove(event.pointer)) return;
    if (_holdTriggered) {
      _holdTriggered = false;
      return;
    }
    for (final entry in _slotKeys.entries) {
      final renderObject = entry.value.currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) continue;
      final topLeft = renderObject.localToGlobal(Offset.zero);
      final rect = topLeft & renderObject.size;
      if (rect.contains(event.position)) {
        final action = _slotActions[entry.key];
        if (action != null) _activateWithDebounce(action, delayMs);
        return;
      }
    }
  }

  Future<void> _goHome() async {
    final id = await AppDatabase.instance.homeBoardId();
    if (mounted) setState(() => _currentBoardId = id);
  }

  void _scrollPhraseToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_phraseScroll.hasClients) return;
      _phraseScroll.animateTo(
        _phraseScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  void _addWord(AacButton button) {
    setState(() => _phrase.add(button));
    _scrollPhraseToEnd();
  }

  void _backspace() {
    if (_phrase.isEmpty) return;
    setState(() => _phrase.removeLast());
    _scrollPhraseToEnd();
  }

  /// Removes one word from the middle of the sentence, which is what a child
  /// correcting a single mistake expects instead of rebuilding the whole
  /// message with Backspace.
  void _removeWordAt(int index) {
    if (index < 0 || index >= _phrase.length) return;
    setState(() => _phrase.removeAt(index));
    _scrollPhraseToEnd();
  }

  void _clearPhrase({bool offerUndo = true}) {
    if (_phrase.isEmpty) return;
    final clearedPhrase = List<AacButton>.of(_phrase);
    unawaited(_stopSpeaking());
    setState(_phrase.clear);
    if (!offerUndo) return;

    final language = ref.read(languageProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(tr(language, 'Message cleared')),
          action: SnackBarAction(
            label: tr(language, 'Undo'),
            onPressed: () {
              if (!mounted) return;
              setState(() => _phrase.addAll(clearedPhrase));
              _scrollPhraseToEnd();
            },
          ),
        ),
      );
  }

  Future<void> _tapButton(AacButton button) async {
    if (ref.read(editModeProvider)) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => EditButtonSheet(button: button),
      );
      if (mounted) _refresh();
      return;
    }
    // A new word interrupts whatever is still being spoken, so the user can
    // correct themselves mid-sentence instead of waiting for the voice.
    if (_speaking) await _stopSpeaking();
    if (button.isFolder) {
      setState(() => _currentBoardId = button.targetBoardId);
      return;
    }
    _addWord(button);
  }

  void _refresh() {
    ref.invalidate(buttonsProvider(_currentBoardId ?? -1));
    ref.invalidate(boardsProvider);
    setState(() {});
  }

  Future<void> _stopSpeaking() async {
    await SpeechService.instance.stop();
    if (!mounted) return;
    setState(() {
      _speaking = false;
      _speakingIndex = -1;
    });
  }

  Future<void> _speak() async {
    if (_speaking) {
      await _stopSpeaking();
      return;
    }
    final language = ref.read(languageProvider);
    final words = _phrase
        .map((button) => button.speech(language).trim())
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return;
    unawaited(_rememberPhrase());
    setState(() {
      _speaking = true;
      _speakingIndex = 0;
    });
    try {
      await SpeechService.instance.speakSequence(words, language, (index) {
        if (mounted) setState(() => _speakingIndex = index);
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trArgs(
                language,
                'Offline speech unavailable: {error}',
                {'error': '$error'},
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _speaking = false;
          _speakingIndex = -1;
        });
      }
    }
  }

  Future<void> _rememberPhrase() async {
    final entries = await PhraseHistory.instance.record(List<AacButton>.of(_phrase));
    if (!mounted) return;
    setState(() => _history = entries);
  }

  Future<void> _openHistory() async {
    final language = ref.read(languageProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Saved phrases are kept on purpose, so they sit above the
                // recency list and never expire.
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(language, 'Saved phrases'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_phrase.isNotEmpty)
                      TextButton.icon(
                        onPressed: () async {
                          final updated = await SavedPhrases.instance.save(
                            _phrase,
                          );
                          if (!mounted) return;
                          setState(() => _saved = updated);
                          setSheetState(() {});
                        },
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: Text(tr(language, 'Save sentence')),
                      ),
                  ],
                ),
                if (_saved.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(tr(language, 'No saved phrases yet.')),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _saved.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = _saved[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.bookmark_outline),
                          title: Text(entry.text(language)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            tooltip: tr(language, 'Remove saved phrase'),
                            onPressed: () async {
                              final updated = await SavedPhrases.instance
                                  .removeAt(index);
                              if (!mounted) return;
                              setState(() => _saved = updated);
                              setSheetState(() {});
                            },
                          ),
                          onTap: () {
                            setState(() {
                              _phrase
                                ..clear()
                                ..addAll(entry.words);
                            });
                            Navigator.pop(sheetContext);
                            _scrollPhraseToEnd();
                          },
                        );
                      },
                    ),
                  ),
                const Divider(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(language, 'Message history'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: _history.isEmpty
                          ? null
                          : () async {
                              await PhraseHistory.instance.clear();
                              if (!mounted) return;
                              setState(() => _history = const <PhraseHistoryEntry>[]);
                              setSheetState(() {});
                            },
                      child: Text(tr(language, 'Clear history')),
                    ),
                  ],
                ),
                if (_history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(tr(language, 'Nothing spoken yet.')),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _history.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = _history[index];
                        return ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(entry.text(language)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            setState(() {
                              _phrase
                                ..clear()
                                ..addAll(entry.words);
                            });
                            Navigator.pop(sheetContext);
                            _scrollPhraseToEnd();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openType() async {
    final language = ref.read(languageProvider);
    final controller = TextEditingController();
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(language, 'Type a message'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            // History lost its toolbar slot when the bar collapsed to one row,
            // so it lives here, next to the other phrase tools.
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _openHistory();
                },
                icon: const Icon(Icons.history_rounded, size: 18),
                label: Text(tr(language, 'History')),
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (value) => Navigator.pop(sheetContext, value),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: tr(language, 'Words are added to the message bar'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(tr(language, 'Cancel')),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, controller.text),
                  child: Text(tr(language, 'Add')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (text == null) return;
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return;
    setState(() => _phrase.addAll(words.map(AacButton.typed)));
    _scrollPhraseToEnd();
  }

  // The three-second hold is a discreet way to open caregiver authentication.
  // It must never grant edit access by itself: the PIN check remains mandatory.
  void _unlockEditByCaregiverHold() {
    if (!mounted) return;
    unawaited(_unlockEdit());
  }

  Future<String?> _promptCaregiverPin({
    required String title,
    required String label,
  }) async {
    final language = ref.read(languageProvider);
    final controller = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 8,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(language, 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(tr(language, 'Continue')),
          ),
        ],
      ),
    );
    controller.dispose();
    return pin;
  }

  Future<void> _unlockEdit() async {
    final language = ref.read(languageProvider);
    final auth = CaregiverAuthService.instance;
    final hasPin = await auth.hasPin();
    if (!mounted) return;
    if (!hasPin) {
      final pin = await _promptCaregiverPin(
        title: tr(language, 'Create caregiver PIN'),
        label: tr(language, 'Choose 6–8 digits'),
      );
      if (pin == null || !mounted) return;
      final confirmation = await _promptCaregiverPin(
        title: tr(language, 'Confirm caregiver PIN'),
        label: tr(language, 'Enter the same PIN again'),
      );
      if (confirmation == null || !mounted) return;
      if (pin != confirmation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(language, 'PINs do not match'))),
        );
        return;
      }
      try {
        await auth.setPin(pin);
      } on ArgumentError catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error.message?.toString() ?? tr(language, 'Invalid PIN'),
              ),
            ),
          );
        }
        return;
      }
      if (!mounted) return;
      ref.read(editModeProvider.notifier).state = true;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(language, 'Caregiver PIN created'))),
      );
      return;
    }

    final remaining = await auth.lockoutRemaining();
    if (!mounted) return;
    if (remaining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trArgs(language, 'Too many attempts. Try again in {n} seconds.', {
              'n': '${remaining.inSeconds + 1}',
            }),
          ),
        ),
      );
      return;
    }

    final pin = await _promptCaregiverPin(
      title: tr(language, 'Caregiver unlock'),
      label: tr(language, 'Enter your 6–8 digit PIN'),
    );
    if (pin == null || !mounted) return;
    final valid = await auth.verifyPin(pin);
    if (!mounted) return;
    if (valid) {
      ref.read(editModeProvider.notifier).state = true;
      _refresh();
    } else {
      final lockout = await auth.lockoutRemaining();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lockout == null
                ? tr(language, 'Incorrect PIN')
                : tr(
                    language,
                    'Too many attempts. Editing is locked for one minute.',
                  ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final boardsAsync = ref.watch(boardsProvider);
    final language = ref.watch(languageProvider);
    final editMode = ref.watch(editModeProvider);
    final tapOnRelease = ref.watch(tapOnReleaseProvider);
    final holdDelayMs = ref.watch(holdDelayProvider);
    final showLabels = ref.watch(showLabelsProvider);
    final level = ref.watch(vocabLevelProvider);

    return Scaffold(
      backgroundColor: AacPalette.page,
      body: SafeArea(
        child: boardsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              trArgs(language, 'Database error: {error}', {'error': '$error'}),
            ),
          ),
          data: (boards) {
            final home = boards.firstWhere((board) => board.isHome);
            final boardId = boards.any((board) => board.id == _currentBoardId)
                ? _currentBoardId!
                : home.id;
            final board = boards.firstWhere(
              (b) => b.id == boardId,
              orElse: () => home,
            );
            // Watching the buttons here (not only inside the grid) is what lets
            // the edit banner count the words the current level hides.
            final buttonsAsync = ref.watch(buttonsProvider(boardId));
            final hiddenCount = buttonsAsync.maybeWhen(
              data: (buttons) =>
                  (buttons.length - AacMetrics.forLevel(level).slotCount)
                      .clamp(0, buttons.length),
              orElse: () => 0,
            );
            return PopScope(
              // Back inside a folder returns to the core board instead of
              // closing the app under the child's hands.
              canPop: board.id == home.id,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) _goHome();
              },
              child: Column(
                children: [
                  _buildMessageBar(language),
                  _buildNavBar(language, board, board.id == home.id, editMode),
                  if (editMode) _buildEditBanner(language, hiddenCount),
                  Expanded(
                    child: buttonsAsync.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (error, _) => Center(
                            child: Text(
                              trArgs(language, 'Board error: {error}', {
                                'error': '$error',
                              }),
                            ),
                          ),
                          data: (buttons) => _buildGrid(
                            board: board,
                            buttons: buttons,
                            language: language,
                            editMode: editMode,
                            tapOnRelease: tapOnRelease,
                            holdDelayMs: holdDelayMs,
                            showLabels: showLabels,
                            level: level,
                          ),
                        ),
                  ),
                  if (editMode) _buildBackupActions(language),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// White sentence bar: per-word chips with their own ×, a green Speak button
  /// that toggles to Stop, and a bin that clears the whole sentence.
  Widget _buildMessageBar(String language) {
    return SentenceBar(
      words: _phrase,
      language: language,
      speaking: _speaking,
      speakingIndex: _speakingIndex,
      onRemoveAt: _removeWordAt,
      onSpeakToggle: _speak,
      onBackspace: _backspace,
      onClear: _clearPhrase,
    );
  }

  /// The single 48 px bar: Back, the board name, and the three tools (Type,
  /// Edit, Settings) that have no other home. Speak is the sentence bar's green
  /// button; home is this title.
  Widget _buildNavBar(
    String language,
    AacBoard board,
    bool isHome,
    bool editMode,
  ) {
    return BoardNavBar(
      title: isHome ? tr(language, 'Home') : board.localizedName(language),
      language: language,
      canGoBack: !isHome,
      editing: editMode,
      onBack: _goHome,
      onTitleTap: _openBoardPicker,
      onType: _openType,
      onEditToggle: editMode ? _lockEditing : _unlockEdit,
      onSettings: _openSettings,
    );
  }

  /// The board name acts as a menu: it lists every board so the child or
  /// caregiver can jump straight to a category without walking through folders.
  Future<void> _openBoardPicker() async {
    final language = ref.read(languageProvider);
    final boards = ref.read(boardsProvider).valueOrNull ?? const <AacBoard>[];
    if (boards.isEmpty) return;
    final current = _currentBoardId;
    final activeId = boards.any((board) => board.id == current)
        ? current
        : boards.firstWhere((board) => board.isHome).id;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(language, 'Boards'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tr(language, 'Jump straight to a board.'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AacChrome.inkSoft,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: boards.length,
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 190,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.45,
                      ),
                  itemBuilder: (context, index) {
                    final item = boards[index];
                    return _BoardCard(
                      board: item,
                      language: language,
                      selected: item.id == activeId,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        setState(() => _currentBoardId = item.id);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _lockEditing() {
    ref.read(editModeProvider.notifier).state = false;
    _refresh();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  /// Amber banner shown while editing. When the current level hides words it
  /// says so: a full board cannot gain a word without clearing one, and the
  /// caregiver needs a visible route to the rest of the vocabulary.
  Widget _buildEditBanner(String language, int hiddenCount) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AacDims.pageInset,
        0,
        AacDims.pageInset,
        AacDims.pageInset,
      ),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2C98A)),
        boxShadow: AacShadows.tile,
      ),
      child: Row(
        children: [
          const Icon(Icons.edit_note, size: 20, color: Color(0xFF7A5B12)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hiddenCount > 0
                  ? trArgs(
                      language,
                      'Edit mode: {n} more words are stored but hidden at this '
                      'level. Raise the level in Settings to reach them.',
                      {'n': '$hiddenCount'},
                    )
                  : tr(
                      language,
                      'Edit mode: tap a tile to change it, or an empty slot to '
                      'add one.',
                    ),
              style: const TextStyle(
                fontSize: 12,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B4F0F),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              ref.read(editModeProvider.notifier).state = false;
              _refresh();
            },
            icon: const Icon(Icons.lock_outline, size: 16),
            label: Text(tr(language, 'Lock editing')),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF7A5B12),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid({
    required AacBoard board,
    required List<AacButton> buttons,
    required String language,
    required bool editMode,
    required bool tapOnRelease,
    required int holdDelayMs,
    required bool showLabels,
    required int level,
  }) {
    // The level, not the stored words, decides the grid: past its capacity the
    // remaining words stay in the database and are simply not drawn, so raising
    // the level shows the same words again at the same positions.
    final metrics = AacMetrics.forLevel(level);
    final slots = List<AacButton?>.filled(metrics.slotCount, null);
    for (final button in buttons) {
      if (button.positionIndex >= 0 && button.positionIndex < slots.length) {
        slots[button.positionIndex] = button;
      }
    }
    _slotActions.clear();
    _slotKeys.clear();
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _activePointers.add(event.pointer);
        _holdTriggered = false;
      },
      onPointerUp: (event) {
        if (tapOnRelease) _activateReleasedPointer(event, holdDelayMs);
        else _activePointers.remove(event.pointer);
      },
      onPointerCancel: (event) => _activePointers.remove(event.pointer),
      child: Padding(
        padding: const EdgeInsets.all(AacDims.pageInset),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = metrics.columns;
            final rows = metrics.rows;
            final gap = metrics.gap;
            final tileWidth =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            final tileHeight =
                (constraints.maxHeight - gap * (rows - 1)) / rows;
            // Tiles never become tall strips: on a phone a 3x5 grid would
            // otherwise give 330x420 rectangles. Capping the aspect makes them
            // near-square, and the leftover space is split above and below by the
            // centring wrapper, so slack reads as a margin rather than a bug.
            final availableAspect = tileHeight <= 0 ? 1.0 : tileWidth / tileHeight;
            final aspect = availableAspect.clamp(0.92, 1.0);
            return Center(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: slots.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: gap,
                  mainAxisSpacing: gap,
                  childAspectRatio: aspect,
                ),
              itemBuilder: (context, index) {
                final button = slots[index];
                final cellKey = GlobalKey();
                _slotKeys[index] = cellKey;
                final action = () async {
                  if (button == null) {
                    if (editMode) {
                      await showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => EditButtonSheet(
                          boardId: board.id,
                          positionIndex: index,
                        ),
                      );
                      if (mounted) _refresh();
                    }
                  } else {
                    await _tapButton(button);
                  }
                };
                _slotActions[index] = action;
                return _GridCell(
                  cellKey: cellKey,
                  button: button,
                  metrics: metrics,
                  language: language,
                  editMode: editMode,
                  tapOnRelease: tapOnRelease,
                  showLabels: showLabels,
                  onTap: () => _activateWithDebounce(action, holdDelayMs),
                  onLongHold: () {
                    _holdTriggered = true;
                    _unlockEditByCaregiverHold();
                  },
                );
              },
                ),
              );
          },
        ),
      ),
    );
  }

  Widget _buildBackupActions(String language) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
        child: Row(
          children: [
            FilledButton.icon(
              onPressed: () async {
                try {
                  await BackupService.exportBackup();
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          trArgs(
                            language,
                            'Backup export failed: {error}',
                            {'error': '$error'},
                          ),
                        ),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.upload_file),
              label: Text(tr(language, 'Export ZIP')),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(tr(language, 'Replace current AAC boards?')),
                    content: Text(
                      tr(
                        language,
                        'Importing a backup replaces the boards and custom photos currently stored on this tablet. The app will keep a temporary rollback copy while restoring.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(tr(language, 'Cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: Text(tr(language, 'Replace data')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !mounted) return;
                try {
                  final restored = await BackupService.importBackup();
                  if (restored && mounted) {
                    _clearPhrase(offerUndo: false);
                    _currentBoardId = await AppDatabase.instance.homeBoardId();
                    ref.invalidate(boardsProvider);
                    ref.invalidate(buttonsProvider(_currentBoardId!));
                    await _loadPersistedSettings();
                    await _loadHistory();
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr(language, 'AAC backup restored successfully'),
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          trArgs(
                            language,
                            'Backup restore failed: {error}',
                            {'error': '$error'},
                          ),
                        ),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.download),
              label: Text(tr(language, 'Import ZIP')),
            ),
          ],
        ),
      );
}

/// One board in the board picker. It uses the folder grey of the board tiles so
/// the picker speaks the same colour language as the grid.
class _BoardCard extends StatelessWidget {
  const _BoardCard({
    required this.board,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AacBoard board;
  final String language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(12));
    final label = board.isHome
        ? tr(language, 'Home')
        : board.localizedName(language);
    return Material(
      color: wordColor(WordType.folder),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: selected
                ? Border.all(color: AacChrome.accent, width: 2.4)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    board.isHome ? Icons.home_rounded : Icons.folder_rounded,
                    size: 18,
                    color: AacPalette.folderLabel,
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AacChrome.accent,
                    ),
                ],
              ),
              const Spacer(),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: AacPalette.folderLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A grid slot: the caregiver hold timer and the haptic tick live here, and the
/// look comes from [AacTile] so the board and the picker speak the same visual
/// language.
class _GridCell extends StatefulWidget {
  const _GridCell({
    required this.cellKey,
    required this.button,
    required this.metrics,
    required this.language,
    required this.editMode,
    required this.tapOnRelease,
    required this.showLabels,
    required this.onTap,
    required this.onLongHold,
  });

  final GlobalKey cellKey;
  final AacButton? button;
  final AacMetrics metrics;
  final String language;
  final bool editMode, tapOnRelease;

  /// Caregivers can hide the words and keep symbols only, which is the densest
  /// layout and the one closest to the reference app.
  final bool showLabels;
  final VoidCallback onTap, onLongHold;

  @override
  State<_GridCell> createState() => _GridCellState();
}

class _GridCellState extends State<_GridCell> {
  Timer? _caregiverHoldTimer;
  bool _longHoldTriggered = false;

  @override
  void dispose() {
    _caregiverHoldTimer?.cancel();
    super.dispose();
  }

  void _startCaregiverHold() {
    _caregiverHoldTimer?.cancel();
    _longHoldTriggered = false;
    _caregiverHoldTimer = Timer(const Duration(seconds: 3), () {
      _longHoldTriggered = true;
      widget.onLongHold();
    });
  }

  /// Bundled ARASAAC symbol, or the caregiver's own photo when one was saved.
  Widget? _symbol(AacButton item) {
    if (item.customImagePath == null) {
      return Pictogram(slug: item.iconName);
    }
    return FutureBuilder(
      future: ImageStorage.instance.resolve(item.customImagePath),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) return Pictogram(slug: item.iconName);
        return Image.file(file, fit: BoxFit.contain);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.button;
    return Listener(
      key: widget.cellKey,
      onPointerDown: (_) {
        unawaited(HapticFeedback.selectionClick());
        _startCaregiverHold();
      },
      onPointerUp: (_) => _caregiverHoldTimer?.cancel(),
      onPointerCancel: (_) => _caregiverHoldTimer?.cancel(),
      child: AacTile(
        metrics: widget.metrics,
        isEmpty: item == null,
        editMode: widget.editMode,
        isFolder: item?.isFolder ?? false,
        wordType: item?.wordType,
        showLabel: widget.showLabels,
        label: item?.label(widget.language),
        semanticLabel: item?.label(widget.language),
        symbol: item == null ? null : _symbol(item),
        // In release-to-select mode the grid activates the cell under the
        // finger on pointer-up, so the tile must not also react to a tap.
        onTap: widget.tapOnRelease
            ? null
            : () {
                if (!_longHoldTriggered) widget.onTap();
              },
      ),
    );
  }
}

