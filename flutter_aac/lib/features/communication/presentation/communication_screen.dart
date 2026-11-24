import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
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

/// HUD and dialog wording. English keys double as the English label, so only
/// Spanish needs an entry; an unknown key falls back to the English text.
String _label(String language, String key) {
  if (language != 'es') return key;
  const es = <String, String>{
    'Home': 'Inicio',
    'Speak': 'Hablar',
    'Back': 'Borrar',
    'Clear': 'Limpiar',
    'History': 'Historial',
    'Type': 'Escribir',
    'Settings': 'Ajustes',
    'Tap words to build a message': 'Toca palabras para crear un mensaje',
    'Edit mode: tap a tile to change it, or an empty slot to add one.':
        'Modo edición: toca una casilla para cambiarla o una vacía para crear.',
    'Lock editing': 'Bloquear edición',
    'Message history': 'Historial de mensajes',
    'Nothing spoken yet.': 'Todavía no has dicho nada.',
    'Clear history': 'Borrar historial',
    'Type a message': 'Escribir un mensaje',
    'Words are added to the message bar': 'Las palabras se añaden a la barra',
    'Cancel': 'Cancelar',
    'Add': 'Añadir',
  };
  return es[key] ?? key;
}

class CommunicationScreen extends ConsumerStatefulWidget {
  const CommunicationScreen({super.key});

  @override
  ConsumerState<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends ConsumerState<CommunicationScreen> {
  int? _currentBoardId;
  final List<AacButton> _phrase = <AacButton>[];
  int _speakingIndex = -1;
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
        saved['language'] == 'es' ? 'es' : 'en';
    ref.read(tapOnReleaseProvider.notifier).state = saved['tap_on_release'] == '1';
    final delay = int.tryParse(saved['hold_delay_ms'] ?? '0') ?? 0;
    ref.read(holdDelayProvider.notifier).state = delay.clamp(0, 1000).toInt();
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

  void _clearPhrase() => setState(_phrase.clear);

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

  Future<void> _speak() async {
    final language = ref.read(languageProvider);
    final words = _phrase
        .map((button) => button.speech(language).trim())
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return;
    unawaited(_rememberPhrase());
    try {
      await SpeechService.instance.speakSequence(words, language, (index) {
        if (mounted) setState(() => _speakingIndex = index);
      });
    } catch (error) {
      if (mounted) {
        setState(() => _speakingIndex = -1);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Offline speech unavailable: $error')),
        );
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
                        _label(language, 'Message history'),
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
                      child: Text(_label(language, 'Clear history')),
                    ),
                  ],
                ),
                if (_history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(_label(language, 'Nothing spoken yet.')),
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
              _label(language, 'Type a message'),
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
                hintText: _label(language, 'Words are added to the message bar'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(_label(language, 'Cancel')),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, controller.text),
                  child: Text(_label(language, 'Add')),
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return pin;
  }

