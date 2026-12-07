import 'package:flutter/widgets.dart';

/// One place for every dimension, so the level system has something to scale.
///
/// A level is a whole layout, not a filter: it decides columns, rows, spacing,
/// corner radius and how much the labels shrink. Level 1 is fifteen large
/// targets; level 5 is the full 7×8 wall of words.
class AacMetrics {
  const AacMetrics({
    required this.columns,
    required this.rows,
    required this.gap,
    required this.radius,
    required this.labelScale,
  });

  final int columns;
  final int rows;
  final double gap;
  final double radius;
  final double labelScale;

  static const Map<int, AacMetrics> byLevel = <int, AacMetrics>{
    1: AacMetrics(columns: 3, rows: 5, gap: 10, radius: 14, labelScale: 1.0),
    2: AacMetrics(columns: 4, rows: 6, gap: 8, radius: 12, labelScale: 0.92),
    3: AacMetrics(columns: 5, rows: 7, gap: 7, radius: 11, labelScale: 0.84),
    4: AacMetrics(columns: 6, rows: 8, gap: 6, radius: 10, labelScale: 0.76),
    5: AacMetrics(columns: 7, rows: 8, gap: 5, radius: 9, labelScale: 0.70),
  };

  static const int firstLevel = 1;
  static const int lastLevel = 5;

  static int clampLevel(int level) =>
      level < firstLevel ? firstLevel : (level > lastLevel ? lastLevel : level);

  static AacMetrics forLevel(int level) =>
      byLevel[clampLevel(level)] ?? byLevel[3]!;

  int get slotCount => columns * rows;

  /// Labels shrink with the grid but never below readable.
  double labelSize(double base, TextScaler scaler) =>
      scaler.scale(base * labelScale).clamp(11.0, 34.0);

  /// Human description of a level, used by the caregiver picker.
  String describe() => '$columns×$rows · $slotCount words';
}
