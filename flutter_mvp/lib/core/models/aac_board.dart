class AacBoard {
  const AacBoard({this.id, required this.name, required this.gridColumns, this.isHome = false});
  final int? id;
  final String name;
  final int gridColumns;
  final bool isHome;
  int get capacity => gridColumns == 4 ? 12 : gridColumns == 6 ? 24 : 48;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id, 'name': name, 'grid_columns': gridColumns,
    'is_home': isHome ? 1 : 0,
  };

  factory AacBoard.fromMap(Map<String, Object?> map) => AacBoard(
    id: map['id'] as int?, name: map['name'] as String,
    gridColumns: map['grid_columns'] as int,
    isHome: (map['is_home'] as int? ?? 0) == 1,
  );
}
