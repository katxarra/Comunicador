import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/aac_button.dart';
import '../theme/aac_metrics.dart';
import '../theme/aac_palette.dart';
import '../theme/aac_theme.dart';

/// Legibility floor for a tile label.
///
/// Below this a learner is guessing at the word, so the tile grows the label
/// band and shrinks the symbol instead of shrinking the text further.
const double kMinTileLabelSize = 10.0;

/// Line height of a tile label, shared with the band-height maths so two lines
/// always fit exactly.
const double kTileLabelLineHeight = 1.05;

/// Largest font size ≤ [base] that fits [label] inside [width] × [height],
/// never below [floor].
///
/// `FittedBox(fit: BoxFit.scaleDown)` cannot hold a floor: it computes its own
/// scale, so a four-column phone tile happily renders a word at 7 px. Measuring
/// with a [TextPainter] and stepping the size down keeps the decision — and the
/// floor — in our own code. Pure function on purpose, so the floor is testable
/// without a render harness.
double fitLabelSize(
  String label,
  double width,
  double height,
  double base, {
  double floor = kMinTileLabelSize,
}) {
  if (label.isEmpty || width <= 0 || height <= 0) return floor;
  for (var size = base; size > floor; size -= 0.5) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: size,
          height: kTileLabelLineHeight,
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 2,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    final fits = painter.height <= height;
    painter.dispose();
    if (fits) return size;
  }
  // Last resort: clamp at the floor and let a third line clip rather than
  // shrinking the word into illegibility.
  return floor;
}

/// One grid tile.
///
/// Flat pastel fill, no outline, soft shadow, and a press state that is only a
/// slight darken plus a small scale. A folder tile uses the darker grey with a
/// white label and a chevron, so it reads as "this leads somewhere" without
/// needing a second colour language.
class AacTile extends StatefulWidget {
  const AacTile({
    super.key,
    required this.metrics,
    this.onTap,
    this.onLongPress,
    this.label,
    this.wordType,
    this.isFolder = false,
    this.isEmpty = false,
    this.editMode = false,
    this.showLabel = true,
    this.symbol,
    this.semanticLabel,
    this.labelBaseSize = 17,
  });

  final AacMetrics metrics;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? label;
  final WordType? wordType;
  final bool isFolder;
  final bool isEmpty;
  final bool editMode;
  final bool showLabel;
  final Widget? symbol;
  final String? semanticLabel;
  final double labelBaseSize;

  @override
  State<AacTile> createState() => _AacTileState();
}

class _AacTileState extends State<AacTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final type = widget.wordType;
    final fill = widget.isEmpty
        ? (widget.editMode ? AacPalette.editFill : AacPalette.chrome)
        : AacPalette.forType(
            type?.name ?? 'noun',
            isFolder: widget.isFolder,
          );
    final labelColor = widget.isEmpty
        ? AacPalette.labelMuted
        : AacPalette.labelForType(
            type?.name ?? 'noun',
            isFolder: widget.isFolder,
          );
    final radius = BorderRadius.circular(widget.metrics.radius);

    return Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.label ?? '',
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 70),
          child: GestureDetector(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                borderRadius: radius,
                boxShadow: widget.isEmpty ? null : AacShadows.tile,
              ),
              child: Stack(
                children: [
                  if (_pressed)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AacPalette.pressOverlay,
                          borderRadius: radius,
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: widget.isEmpty
                        ? Center(
                            child: widget.editMode
                                ? Icon(
                                    Icons.add_rounded,
                                    size: widget.metrics.radius * 1.6,
                                    color: AacPalette.labelMuted,
                                  )
                                : const SizedBox.shrink(),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final showLabel =
                                  widget.showLabel &&
                                  (widget.label ?? '').isNotEmpty;
                              // The word gets room for two lines at its full
                              // size *before* anything is allowed to shrink: the
                              // symbol concedes space first, so a four-column
                              // phone tile still prints "Necesito" legibly
                              // instead of scaling it down to 7 px.
                              final baseLabelSize = math.max(
                                kMinTileLabelSize,
                                widget.metrics.labelSize(
                                  widget.labelBaseSize,
                                  MediaQuery.textScalerOf(context),
                                ),
                              );
                              // Two lines at the base size, but never more than
                              // 34 % of the tile: the symbol is the label a
                              // non-reader actually uses, so it keeps the space.
                              final bandCeiling = math.max(
                                12.0,
                                constraints.maxHeight - 12,
                              );
                              final labelBand = math
                                  .min(
                                    baseLabelSize * 2 * kTileLabelLineHeight,
                                    math.min(
                                      constraints.maxHeight * 0.34,
                                      bandCeiling,
                                    ),
                                  )
                                  .clamp(12.0, 56.0);
                              final maxLabelWidth =
                                  (constraints.maxWidth - 8).clamp(
                                    8.0,
                                    double.infinity,
                                  );
                              return Padding(
                                padding: EdgeInsets.all(
                                  widget.metrics.gap * 0.6,
                                ),
                                child: Column(
                                  children: [
                                    if (widget.symbol != null)
                                      Expanded(child: widget.symbol!),
                                    if (showLabel)
                                      SizedBox(
                                        height: labelBand,
                                        child: Center(
                                          // The size comes from fitLabelSize,
                                          // so no FittedBox can shrink it below
                                          // the 10 px floor.
                                          child: Text(
                                            widget.label!,
                                            textAlign: TextAlign.center,
                                            softWrap: true,
                                            maxLines: 2,
                                            style: TextStyle(
                                              color: labelColor,
                                              fontWeight: FontWeight.w700,
                                              fontSize: fitLabelSize(
                                                widget.label!,
                                                maxLabelWidth,
                                                labelBand,
                                                baseLabelSize,
                                              ),
                                              height: kTileLabelLineHeight,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (widget.isFolder)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AacPalette.folderLabel.withAlpha(220),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
