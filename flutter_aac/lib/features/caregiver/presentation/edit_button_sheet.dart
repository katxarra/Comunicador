import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/widgets/pictogram_view.dart';
import '../../communication/providers/communication_providers.dart';
import '../services/image_storage.dart';

class EditButtonSheet extends ConsumerStatefulWidget {
  const EditButtonSheet({super.key, this.button, this.boardId, this.positionIndex});
  final AacButton? button;
  final int? boardId, positionIndex;
  @override
  ConsumerState<EditButtonSheet> createState() => _EditButtonSheetState();
}

class _EditButtonSheetState extends ConsumerState<EditButtonSheet> {
  late final TextEditingController en, es, speechEn, speechEs;
  late WordType type;
  late String iconName;
  String? imagePath;
  int? targetBoardId;
  bool saving = false;

  static final List<String> iconChoices =
      PictogramManifest.slugs.toList(growable: false)..sort();

  @override
  void initState() {
    super.initState();
    final b = widget.button;
    en = TextEditingController(text: b?.labelEn ?? '');
    es = TextEditingController(text: b?.labelEs ?? '');
    speechEn = TextEditingController(text: b?.speechTextEn ?? '');
    speechEs = TextEditingController(text: b?.speechTextEs ?? '');
    type = b?.wordType ?? WordType.noun;
    iconName = iconChoices.contains(b?.iconName) ? b!.iconName : iconChoices.first;
    imagePath = b?.customImagePath;
    targetBoardId = b?.targetBoardId;
  }

  @override
  void dispose() {
    en.dispose();
    es.dispose();
    speechEn.dispose();
    speechEs.dispose();
    super.dispose();
  }

  Future<void> pick(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null) return;
      final managedPath = await ImageStorage.instance.storePickedImage(picked);
      if (mounted) setState(() => imagePath = managedPath);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add image: $error')),
        );
      }
    }
  }

  Future<void> save() async {
    if (en.text.trim().isEmpty || es.text.trim().isEmpty || saving) return;
    if (type == WordType.folder && targetBoardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a destination board for this folder')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      final original = widget.button;
      final board = original?.boardId ?? widget.boardId!;
      await AppDatabase.instance.saveButton(AacButton(
        id: original?.id,
        boardId: board,
        positionIndex: original?.positionIndex ?? widget.positionIndex!,
        labelEn: en.text.trim(),
        labelEs: es.text.trim(),
        speechTextEn: speechEn.text.trim().isEmpty ? en.text.trim() : speechEn.text.trim(),
        speechTextEs: speechEs.text.trim().isEmpty ? es.text.trim() : speechEs.text.trim(),
        iconName: iconName,
        customImagePath: imagePath,
        wordType: type,
        targetBoardId: type == WordType.folder ? targetBoardId : null,
      ));
      ref.invalidate(buttonsProvider(board));
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save button: $error')),
        );
      }
    }
  }

  Future<void> _delete() async {
    final target = widget.button;
    if (target == null || target.id == null || saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear this slot?'),
        content: Text(
          '"${target.labelEn}" will be removed and its slot left empty, '
          'ready for a new word.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear slot'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => saving = true);
    try {
      await AppDatabase.instance.deleteButton(target.id!);
      ref.invalidate(buttonsProvider(target.boardId));
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not clear the button: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.viewInsetsOf(context).bottom + 20),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.button == null ? 'Create AAC button' : 'Edit AAC button',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          TextField(controller: en, decoration: const InputDecoration(labelText: 'English label')),
          TextField(controller: es, decoration: const InputDecoration(labelText: 'Spanish label')),
          TextField(controller: speechEn, decoration: const InputDecoration(labelText: 'English speech text (optional)')),
          TextField(controller: speechEs, decoration: const InputDecoration(labelText: 'Spanish speech text (optional)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: iconName,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pictogram'),
            items: iconChoices.map((value) => DropdownMenuItem(
              value: value,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: Pictogram(slug: value, iconSize: 22),
                  ),
                  const SizedBox(width: 10),
                  Text(value),
                ],
              ),
            )).toList(),
            onChanged: (value) =>
                setState(() => iconName = value ?? iconChoices.first),
          ),
          DropdownButtonFormField<WordType>(
            value: type,
            decoration: const InputDecoration(labelText: 'Word type / Fitzgerald colour'),
            items: WordType.values.map((value) => DropdownMenuItem(value: value, child: Text(value.name))).toList(),
            onChanged: (value) => setState(() => type = value ?? WordType.noun),
          ),
          if (type == WordType.folder)
            FutureBuilder(
              future: AppDatabase.instance.boards(),
              builder: (context, snapshot) {
                final boards = snapshot.data ?? [];
                return DropdownButtonFormField<int>(
                  value: boards.any((board) => board.id == targetBoardId) ? targetBoardId : null,
                  decoration: const InputDecoration(labelText: 'Destination board'),
                  items: boards
                      .where((board) => board.id != (widget.button?.boardId ?? widget.boardId))
                      .map((board) => DropdownMenuItem(value: board.id, child: Text(board.name)))
                      .toList(),
                  onChanged: (value) => setState(() => targetBoardId = value),
                );
              },
            ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () => pick(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Camera'),
            ),
            OutlinedButton.icon(
              onPressed: () => pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Gallery'),
            ),
            if (imagePath != null)
              TextButton.icon(
                onPressed: () => setState(() => imagePath = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove photo'),
              ),
          ]),
          if (imagePath != null)
            FutureBuilder(
              future: ImageStorage.instance.resolve(imagePath),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) return const Text('Image selected');
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(file, height: 100, fit: BoxFit.contain),
                  ),
                );
              },
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Saving…' : 'Save button'),
          ),
          if (widget.button != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Clear this slot'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red[700]),
              ),
            ),
        ],
      ),
    ),
  );
}

