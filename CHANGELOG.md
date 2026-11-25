- Cache prepared full AAC phrases (up to 240 characters) so pressing Speak reuses the generated waveform instead of synthesizing longer messages a second time; start background preparation after a shorter 120 ms pause.
- Pre-generate the current AAC phrase after a short pause while the message is being built, reducing the wait after pressing Speak.
- Add distinct built-in offline symbols for common AAC concepts when a button has no custom pictogram, while retaining category fallback for unmapped concepts.
- Fix LRU speech-cache accounting when a waveform key is regenerated, preventing stale sample counts from evicting useful AAC utterances too early.
- Localize the home-board category rail heading and board count in English, Portuguese and Spanish, matching the selected app language.
- Add screen-reader labels and button roles to AAC vocabulary and category tiles so assistive technology announces both the visible word and its spoken phrase.
- Phrase builder now automatically scrolls to the newest selected word and uses larger touch targets for phrase tokens and playback controls.
- Keep phrase playback, stop and clear actions together in the phrase strip; remove duplicate Speak/Clear actions from the top navigation toolbar.
- Refine AAC tile proportions for a more balanced landscape grid and allow two-line vocabulary labels to remain readable without truncation.
- AAC tiles now prefer their individual concept symbols instead of reusing generic category-only drawings, improving recognition across everyday vocabulary.
- Consolidate Home, Back, Speak, Clear, Type, Settings and Edit into a compact high-contrast top toolbar; remove duplicate controls from below the board.
- Correct category heading contrast for the light landscape board.
- Cache up to 16 short, recently used AAC utterance waveforms (bounded to about 4 MB) by language, speaker and speech rate, avoiding repeated neural inference for frequently tapped words.
- Warm up the bundled offline neural TTS model before marking speech as ready, reducing first-utterance startup latency while retaining the stable synchronous JNI inference path.

## Unreleased
- Reworked the landscape home board toward the reference AAC layout: seven-column vocabulary grid, seven-column category rail, larger pictogram area, and a light screen background with adjusted contrast.

# Changelog

## Unreleased

- Added descriptive TalkBack labels to phrase tokens and the speak, stop and clear controls in the AAC phrase bar, in Spanish, English and Portuguese.

- Hardened Spanish phrase rendering so moving the selected subject preserves every other phrase token, even if token IDs are duplicated; added a regression test.

- Completed Spanish, English and Portuguese localisation for board-category links, new-button defaults and delete-confirmation messages in the caregiver editor.

- Localised the caregiver board editor and button editing dialogs in Spanish, English and Portuguese.

- Localised category management and category naming dialogs in Spanish, English and Portuguese.

- Added a selected-pictogram preview in the caregiver editor, including a clear action before saving.

- Added a searchable pictogram picker so caregivers can find concepts by label or category instead of scrolling through the full library.

- Added a localized preview button for the currently selected built-in neural voice in settings.
- Expanded English and Portuguese translations across voice, board layout, speech speed, volume, backup and restore settings.
- Clarified that the current Supertonic speaker styles are general presets, not age-trained voices; age-specific and imported voices remain future work.

- Added Portuguese (pt) as a selectable app language alongside Spanish and English.
- Added Portuguese translations for the built-in AAC boards, category titles, phrase controls, message composer and core settings.
- Extended saved language preferences and the offline Supertonic 3 speech configuration to Portuguese.
- Kept Spanish grammar conjugation scoped to Spanish; English and Portuguese phrases are not passed through the Spanish conjugation rules.
- English and Portuguese speech use the existing bundled offline neural TTS model; physical-device pronunciation checks are still required.

- Documented the PC voice-training workflow and a proposed portable `.aacvoice` pack for offline import. Android import and custom-model inference are planned, not implemented yet.
