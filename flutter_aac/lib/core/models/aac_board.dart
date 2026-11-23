class AacBoard {
  const AacBoard({
    required this.id, required this.name, required this.gridColumns,
    required this.gridRows, required this.isHome,
  });
  final int id;
  final String name;
  final int gridColumns, gridRows;
  final bool isHome;
  int get slotCount => gridColumns * gridRows;

  factory AacBoard.fromMap(Map<String, Object?> map) => AacBoard(
    id: map['id'] as int,
    name: map['name'] as String,
    gridColumns: map['grid_columns'] as int,
    gridRows: map['grid_rows'] as int? ?? 4,
    isHome: (map['is_home'] as int) == 1,
  );
}
