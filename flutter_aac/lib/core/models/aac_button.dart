enum WordType { pronoun, verb, noun, adjective, social, folder, question, littleWord }

extension WordTypeCodec on WordType {
  String get dbValue => name;
  static WordType fromDb(String value) =>
      WordType.values.firstWhere((e) => e.name == value, orElse: () => WordType.noun);
}

class AacButton {
  const AacButton({
    required this.id, required this.boardId, required this.positionIndex,
    required this.labelEn, required this.labelEs, required this.speechTextEn,
    required this.speechTextEs, required this.iconName, required this.wordType,
    this.customImagePath, this.targetBoardId,
  });
  final int? id;
  final int boardId;
  final int positionIndex;
  final String labelEn, labelEs, speechTextEn, speechTextEs, iconName;
  final String? customImagePath;
  final WordType wordType;
  final int? targetBoardId;

  String label(String language) => language == 'es' ? labelEs : labelEn;
  String speech(String language) => language == 'es' ? speechTextEs : speechTextEn;

  bool get isFolder => wordType == WordType.folder && targetBoardId != null;

  /// A word typed on the keyboard rather than taken from a board. It carries no
  /// database identity and is never persisted.
  factory AacButton.typed(String text) => AacButton(
        id: null,
        boardId: -1,
        positionIndex: -1,
        labelEn: text,
        labelEs: text,
        speechTextEn: text,
        speechTextEs: text,
        iconName: 'keyboard',
        wordType: WordType.littleWord,
      );

  Map<String, Object?> toMap() => {
    'id': id, 'board_id': boardId, 'position_index': positionIndex,
    'label_en': labelEn, 'label_es': labelEs,
    'speech_text_en': speechTextEn, 'speech_text_es': speechTextEs,
    'icon_name': iconName, 'custom_image_path': customImagePath,
    'word_type': wordType.dbValue, 'target_board_id': targetBoardId,
  };

  factory AacButton.fromMap(Map<String, Object?> map) => AacButton(
    id: map['id'] as int?,
    boardId: map['board_id'] as int,
    positionIndex: map['position_index'] as int,
    labelEn: map['label_en'] as String,
    labelEs: map['label_es'] as String,
    speechTextEn: map['speech_text_en'] as String,
    speechTextEs: map['speech_text_es'] as String,
    iconName: map['icon_name'] as String? ?? 'circle',
    customImagePath: map['custom_image_path'] as String?,
    wordType: WordTypeCodec.fromDb(map['word_type'] as String),
    targetBoardId: map['target_board_id'] as int?,
  );
}