  Future<void> _unlockEdit() async {
    final auth = CaregiverAuthService.instance;
    final hasPin = await auth.hasPin();
    if (!mounted) return;
    if (!hasPin) {
      final pin = await _promptCaregiverPin(
        title: 'Create caregiver PIN',
        label: 'Choose 6–8 digits',
      );
      if (pin == null || !mounted) return;
      final confirmation = await _promptCaregiverPin(
        title: 'Confirm caregiver PIN',
        label: 'Enter the same PIN again',
      );
      if (confirmation == null || !mounted) return;
      if (pin != confirmation) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PINs do not match')),
        );
        return;
      }
      try {
        await auth.setPin(pin);
      } on ArgumentError catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.message?.toString() ?? 'Invalid PIN')),
          );
        }
        return;
      }
      if (!mounted) return;
      ref.read(editModeProvider.notifier).state = true;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caregiver PIN created')),
      );
      return;
    }

    final remaining = await auth.lockoutRemaining();
    if (!mounted) return;
    if (remaining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Too many attempts. Try again in ${remaining.inSeconds + 1} seconds.',
          ),
        ),
      );
      return;
    }

    final pin = await _promptCaregiverPin(
      title: 'Caregiver unlock',
      label: 'Enter your 6–8 digit PIN',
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
                ? 'Incorrect PIN'
                : 'Too many attempts. Editing is locked for one minute.',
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
          error: (error, _) => Center(child: Text('Database error: $error')),
          data: (boards) {
            final home = boards.firstWhere((board) => board.isHome);
            final boardId = boards.any((board) => board.id == _currentBoardId)
                ? _currentBoardId!
                : home.id;
            return Column(
              children: [
                _buildHud(language),
                if (editMode) _buildEditBanner(),
                Expanded(
                  child: ref.watch(buttonsProvider(boardId)).when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (error, _) =>
                            Center(child: Text('Board error: $error')),
                        data: (buttons) => _buildGrid(
                          board: boards.firstWhere(
                            (b) => b.id == boardId,
                            orElse: () => home,
                          ),
                          buttons: buttons,
                          language: language,
                          editMode: editMode,
                          tapOnRelease: tapOnRelease,
                          holdDelayMs: holdDelayMs,
                        ),
                      ),
                ),
                if (editMode) _buildBackupActions(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHud(String language) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      child: SizedBox(
        height: 80,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 760;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AacPalette.hudBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _HudAction(
                    icon: Icons.home,
                    label: _label(language, 'Home'),
                    color: AacPalette.home,
                    iconColor: Colors.white,
                    labelColor: const Color(0xFF41713F),
                    compact: compact,
                    onPressed: _goHome,
                  ),
                  _HudAction(
                    icon: Icons.play_arrow,
                    label: _label(language, 'Speak'),
                    color: AacPalette.speak,
                    iconColor: Colors.white,
                    labelColor: AacPalette.speak,
                    compact: compact,
                    onPressed: _speak,
                  ),
                  Expanded(child: _buildPhraseStrip(language, compact)),
                  _HudAction(
                    icon: Icons.close,
                    label: _label(language, 'Back'),
                    color: AacPalette.back,
                    iconColor: Colors.white,
                    labelColor: AacPalette.back,
                    radius: 10,
                    compact: compact,
                    onPressed: _backspace,
                  ),
                  _HudAction(
                    icon: Icons.close,
                    label: _label(language, 'Clear'),
                    color: AacPalette.clear,
                    iconColor: Colors.white,
                    labelColor: AacPalette.clear,
                    circle: true,
                    compact: compact,
                    onPressed: _clearPhrase,
                  ),
                  _HudAction(
                    icon: Icons.history,
                    label: _label(language, 'History'),
                    color: AacPalette.history,
                    iconColor: Colors.white,
                    labelColor: AacPalette.history,
                    circle: true,
                    compact: compact,
                    onPressed: _openHistory,
                  ),
                  _HudAction(
                    icon: Icons.keyboard,
                    label: _label(language, 'Type'),
                    color: AacPalette.type,
                    iconColor: Colors.white,
                    labelColor: AacPalette.type,
                    radius: 10,
                    compact: compact,
                    onPressed: _openType,
                  ),
                  _HudAction(
                    icon: Icons.settings,
                    label: _label(language, 'Settings'),
                    color: AacPalette.neutral,
                    iconColor: AacPalette.label,
                    labelColor: AacPalette.label,
                    circle: true,
                    compact: compact,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPhraseStrip(String language, bool compact) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _speak,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: compact ? 2 : 6),
        child: _phrase.isEmpty
            ? Center(
                child: Text(
                  _label(language, 'Tap words to build a message'),
                  style: TextStyle(
                    color: Colors.black38,
                    fontSize: compact ? 12 : 15,
                  ),
                ),
              )
            : SingleChildScrollView(
                controller: _phraseScroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var index = 0; index < _phrase.length; index++)
                      _PhraseCell(
                        button: _phrase[index],
                        language: language,
                        speaking: _speakingIndex == index,
                        compact: compact,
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
              _label(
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
            child: Text(_label(language, 'Lock editing')),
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
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = board.gridColumns;
            final rows = board.gridRows;
            final tileWidth = (constraints.maxWidth - 6 * (columns - 1)) / columns;
            final tileHeight = (constraints.maxHeight - 6 * (rows - 1)) / rows;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: slots.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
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

  Widget _buildBackupActions() => Padding(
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
                      SnackBar(content: Text('Backup export failed: $error')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.upload_file),
              label: const Text('Export ZIP'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Replace current AAC boards?'),
                    content: const Text(
                      'Importing a backup replaces the boards and custom photos currently stored on this tablet. '
                      'The app will keep a temporary rollback copy while restoring.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Replace data'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !mounted) return;
                try {
                  final restored = await BackupService.importBackup();
                  if (restored && mounted) {
                    _clearPhrase();
                    _currentBoardId = await AppDatabase.instance.homeBoardId();
                    ref.invalidate(boardsProvider);
                    ref.invalidate(buttonsProvider(_currentBoardId!));
                    await _loadPersistedSettings();
                    await _loadHistory();
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('AAC backup restored successfully')),
                    );
                  }
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Backup restore failed: $error')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.download),
              label: const Text('Import ZIP'),
            ),
          ],
        ),
      );
}

class _HudAction extends StatelessWidget {
  const _HudAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
    required this.labelColor,
    required this.onPressed,
    required this.compact,
    this.circle = false,
    this.radius = 12,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final Color labelColor;
  final VoidCallback onPressed;
  final bool compact;
  final bool circle;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 30.0 : 40.0;
    return SizedBox(
      width: compact ? 44 : 58,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                shape: circle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: circle ? null : BorderRadius.circular(radius * 0.8),
              ),
              child: Icon(icon, size: size * 0.58, color: iconColor),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 8.5 : 10,
                height: 1.0,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ],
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
    required this.compact,
    required this.onTap,
  });

  final AacButton button;
  final String language;
  final bool speaking;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 46.0 : 58.0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 2),
        decoration: BoxDecoration(
          color: speaking ? const Color(0xFFFFE082) : wordColor(button.wordType),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AacPalette.tileBorder, width: 0.8),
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
              style: TextStyle(
                fontSize: compact ? 7.5 : 9,
                height: 1.05,
                fontWeight: FontWeight.w600,
                color: AacPalette.label,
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

  @override
  Widget build(BuildContext context) {
    final item = widget.button;
    return Listener(
      onPointerDown: (_) => _startCaregiverHold(),
      onPointerUp: (_) => _caregiverHoldTimer?.cancel(),
      onPointerCancel: (_) => _caregiverHoldTimer?.cancel(),
      child: GestureDetector(
        onTap: widget.tapOnRelease
            ? null
            : () {
                if (!_longHoldTriggered) widget.onTap();
              },
        child: Container(
          key: widget.cellKey,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: item == null ? null : wordGradient(item.wordType),
            color: item == null ? Colors.white : null,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: AacPalette.tileBorder,
              width: item == null ? 1 : 0.9,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final labelSize = (constraints.maxHeight * 0.13).clamp(8.5, 15.0);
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
                                    5,
                                    constraints.maxHeight * 0.09,
                                    5,
                                    2,
                                  ),
                                  child: item.customImagePath == null
                                      ? Pictogram(
                                          slug: item.iconName,
                                          iconSize: constraints.maxHeight * 0.5,
                                        )
                                      : FutureBuilder(
                                          future: ImageStorage.instance
                                              .resolve(item.customImagePath),
                                          builder: (context, snapshot) {
                                            final file = snapshot.data;
                                            if (file == null) {
                                              return Pictogram(
                                                slug: item.iconName,
                                                iconSize:
                                                    constraints.maxHeight * 0.5,
                                              );
                                            }
                                            return Image.file(file, fit: BoxFit.contain);
                                          },
                                        ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
                                child: Text(
                                  item.label(widget.language),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: labelSize,
                                    height: 1.05,
                                    fontWeight: FontWeight.w600,
                                    color: AacPalette.label,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (item?.isFolder ?? false)
                    Positioned(
                      right: 3,
                      bottom: 3,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE0A93E),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chevron_right,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
