import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/models/aac_board.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/fitzgerald_colors.dart';
import '../../../core/widgets/pictogram_view.dart';
import '../../backup/services/backup_service.dart';
import '../../caregiver/presentation/edit_button_sheet.dart';
import '../../caregiver/services/caregiver_auth_service.dart';
import '../../caregiver/services/image_storage.dart';
import '../../settings/presentation/settings_screen.dart';
import '../providers/communication_providers.dart';
import '../services/phrase_history.dart';
import '../services/speech_service.dart';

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
  DateTime? _lastActivation;
  bool _holdTriggered = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPersistedSettings());
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _phraseScroll.dispose();
    super.dispose();
  }

  Future<void> _loadPersistedSettings() async {
    final saved = await AppDatabase.instance.settings();
    if (!mounted) return;
    ref.read(languageProvider.notifier).state =
        switch (saved['language']) {
          'es' => 'es',
          'pt' => 'pt',
          _ => 'en',
        };
    ref.read(tapOnReleaseProvider.notifier).state = saved['tap_on_release'] == '1';
    final delay = int.tryParse(saved['hold_delay_ms'] ?? '0') ?? 0;
    ref.read(holdDelayProvider.notifier).state = delay.clamp(0, 1000).toInt();
    final rate = double.tryParse(saved['speech_rate'] ?? '') ?? 0.45;
    final clampedRate = rate.clamp(0.2, 0.8).toDouble();
    ref.read(speechRateProvider.notifier).state = clampedRate;
    unawaited(SpeechService.instance.setRate(clampedRate));
  }

  Future<void> _loadHistory() async {
    final entries = await PhraseHistory.instance.load();
    if (!mounted) return;
    setState(() => _history = entries);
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
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
            return PopScope(
              // Back inside a folder returns to the core board instead of
              // closing the app under the child's hands.
              canPop: board.id == home.id,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) _goHome();
              },
              child: Column(
                children: [
                  _buildMessageWindow(language),
                  _buildNavBar(language, board, board.id == home.id),
                  if (editMode) _buildEditBanner(),
                  Expanded(
                    child: ref.watch(buttonsProvider(boardId)).when(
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
                          ),
                        ),
                  ),
                  if (editMode) _buildBackupActions(language),
                  _buildToolbar(language, editMode),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// White message window from the reference app: the assembled phrase on the
  /// left and a black round delete button that removes the last word.
  Widget _buildMessageWindow(String language) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AacPalette.tileBorder),
                ),
                child: _buildPhraseStrip(language),
              ),
            ),
            const SizedBox(width: 6),
            _DeleteWordButton(
              enabled: _phrase.isNotEmpty,
              onTap: _backspace,
              onLongPress: _clearPhrase,
            ),
          ],
        ),
      ),
    );
  }

  /// Black bar under the message window. It carries the current board name in a
  /// white pill, and a back arrow once the user has opened a folder.
  Widget _buildNavBar(String language, AacBoard board, bool isHome) {
    return Material(
      color: const Color(0xFF151515),
      child: SizedBox(
        height: 42,
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: isHome
                  ? null
                  : InkWell(
                      onTap: _goHome,
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
            ),
            Expanded(
              child: Center(
                child: _BoardPill(
                  icon: isHome ? Icons.home : Icons.folder,
                  label: isHome ? tr(language, 'Home') : board.localizedName(language),
                  onTap: _openBoardPicker,
                  chevron: true,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  /// Black bottom toolbar. Every action the child needs is one tap away, and
  /// Speak turns into Stop while the voice is running.
  Widget _buildToolbar(String language, bool editMode) {
    return Material(
      color: const Color(0xFF151515),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          children: [
            _ToolbarAction(
              icon: _speaking ? Icons.stop_circle : Icons.volume_up,
              label: tr(language, _speaking ? 'Stop' : 'Speak'),
              active: _speaking,
              onTap: _speaking ? _stopSpeaking : _speak,
            ),
            _ToolbarAction(
              icon: Icons.keyboard,
              label: tr(language, 'Type'),
              onTap: _openType,
            ),
            _ToolbarAction(
              icon: Icons.history,
              label: tr(language, 'History'),
              onTap: _openHistory,
            ),
            _ToolbarAction(
              icon: Icons.delete_sweep_outlined,
              label: tr(language, 'Clear'),
              onTap: _clearPhrase,
            ),
            _ToolbarAction(
              icon: editMode ? Icons.lock_open : Icons.edit,
              label: tr(language, editMode ? 'Lock' : 'Edit'),
              active: editMode,
              onTap: editMode ? _lockEditing : _unlockEdit,
            ),
            _ToolbarAction(
              icon: Icons.settings,
              label: tr(language, 'Settings'),
              onTap: _openSettings,
            ),
          ],
        ),
      ),
    );
  }

  /// The board name acts as a menu: it lists every board so the child or
  /// caregiver can jump straight to a category without walking through folders.
  Future<void> _openBoardPicker() async {
    final language = ref.read(languageProvider);
    final boards = ref.read(boardsProvider).valueOrNull ?? const <AacBoard>[];
    if (boards.isEmpty) return;
    final current = _currentBoardId;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                tr(language, 'Boards'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            for (final item in boards)
              ListTile(
                leading: Icon(item.isHome ? Icons.home : Icons.folder_outlined),
                title: Text(
                  item.isHome
                      ? tr(language, 'Home')
                      : item.localizedName(language),
                ),
                trailing: item.id == current ? const Icon(Icons.check) : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() => _currentBoardId = item.id);
                },
              ),
          ],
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

  Widget _buildPhraseStrip(String language) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _speak,
      child: Center(
        child: _phrase.isEmpty
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.volume_up, size: 18, color: Colors.black26),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tr(language, 'Tap words to build a message'),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black45,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                controller: _phraseScroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    for (var index = 0; index < _phrase.length; index++)
                      _PhraseCell(
                        button: _phrase[index],
                        language: language,
                        speaking: _speakingIndex == index,
                        onTap: _speak,
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildEditBanner() {
    final language = ref.read(languageProvider);
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2C98A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.edit, size: 18, color: Color(0xFF7A5B12)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                language,
                'Edit mode: tap a tile to change it, or an empty slot to add one.',
              ),
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B4F0F)),
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(editModeProvider.notifier).state = false;
              _refresh();
            },
            child: Text(tr(language, 'Lock editing')),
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
  }) {
    final slots = List<AacButton?>.filled(board.slotCount, null);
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
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = board.gridColumns;
            final rows = board.gridRows;
            final tileWidth = (constraints.maxWidth - 4 * (columns - 1)) / columns;
            final tileHeight = (constraints.maxHeight - 4 * (rows - 1)) / rows;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: slots.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
                childAspectRatio: tileHeight <= 0 ? 1 : tileWidth / tileHeight,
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
                  language: language,
                  editMode: editMode,
                  tapOnRelease: tapOnRelease,
                  onTap: () => _activateWithDebounce(action, holdDelayMs),
                  onLongHold: () {
                    _holdTriggered = true;
                    _unlockEditByCaregiverHold();
                  },
                );
              },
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

