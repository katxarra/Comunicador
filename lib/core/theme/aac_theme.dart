import 'package:flutter/material.dart';

import 'aac_metrics.dart';
import 'aac_palette.dart';

/// Fixed dimensions of the surrounding chrome. Tile size, gap and radius are
/// not here: they belong to [AacMetrics], because they change with the level.
abstract final class AacDims {
  /// Margin around the sentence bar and the grid.
  static const double pageInset = 8;

  /// Height of the white sentence bar at the top of the screen.
  static const double sentenceBarHeight = 68;

  /// Height of the light board bar under the sentence bar.
  static const double navBarHeight = 46;

  /// Height of the bottom toolbar.
  static const double toolbarHeight = 52;

  /// Minimum touch target, following the Android accessibility guidance.
  static const double minTouchTarget = 48;

  static const BorderRadius barBorderRadius =
      BorderRadius.all(Radius.circular(14));
}

/// Structural surfaces, drawn from the palette so the bars and the board never
/// disagree about what "grey" or "ink" means.
abstract final class AacChrome {
  static const Color surface = AacPalette.sentenceBar;
  static const Color bar = AacPalette.chrome;
  static const Color barEdge = AacPalette.divider;
  static const Color ink = AacPalette.label;
  static const Color inkSoft = AacPalette.labelMuted;
  static const Color outline = AacPalette.divider;
  static const Color accent = AacPalette.speak;
  static const Color accentSoft = Color(0xFFE6F0EA);
  static const Color speak = AacPalette.speak;
  static const Color stop = AacPalette.stop;
  static const Color attention = Color(0xFF8A6100);
  static const Color attentionSoft = Color(0xFFFFF4D6);

  static AacMetrics metrics(int level) => AacMetrics.forLevel(level);
}

/// Very soft elevation: enough to separate a tile from the page without drawing
/// a grey edge around the pastel.
abstract final class AacShadows {
  static const List<BoxShadow> tile = <BoxShadow>[
    BoxShadow(color: Color(0x11000000), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(color: Color(0x26000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
}

/// App-wide Material 3 theme. The stock defaults are rounder and more purple
/// than a communication board should be, so dialogs, sheets, buttons and
/// sliders are restyled once here and every screen inherits the result.
ThemeData buildAacTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AacPalette.speak,
      surface: AacPalette.sentenceBar,
      brightness: Brightness.light,
    ),
  );
  const buttonRadius = BorderRadius.all(Radius.circular(14));

  return base.copyWith(
    scaffoldBackgroundColor: AacPalette.page,
    textTheme: base.textTheme.copyWith(
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AacPalette.label,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AacPalette.label,
      ),
      bodyMedium: const TextStyle(
        fontSize: 14,
        height: 1.35,
        color: AacPalette.label,
      ),
      labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    iconTheme: const IconThemeData(color: AacPalette.label, size: 22),
    appBarTheme: const AppBarTheme(
      backgroundColor: AacPalette.chrome,
      foregroundColor: AacPalette.label,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AacPalette.label,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AacPalette.page,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AacPalette.page,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AacPalette.label,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14.5,
        height: 1.4,
        color: AacPalette.labelMuted,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xFF2B2B28),
      contentTextStyle: TextStyle(color: Color(0xFFF7F7F5)),
      actionTextColor: Color(0xFF9AD6B0),
      behavior: SnackBarBehavior.floating,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AacPalette.speak,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, AacDims.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AacPalette.label,
        minimumSize: const Size(0, AacDims.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: const BorderSide(color: AacPalette.divider, width: 1.2),
        shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AacPalette.speak,
        minimumSize: const Size(0, AacDims.minTouchTarget),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 6,
      activeTrackColor: AacPalette.speak,
      inactiveTrackColor: AacPalette.divider,
      thumbColor: AacPalette.speak,
      overlayColor: Color(0x1A2E7D4F),
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 20),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : const Color(0xFF8A8A84),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AacPalette.speak
            : AacPalette.divider,
      ),
      trackOutlineColor: const WidgetStatePropertyAll<Color>(
        Colors.transparent,
      ),
    ),
    segmentedButtonTheme: const SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AacPalette.divider,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AacPalette.labelMuted,
      titleTextStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AacPalette.label,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 13,
        height: 1.35,
        color: AacPalette.labelMuted,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AacPalette.speak,
    ),
  );
}

