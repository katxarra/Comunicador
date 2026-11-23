import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/aac_board.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/fitzgerald_colors.dart';
import '../../backup/services/backup_service.dart';
import '../../caregiver/presentation/edit_button_sheet.dart';
import '../../caregiver/services/image_storage.dart';
import '../../caregiver/services/caregiver_auth_service.dart';
import '../../settings/presentation/settings_screen.dart';
import '../providers/communication_providers.dart';
import '../services/speech_service.dart';

class CommunicationScreen extends ConsumerStatefulWidget {
  const CommunicationScreen({super.key});

  @override
  ConsumerState<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends ConsumerState<CommunicationScreen> {
  int? _currentBoardId;
  final List<int> _boardHistory = <int>[];
  final List<AacButton> _phrase = <AacButton>[];
  int _speakingIndex = -1;
  final Map<int, GlobalKey> _slotKeys = <int, GlobalKey>{};
  final Map<int, VoidCallback> _slotActions = <int, VoidCallback>{};
  final Set<int> _activePointers = <int>{};
  DateTime? _lastActivation;
  bool _holdTriggered = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPersistedSettings());
  }

  Future<void> _loadPersistedSettings() async {
    final saved = await AppDatabase.instance.settings();
    if (!mounted) return;
    ref.read(languageProvider.notifier).state =
        saved['language'] == 'es' ? 'es' : 'en';
    ref.read(adultModeProvider.notifier).state = saved['adult_mode'] == '1';
    ref.read(tapOnReleaseProvider.notifier).state = saved['tap_on_release'] == '1';
    final delay = int.tryParse(saved['hold_delay_ms'] ?? '0') ?? 0;
    ref.read(holdDelayProvider.notifier).state = delay.clamp(0, 1000).toInt();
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
    if (mounted) {
      setState(() {
        _boardHistory.clear();
        _currentBoardId = id;
      });
    }
  }

  void _goBack() {
    if (_boardHistory.isEmpty) {
      unawaited(_goHome());
      return;
    }
    setState(() => _currentBoardId = _boardHistory.removeLast());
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
    if (button.wordType == WordType.folder && button.targetBoardId != null) {
      setState(() {
        _boardHistory.add(_currentBoardId ?? button.boardId);
        _currentBoardId = button.targetBoardId;
      });
      return;
    }
    setState(() => _phrase.add(button));
  }

  void _refresh() {
    ref.invalidate(buttonsProvider(_currentBoardId ?? -1));
    ref.invalidate(boardsProvider);
    setState(() {});
  }

  Future<void> _speak() async {
    final language = ref.read(languageProvider);
    final words = _phrase.map((button) => button.speech(language)).toList();
    if (words.isEmpty) return;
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
    final adultMode = ref.watch(adultModeProvider);
    final editMode = ref.watch(editModeProvider);
    final tapOnRelease = ref.watch(tapOnReleaseProvider);
    final holdDelayMs = ref.watch(holdDelayProvider);

    return Scaffold(
      backgroundColor: adultMode ? const Color(0xFF26323B) : const Color(0xFFF4F6F7),
      body: SafeArea(
        child: boardsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Database error: $error')),
          data: (boards) {
            final home = boards.firstWhere((board) => board.isHome);
            final boardId = _currentBoardId ?? home.id;
            return LayoutBuilder(
              builder: (context, constraints) {
                final landscape = constraints.maxWidth > constraints.maxHeight;
                return Column(
                  children: [
                    _buildUtilityHeader(language, editMode, showBack: boardId != home.id),
                    SizedBox(
                      height: constraints.maxHeight * (landscape ? 0.17 : 0.15),
                      child: _buildSpeechBar(language, adultMode),
                    ),
                    Expanded(
                      child: ref.watch(buttonsProvider(boardId)).when(
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (error, _) => Center(child: Text('Board error: $error')),
                        data: (buttons) => _buildGrid(
                          board: boards.firstWhere((b) => b.id == boardId, orElse: () => home),
                          buttons: buttons,
                          language: language,
                          adultMode: adultMode,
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
            );
          },
        ),
      ),
    );
  }

  Widget _buildUtilityHeader(String language, bool editMode, {bool showBack = false}) {
    return Material(
      color: const Color(0xFF263A43),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            if (showBack)
              IconButton(
                tooltip: 'Back to previous folder',
                onPressed: _goBack,
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
              ),
            IconButton(
              tooltip: 'Home',
              onPressed: _goHome,
              icon: const Icon(Icons.home, color: Colors.white, size: 30),
            ),
            TextButton(
              onPressed: () {
                final nextLanguage = language == 'en' ? 'es' : 'en';
                ref.read(languageProvider.notifier).state = nextLanguage;
                unawaited(AppDatabase.instance.saveSetting('language', nextLanguage));
              },
              child: Text(
                language == 'en' ? '🇬🇧 EN  ⇄  ES 🇪🇸' : '🇪🇸 ES  ⇄  EN 🇬🇧',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: 'Toggle display theme',
              onPressed: () {
                final nextMode = !ref.read(adultModeProvider);
                ref.read(adultModeProvider.notifier).state = nextMode;
                unawaited(AppDatabase.instance.saveSetting('adult_mode', nextMode ? '1' : '0'));
              },
              icon: const Icon(Icons.palette, color: Colors.white),
            ),
            const Spacer(),
            if (editMode) const Chip(label: Text('EDIT MODE')),
            IconButton(
              tooltip: editMode ? 'Lock editing' : 'Caregiver edit mode',
              onPressed: () {
                if (editMode) {
                  ref.read(editModeProvider.notifier).state = false;
                  _refresh();
                } else {
                  _unlockEdit();
                }
              },
              icon: Icon(editMode ? Icons.lock_open : Icons.lock, color: Colors.white),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
              icon: const Icon(Icons.settings, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeechBar(String language, bool adultMode) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5DEE2)),
      ),
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: _speak,
            icon: const Icon(Icons.directions_walk, size: 18),
            label: Text(language == 'es' ? 'Ir' : 'Go'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFA8D8B0),
              foregroundColor: const Color(0xFF14251A),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: () => unawaited(SpeechService.instance.stop()),
            icon: const Icon(Icons.stop_circle, size: 18),
            label: Text(language == 'es' ? 'Parar' : 'Stop'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFED91B2),
              foregroundColor: const Color(0xFF32121F),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: _speak,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_phrase.isEmpty)
                      const Text(
                        'Tap words to build a message',
                        style: TextStyle(color: Colors.black54, fontSize: 18),
                      ),
                    for (var index = 0; index < _phrase.length; index++)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          color: _speakingIndex == index
                              ? const Color(0xFFFFE082)
                              : wordColor(_phrase[index].wordType, adult: adultMode),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          children: [
                            Icon(_iconFor(_phrase[index].iconName), size: 18),
                            const SizedBox(width: 5),
                            Text(
                              _phrase[index].label(language),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          _ActionButton(icon: Icons.volume_up, label: 'Speak', onPressed: _speak),
          _ActionButton(
            icon: Icons.backspace_outlined,
            label: 'Backspace',
            onPressed: () => setState(() {
              if (_phrase.isNotEmpty) _phrase.removeLast();
            }),
          ),
          _ActionButton(
            icon: Icons.clear,
            label: 'Clear',
            onPressed: () => setState(_phrase.clear),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid({
    required AacBoard board,
    required List<AacButton> buttons,
    required String language,
    required bool adultMode,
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

    // Stable keys are retained for the lifetime of each slot.
    _slotActions.clear();

    Widget buildCells({
      required List<int> indices,
      required int columns,
      required double aspectRatio,
      required bool scrollable,
    }) {
      return GridView.builder(
        padding: EdgeInsets.zero,
        physics: scrollable
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        itemCount: indices.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: aspectRatio,
        ),
        itemBuilder: (context, visibleIndex) {
          final index = indices[visibleIndex];
          final button = slots[index];
          final cellKey = _slotKeys.putIfAbsent(index, GlobalKey.new);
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
            adultMode: adultMode,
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
    }

    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final homeBoard = board.isHome;
    final wordIndices = <int>[
      for (var i = 0; i < slots.length; i++)
        if (slots[i]?.wordType != WordType.folder) i,
    ];
    final folderIndices = <int>[
      for (var i = 0; i < slots.length; i++)
        if (slots[i]?.wordType == WordType.folder) i,
    ];
    final showReferenceLayout =
        homeBoard && isLandscape && folderIndices.isNotEmpty;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _activePointers.add(event.pointer);
        _holdTriggered = false;
      },
      onPointerUp: (event) {
        if (tapOnRelease) {
          _activateReleasedPointer(event, holdDelayMs);
        } else {
          _activePointers.remove(event.pointer);
        }
      },
      onPointerCancel: (event) => _activePointers.remove(event.pointer),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (showReferenceLayout) {
              // Reference-inspired landscape board: everyday vocabulary gets
              // the large upper grid; every category folder is grouped in a
              // dedicated two-row strip beneath it (including Food and Places).
              const gap = 8.0;
              const wordColumns = 6;
              const categoryColumns = 5;
              final categorySectionHeight =
                  (constraints.maxHeight * 0.27).clamp(112.0, 170.0);
              final categoryGridHeight = categorySectionHeight - 22;
              final wordSectionHeight =
                  constraints.maxHeight - categorySectionHeight - gap;
              final wordRows = (wordIndices.length / wordColumns).ceil();
              final wordTileWidth =
                  (constraints.maxWidth - (wordColumns - 1) * gap) /
                      wordColumns;
              final wordTileHeight =
                  (wordSectionHeight - (wordRows - 1) * gap) / wordRows;
              final wordRatio =
                  (wordTileWidth / wordTileHeight).clamp(1.15, 2.15);
              final categoryTileWidth =
                  (constraints.maxWidth - (categoryColumns - 1) * gap) /
                      categoryColumns;
              final categoryTileHeight =
                  (categoryGridHeight - gap) / 2;
              final categoryRatio =
                  (categoryTileWidth / categoryTileHeight).clamp(1.1, 2.2);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: buildCells(
                      indices: wordIndices,
                      columns: wordColumns,
                      aspectRatio: wordRatio,
                      scrollable: false,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: categorySectionHeight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 17,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.folder_open,
                                size: 16,
                                color: Color(0xFF9B642B),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                language == 'es' ? 'CATEGORÍAS' : 'CATEGORIES',
                                style: const TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF52636A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: buildCells(
                            indices: folderIndices,
                            columns: categoryColumns,
                            aspectRatio: categoryRatio,
                            scrollable: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            // Portrait mode keeps the complete vocabulary reachable by
            // scrolling. Landscape sub-boards retain their configured grid.
            final columns = homeBoard
                ? (constraints.maxWidth < 900 ? 4 : 6)
                : board.gridColumns.clamp(2, 6).toInt();
            final tileWidth =
                (constraints.maxWidth - (columns - 1) * 8) / columns;
            final rows = (slots.length / columns).ceil();
            final tileHeight =
                (constraints.maxHeight - (rows - 1) * 8) / rows;
            final ratio = homeBoard && columns == 4
                ? 1.08
                : (tileWidth / tileHeight).clamp(0.72, 1.35).toDouble();

            return buildCells(
              indices: List<int>.generate(slots.length, (index) => index),
              columns: columns,
              aspectRatio: ratio,
              scrollable: true,
            );
          },
        ),
      ),
    );
  }

  Widget _buildBackupActions() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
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
                _phrase.clear();
                _currentBoardId = await AppDatabase.instance.homeBoardId();
                ref.invalidate(boardsProvider);
                ref.invalidate(buttonsProvider(_currentBoardId!));
                await _loadPersistedSettings();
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
        const Spacer(),
        TextButton(
          onPressed: () {
            ref.read(editModeProvider.notifier).state = false;
            _refresh();
          },
          child: const Text('Lock editing'),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filled(
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
        ),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    ),
  );
}

class _GridCell extends StatefulWidget {
  const _GridCell({
    required this.cellKey,
    required this.button,
    required this.language,
    required this.adultMode,
    required this.editMode,
    required this.tapOnRelease,
    required this.onTap,
    required this.onLongHold,
  });

  final GlobalKey cellKey;
  final AacButton? button;
  final String language;
  final bool adultMode, editMode, tapOnRelease;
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
            color: item == null || item.wordType == WordType.folder
                ? Colors.white
                : wordColor(item.wordType, adult: widget.adultMode),
            borderRadius: BorderRadius.circular(widget.adultMode ? 9 : 11),
            border: Border.all(
              color: item?.wordType == WordType.folder
                  ? const Color(0xFFE38B45)
                  : const Color(0xFF52636A).withValues(alpha: 0.28),
              width: item?.wordType == WordType.folder ? 2.2 : 1.2,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x10000000), blurRadius: 3, offset: Offset(0, 2)),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: item == null
                    ? Icon(
                        widget.editMode ? Icons.add : Icons.circle_outlined,
                        color: Colors.black26,
                        size: 26,
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8, left: 6, right: 6),
                              child: item.customImagePath == null
                                  ? Icon(_iconFor(item.iconName), size: item.wordType == WordType.folder ? 50 : (widget.adultMode ? 42 : 56), color: Colors.black87)
                                  : FutureBuilder(
                                      future: ImageStorage.instance.resolve(item.customImagePath),
                                      builder: (context, snapshot) {
                                        final file = snapshot.data;
                                        if (file == null) {
                                          return Icon(_iconFor(item.iconName), size: widget.adultMode ? 42 : 56);
                                        }
                                        return Image.file(file, fit: BoxFit.contain);
                                      },
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(3, 2, 3, 8),
                            child: Text(
                              item.label(widget.language),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: item.wordType == WordType.folder ? (widget.adultMode ? 13 : 15) : (widget.adultMode ? 15 : 19),
                                fontWeight: item.wordType == WordType.folder ? FontWeight.w800 : (widget.adultMode ? FontWeight.w600 : FontWeight.w800),
                                color: item.wordType == WordType.folder ? const Color(0xFF80511F) : Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              if (item?.wordType == WordType.folder)
                const Positioned(
                  top: 4,
                  right: 5,
                  child: Icon(Icons.folder, size: 19, color: Color(0xFFB77932)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconFor(String name) {
  const icons = <String, IconData>{
    'person': Icons.person, 'favorite': Icons.favorite, 'add-circle': Icons.add_circle,
    'woman': Icons.person, 'man': Icons.person_outline, 'child-care': Icons.child_care,
    'child-friendly': Icons.child_friendly, 'boy': Icons.person, 'girl': Icons.person_outline,
    'directions-run': Icons.directions_run, 'login': Icons.login, 'visibility': Icons.visibility,
    'hearing': Icons.hearing, 'bedtime': Icons.bedtime, 'door-front': Icons.door_front_door,
    'category': Icons.category, 'menu-book': Icons.menu_book, 'phone-android': Icons.phone_android,
    'tablet': Icons.tablet, 'sports-soccer': Icons.sports_soccer, 'checkroom': Icons.checkroom,
    'steps': Icons.directions_walk, 'shopping-bag': Icons.shopping_bag, 'music-note': Icons.music_note,
    'tv': Icons.tv, 'key': Icons.key, 'chair': Icons.chair, 'mood-bad': Icons.mood_bad,
    'sentiment-very-dissatisfied': Icons.sentiment_very_dissatisfied, 'celebration': Icons.celebration,
    'self-improvement': Icons.self_improvement, 'psychology': Icons.psychology,
    'sentiment-neutral': Icons.sentiment_neutral, 'sentiment-surprised': Icons.sentiment_very_satisfied,
    'palette': Icons.palette, 'zoom-out-map': Icons.zoom_out_map, 'zoom-in-map': Icons.zoom_in_map,
    'local-fire-department': Icons.local_fire_department, 'ac-unit': Icons.ac_unit,
    'thumb-up': Icons.thumb_up, 'thumb-down': Icons.thumb_down, 'speed': Icons.speed,
    'slow-motion-video': Icons.slow_motion_video, 'drag-handle': Icons.drag_handle,
    'auto-awesome': Icons.auto_awesome, 'sentiment-sad': Icons.sentiment_dissatisfied,
    'help-outline': Icons.help_outline, 'heart-broken': Icons.heart_broken, 'hourglass-empty': Icons.hourglass_empty,
    'replay': Icons.replay, 'accessibility-new': Icons.accessibility_new, 'face': Icons.face,
    'back-hand': Icons.back_hand, 'footprint': Icons.directions_walk, 'stomach': Icons.sick,
    'healing': Icons.healing, 'wash': Icons.cleaning_services, 'schedule': Icons.schedule, 'update': Icons.update,
    'today': Icons.today, 'event': Icons.event, 'history': Icons.history, 'wb-sunny': Icons.wb_sunny,
    'wb-cloudy': Icons.wb_cloudy, 'hourglass-top': Icons.hourglass_top, 'done-all': Icons.done_all,
    'stop-circle': Icons.stop_circle, 'directions-walk': Icons.directions_walk,
    'help': Icons.help, 'check-circle': Icons.check_circle, 'cancel': Icons.cancel,
    'restaurant': Icons.restaurant, 'local-drink': Icons.local_drink,
    'favorite-border': Icons.favorite_border, 'mood': Icons.mood,
    'person-outline': Icons.person_outline, 'groups': Icons.groups,
    'handshake': Icons.handshake, 'change-circle': Icons.change_circle,
    'sentiment-satisfied': Icons.sentiment_satisfied,
    'sentiment-dissatisfied': Icons.sentiment_dissatisfied,
    'waving-hand': Icons.waving_hand, 'volunteer-activism': Icons.volunteer_activism,
    'wc': Icons.wc, 'restaurant-menu': Icons.restaurant_menu, 'place': Icons.place,
    'toys': Icons.toys, 'apple': Icons.apple, 'eco': Icons.eco,
    'bakery-dining': Icons.bakery_dining, 'water-drop': Icons.water_drop,
    'rice-bowl': Icons.rice_bowl, 'lunch-dining': Icons.lunch_dining,
    'cookie': Icons.cookie, 'home': Icons.home, 'school': Icons.school,
    'park': Icons.park, 'store': Icons.store, 'local-hospital': Icons.local_hospital,
    'elderly': Icons.elderly,
  };
  return icons[name] ?? Icons.image;
}
