import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/aac_board.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/fitzgerald_colors.dart';
import '../../backup/services/backup_service.dart';
import '../../caregiver/presentation/edit_button_sheet.dart';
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
  final List<AacButton> _phrase = <AacButton>[];
  int _speakingIndex = -1;

  Future<void> _goHome() async {
    final id = await AppDatabase.instance.homeBoardId();
    if (mounted) setState(() => _currentBoardId = id);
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
      setState(() => _currentBoardId = button.targetBoardId);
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
    await SpeechService.instance.speakSequence(words, language, (index) {
      if (mounted) setState(() => _speakingIndex = index);
    });
  }

  Future<void> _unlockEdit() async {
    final controller = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Caregiver unlock'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(labelText: '4-digit PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (pin == '1234' && mounted) {
      ref.read(editModeProvider.notifier).state = true;
      _refresh();
    } else if (pin != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect PIN')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final boardsAsync = ref.watch(boardsProvider);
    final language = ref.watch(languageProvider);
    final adultMode = ref.watch(adultModeProvider);
    final editMode = ref.watch(editModeProvider);

    return Scaffold(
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
                    _buildUtilityHeader(language, editMode),
                    SizedBox(
                      height: constraints.maxHeight * (landscape ? 0.21 : 0.20),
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
                          landscape: landscape,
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

  Widget _buildUtilityHeader(String language, bool editMode) {
    return Material(
      color: const Color(0xFF263A43),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Home',
              onPressed: _goHome,
              icon: const Icon(Icons.home, color: Colors.white, size: 30),
            ),
            TextButton(
              onPressed: () {
                ref.read(languageProvider.notifier).state =
                    language == 'en' ? 'es' : 'en';
              },
              child: Text(
                language == 'en' ? '🇬🇧 EN  ⇄  ES 🇪🇸' : '🇪🇸 ES  ⇄  EN 🇬🇧',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: 'Toggle display theme',
              onPressed: () {
                ref.read(adultModeProvider.notifier).state = !ref.read(adultModeProvider);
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
            label: 'Undo',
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
    required bool landscape,
  }) {
    final slots = List<AacButton?>.filled(board.slotCount, null);
    for (final button in buttons) {
      if (button.positionIndex >= 0 && button.positionIndex < slots.length) {
        slots[button.positionIndex] = button;
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: slots.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: board.gridColumns,
          crossAxisSpacing: 7,
          mainAxisSpacing: 7,
          childAspectRatio: landscape ? 1.18 : 0.92,
        ),
        itemBuilder: (context, index) {
          final button = slots[index];
          return _GridCell(
            button: button,
            language: language,
            adultMode: adultMode,
            editMode: editMode,
            onTap: () async {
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
            },
            onLongPress: _unlockEdit,
          );
        },
      ),
    );
  }

  Widget _buildBackupActions() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
    child: Row(
      children: [
        FilledButton.icon(
          onPressed: BackupService.exportBackup,
          icon: const Icon(Icons.upload_file),
          label: const Text('Export ZIP'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () async {
            try {
              await BackupService.importBackup();
            } on UnsupportedError catch (error) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error.message ?? 'Import is not ready')),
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

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.button, required this.language, required this.adultMode,
    required this.editMode, required this.onTap, required this.onLongPress,
  });
  final AacButton? button;
  final String language;
  final bool adultMode, editMode;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final item = button;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: item == null
              ? Colors.white.withValues(alpha: 0.65)
              : wordColor(item.wordType, adult: adultMode),
          borderRadius: BorderRadius.circular(adultMode ? 12 : 18),
          border: Border.all(color: const Color(0xFF52636A).withValues(alpha: 0.28), width: 1.2),
          boxShadow: const [
            BoxShadow(color: Color(0x10000000), blurRadius: 3, offset: Offset(0, 2)),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: item == null
                  ? Icon(editMode ? Icons.add : Icons.circle_outlined, color: Colors.black26, size: 26)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_iconFor(item.iconName), size: adultMode ? 27 : 37, color: Colors.black87),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            item.label(language),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: adultMode ? 15 : 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (item?.wordType == WordType.folder)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(Icons.folder, size: 22, color: Color(0xFF8A641E)),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(String name) {
  const icons = <String, IconData>{
    'person': Icons.person, 'favorite': Icons.favorite, 'add-circle': Icons.add_circle,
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
