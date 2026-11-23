enum WordType { pronoun, verb, noun, adjective, social, folder }

WordType wordTypeFromString(String value) => WordType.values.firstWhere(
  (e) => e.name == value, orElse: () => WordType.noun);

class AacButton {
  const AacButton({
    this.id, required this.boardId, required this.positionIndex,
    required this.labelEn, required this.labelEs,
    required this.speechTextEn, required this.speechTextEs,
    required this.iconName, this.customImagePath,
    required this.wordType, this.targetBoardId,
  });

  final int? id;
  final int boardId;
  final int positionIndex;
  final String labelEn, labelEs, speechTextEn, speechTextEs, iconName;
  final String? customImagePath;
  final WordType wordType;
  final int? targetBoardId;

  String label(bool spanish) => spanish ? labelEs : labelEn;
  String speech(bool spanish) => spanish ? speechTextEs : speechTextEn;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'board_id': boardId, 'position_index': positionIndex,
    'label_en': labelEn, 'label_es': labelEs,
    'speech_text_en': speechTextEn, 'speech_text_es': speechTextEs,
    'icon_name': iconName, 'custom_image_path': customImagePath,
    'word_type': wordType.name, 'target_board_id': targetBoardId,
  };

  factory AacButton.fromMap(Map<String, Object?> map) => AacButton(
    id: map['id'] as int?, boardId: map['board_id'] as int,
    positionIndex: map['position_index'] as int,
    labelEn: map['label_en'] as String? ?? '',
    labelEs: map['label_es'] as String? ?? '',
    speechTextEn: map['speech_text_en'] as String? ?? '',
    speechTextEs: map['speech_text_es'] as String? ?? '',
    iconName: map['icon_name'] as String? ?? 'circle',
    customImagePath: map['custom_image_path'] as String?,
    wordType: wordTypeFromString(map['word_type'] as String? ?? 'noun'),
    targetBoardId: map['target_board_id'] as int?,
  );
}
