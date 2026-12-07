import 'package:flutter/material.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/models/aac_button.dart';
import '../../../core/theme/aac_palette.dart';

/// White sentence bar: every assembled word is a chip with its own ×, the round
/// green button speaks the sentence and toggles to Stop, and the bin clears it.
class SentenceBar extends StatelessWidget {
  const SentenceBar({
    super.key,
    required this.words,
    required this.language,
    required this.speaking,
    required this.onRemoveAt,
    required this.onSpeakToggle,
    required this.onClear,
    required this.onBackspace,
    this.speakingIndex = -1,
  });

  final List<AacButton> words;
  final String language;
  final bool speaking;

  /// Word currently being spoken, so the sentence shows where the voice is.
  final int speakingIndex;
  final ValueChanged<int> onRemoveAt;
  final VoidCallback onSpeakToggle;
  final VoidCallback onClear;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      decoration: const BoxDecoration(
        color: AacPalette.sentenceBar,
        border: Border(bottom: BorderSide(color: AacPalette.divider)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      child: Row(
        children: [
          // Chips get every pixel that the fixed controls do not use, which is
          // what lets a phone show more than two words.
          Expanded(
            child: words.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr(language, 'Tap words to build a sentence'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AacPalette.labelMuted,
                        fontSize: 15,
                      ),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: words.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) => _WordChip(
                      label: words[index].label(language),
                      removeLabel: trArgs(language, 'Remove {word}', {
                        'word': words[index].label(language),
                      }),
                      highlighted: speakingIndex == index,
                      onRemove: () => onRemoveAt(index),
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: words.isEmpty ? null : onBackspace,
              // Tap removes the last word, long press clears the sentence: the
              // bin got its own button before and cost the chips a quarter of
              // the strip.
              onLongPress: words.isEmpty ? null : onClear,
              icon: const Icon(Icons.backspace_outlined),
              iconSize: 20,
              color: AacPalette.labelMuted,
              tooltip: tr(language, 'Delete last word'),
            ),
          ),
          const SizedBox(width: 4),
          _SpeakButton(
            speaking: speaking,
            enabled: words.isNotEmpty,
            label: tr(language, speaking ? 'Stop' : 'Speak'),
            onTap: onSpeakToggle,
          ),
        ],
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({
    required this.label,
    required this.removeLabel,
    required this.highlighted,
    required this.onRemove,
  });

  final String label;
  final String removeLabel;
  final bool highlighted;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AacPalette.littleWord,
        borderRadius: BorderRadius.circular(9),
        border: highlighted
            ? Border.all(color: AacPalette.speak, width: 2)
            : null,
      ),
      padding: const EdgeInsets.fromLTRB(11, 6, 4, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AacPalette.label,
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
          const SizedBox(width: 2),
          Semantics(
            button: true,
            label: removeLabel,
            child: InkResponse(
              onTap: onRemove,
              radius: 14,
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: AacPalette.labelMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({
    required this.speaking,
    required this.enabled,
    required this.label,
    required this.onTap,
  });

  final bool speaking;
  final bool enabled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Green even when there is nothing to say — muted instead of grey, so the
    // Speak control keeps a recognisable identity on an empty board.
    final fill = enabled
        ? (speaking ? AacPalette.stop : AacPalette.speak)
        : AacPalette.speak.withAlpha(90);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: fill,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              speaking ? Icons.stop_rounded : Icons.volume_up_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
