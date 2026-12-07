class AacBoard {
  const AacBoard({
    required this.id, required this.name, required this.nameEs,
    required this.namePt, required this.gridColumns,
    required this.gridRows, required this.isHome,
  });
  final int id;
  final String name, nameEs, namePt;

  /// Columns and rows the board was authored for. The grid actually drawn comes
  /// from the vocabulary level in `app_settings`; these stay stored so an older
  /// backup, or an external tool, can still read the board's intended shape.
  final int gridColumns, gridRows;
  final bool isHome;

  int get slotCount => gridColumns * gridRows;

  /// Folder names are stored in the three languages; older boards only have
  /// the English one and fall back to it.
  String localizedName(String language) => switch (language) {
        'es' => nameEs.trim().isEmpty ? name : nameEs,
        'pt' => namePt.trim().isEmpty ? name : namePt,
        _ => name,
      };

  factory AacBoard.fromMap(Map<String, Object?> map) => AacBoard(
    id: map['id'] as int,
    name: map['name'] as String,
    nameEs: map['name_es'] as String? ?? '',
    namePt: map['name_pt'] as String? ?? '',
    gridColumns: map['grid_columns'] as int,
    gridRows: map['grid_rows'] as int? ?? 4,
    isHome: (map['is_home'] as int) == 1,
  );
}