class _DeleteWordButton extends StatelessWidget {
  const _DeleteWordButton({
    required this.enabled,
    required this.onTap,
    required this.onLongPress,
  });

  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 64,
      child: Center(
        child: Material(
          color: enabled ? const Color(0xFF1C1C1E) : const Color(0xFFE8E8E8),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? onTap : null,
            onLongPress: enabled ? onLongPress : null,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.close,
                size: 24,
                color: enabled ? Colors.white : Colors.black26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardPill extends StatelessWidget {
  const _BoardPill({
    required this.icon,
    required this.label,
    this.onTap,
    this.chevron = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.black87),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
          if (chevron) ...[
            const SizedBox(width: 4),
            const Icon(Icons.expand_more, size: 18, color: Colors.black54),
          ],
        ],
      ),
    );
    if (onTap == null) return pill;
    return GestureDetector(onTap: onTap, child: pill);
  }
}

class _ToolbarAction extends StatelessWidget {
  const _ToolbarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  static const Color _activeColour = Color(0xFF7FD1FF);

  @override
  Widget build(BuildContext context) {
    final colour = active ? _activeColour : Colors.white;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21, color: colour),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: colour,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhraseCell extends StatelessWidget {
  const _PhraseCell({
    required this.button,
    required this.language,
    required this.speaking,
    required this.onTap,
  });

  final AacButton button;
  final String language;
  final bool speaking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final base =
        speaking ? const Color(0xFFFFE082) : wordColor(button.wordType);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.fromLTRB(3, 4, 3, 2),
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: Color.lerp(base, Colors.black, 0.22)!,
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Pictogram(slug: button.iconName, iconSize: 20),
              ),
            ),
            Text(
              button.label(language),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 8.5,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridCell extends StatefulWidget {
  const _GridCell({
    required this.cellKey,
    required this.button,
    required this.language,
    required this.editMode,
    required this.tapOnRelease,
    required this.onTap,
    required this.onLongHold,
  });

  final GlobalKey cellKey;
  final AacButton? button;
  final String language;
  final bool editMode, tapOnRelease;
  final VoidCallback onTap, onLongHold;

  @override
  State<_GridCell> createState() => _GridCellState();
}

class _GridCellState extends State<_GridCell> {
  Timer? _caregiverHoldTimer;
  bool _longHoldTriggered = false;
  bool _pressed = false;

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

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.button;
    final base = item == null ? Colors.white : wordColor(item.wordType);
    return Listener(
      onPointerDown: (_) {
        unawaited(HapticFeedback.selectionClick());
        _startCaregiverHold();
        _setPressed(true);
      },
      onPointerUp: (_) {
        _caregiverHoldTimer?.cancel();
        _setPressed(false);
      },
      onPointerCancel: (_) {
        _caregiverHoldTimer?.cancel();
        _setPressed(false);
      },
      child: GestureDetector(
        onTap: widget.tapOnRelease
            ? null
            : () {
                if (!_longHoldTriggered) widget.onTap();
              },
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOut,
          child: Container(
            key: widget.cellKey,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: item == null
                    ? AacPalette.tileBorder
                    : Color.lerp(base, Colors.black, 0.24)!,
                width: 1.2,
              ),
            ),
            foregroundDecoration: _pressed
                ? BoxDecoration(
                    color: const Color(0x14000000),
                    borderRadius: BorderRadius.circular(4),
                  )
                : null,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final labelSize =
                    (constraints.maxHeight * 0.155).clamp(9.5, 17.0);
                final symbolSize = constraints.maxHeight * 0.5;
                return Stack(
                  children: [
                    Center(
                      child: item == null
                          ? Icon(
                              widget.editMode ? Icons.add : null,
                              color: Colors.black26,
                              size: constraints.maxHeight * 0.28,
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      4,
                                      constraints.maxHeight * 0.06,
                                      4,
                                      1,
                                    ),
                                    child: item.customImagePath == null
                                        ? Pictogram(
                                            slug: item.iconName,
                                            iconSize: symbolSize,
                                          )
                                        : FutureBuilder(
                                            future: ImageStorage.instance
                                                .resolve(item.customImagePath),
                                            builder: (context, snapshot) {
                                              final file = snapshot.data;
                                              if (file == null) {
                                                return Pictogram(
                                                  slug: item.iconName,
                                                  iconSize: symbolSize,
                                                );
                                              }
                                              return Image.file(
                                                file,
                                                fit: BoxFit.contain,
                                              );
                                            },
                                          ),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(3, 0, 3, 5),
                                  child: Text(
                                    item.label(widget.language),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: labelSize,
                                      height: 1.05,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF1A1A1A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
