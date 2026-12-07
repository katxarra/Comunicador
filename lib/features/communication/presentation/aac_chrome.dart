import 'package:flutter/material.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/aac_palette.dart';

/// The single 48 px bar between the sentence bar and the board.
///
/// One bar does the whole job: Back (inside a folder), the board name in the
/// middle (it opens the board picker), and the three tools that have no other
/// home — Type, Edit and Settings. Speak is the sentence bar's green button and
/// "home" is this title, so neither is repeated here.
class BoardNavBar extends StatelessWidget {
  const BoardNavBar({
    super.key,
    required this.title,
    required this.language,
    required this.canGoBack,
    required this.editing,
    required this.onBack,
    required this.onTitleTap,
    required this.onType,
    required this.onEditToggle,
    required this.onSettings,
  });

  final String title;
  final String language;
  final bool canGoBack;
  final bool editing;
  final VoidCallback onBack;
  final VoidCallback onTitleTap;
  final VoidCallback onType;
  final VoidCallback onEditToggle;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      color: AacPalette.chrome,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: canGoBack
                ? IconButton(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AacPalette.label,
                    tooltip: tr(language, 'Back'),
                    iconSize: 22,
                  )
                : null,
          ),
          IconButton(
            onPressed: onType,
            icon: const Icon(Icons.keyboard_rounded),
            color: AacPalette.labelMuted,
            tooltip: tr(language, 'Type'),
            iconSize: 22,
          ),
          Expanded(
            child: GestureDetector(
              onTap: onTitleTap,
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AacPalette.label,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 18,
                    color: AacPalette.labelMuted,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onEditToggle,
            icon: Icon(
              editing ? Icons.lock_open_rounded : Icons.edit_rounded,
            ),
            color: editing ? AacPalette.speak : AacPalette.labelMuted,
            tooltip: tr(language, editing ? 'Lock' : 'Edit'),
            iconSize: 22,
          ),
          IconButton(
            onPressed: onSettings,
            icon: const Icon(Icons.settings_rounded),
            color: AacPalette.labelMuted,
            tooltip: tr(language, 'Settings'),
            iconSize: 22,
          ),
        ],
      ),
    );
  }
}