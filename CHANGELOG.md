# Development log

This file records the implementation state so work can resume without relying on chat history.

## 2026-12-07 — More symbols, a real voice picker and pitch

### Added
- **26 more ARASAAC symbols** (160 total, `Downloaded: 26 / missing: 0`):
  finished, hungry, thirsty, hurt, hello, goodbye, up, down, out, off, sleepy,
  warm, new, old, shoes, coat, teddy, ball, music, phone, train, plane, dog,
  cat, bird, fish. They are available to caregiver-created buttons and render
  through the same 384 px / 98 % fill pipeline as everything else.
- **Voice picker.** Settings → Voice lists the voices actually installed on this
  tablet for the current language (offline first, closest locale first, online
  ones labelled) and lets the caregiver pin one or return to automatic. The
  choice persists as `tts_voice_name` / `tts_voice_locale` and is re-applied at
  start-up; a pinned voice is never silently replaced by the auto-selection.
- **Voice pitch.** `SpeechService.setPitch` plus a 60–160 % slider, persisted as
  `speech_pitch`. Pitch matters for AAC because the voice is meant to sound like
  the person using the board, not like a narrator.
- `pinnedVoiceProvider` keeps the Settings subtitle reactive instead of relying
  on a manual rebuild, and the new strings are translated into Spanish and
  Portuguese.

### Notes
- `flutter analyze` clean, **52/52 tests pass**, `flutter build apk --debug`
  exit 0; installed on the emulator and Settings verified by screenshot.
- The emulator on this machine is unstable with host GPU acceleration and dies
  after a while; running it with `-gpu swiftshader_indirect` is what keeps it
  alive.


## 2026-12-07 — Paler board, light chrome and progressive vocabulary levels

### Changed — board surface
- The Fitzgerald palette is gone from the UI. `lib/core/theme/aac_palette.dart`
  now holds one pale tone per part of speech on a white page: butter `#FFF6C9`
  pronouns, mint `#DCF2DC` verbs, sky `#DCEAF7` nouns, peach `#FCE6D2`
  descriptors, rose `#FADEE4` social words, lavender `#E8E1F5` questions and
  sand `#EDEDE7` little words, with near-black labels.
- Folders are the one dark tile: mid grey `#6E6E68` with white labels and a
  chevron, so they read as navigation without a second colour language. The grey
  is darker than the literal `#8A8A84` in the brief because white on `#8A8A84`
  reaches only 3.4:1, while `#6E6E68` reaches 5.2:1.
- Tile outlines are gone: flat fill, soft shadow, 9–14 px radius depending on
  the level, and a press state that is only a slight darken plus a small scale.

### Changed — chrome
- The sentence bar is white with **per-word chips, each with its own ×**, a caret
  that deletes only the last word, a bin that clears the sentence and a round
  green Speak button that toggles to Stop. The black bars are gone.
- The navigation bar and toolbar are light grey (`#EDEDEA`) with dark icons. The
  board name is plain text with a chevron, the active level sits on the right,
  and the toolbar is 52 px tall.
- `lib/core/widgets/aac_tile.dart`, `sentence_bar.dart` and `aac_chrome.dart` now
  own those widgets; the screen only wires callbacks and state.

### Added — progressive vocabulary levels
- The level is a single `vocab_level` entry in `app_settings` (allow-listed, set
  in one transaction), **not** a column on every board: it is one decision for
  the device, and duplicating it per row meant a crash mid-update could leave
  boards at mixed levels. `boards.grid_columns`/`grid_rows` keep the shape each
  board was authored for (7×8, 6×4, 4×2), all still inside the existing CHECK, so
  there is **no schema change and no table rebuild** for levels. A tablet without
  the key reports the highest level, so no word disappears on update.
- `lib/core/theme/aac_metrics.dart` defines the five layouts: 3×5 (15 words),
  4×6 (24), 5×7 (35), 6×8 (48) and 7×8 (56), each with its own gap, radius and
  label scale. `AacMetrics.forLevel` clamps out-of-range values.
- The grid is drawn from the level and words keep their `position_index`, so
  raising a level only ever adds reachable words. Words above the level stay in
  the database and are not drawn — never greyed out.
- Settings → **Vocabulary level** opens a caregiver-PIN-protected picker that
  changes the level for the whole device. Restoring starter boards rewrites only
  the boards, so the chosen level survives.
- While editing, the amber banner reports how many stored words the level is
  hiding and points at Settings, so the ceiling is discoverable instead of
  looking like missing vocabulary.
- The core board was re-cut as one ordered sequence: the first 15 words are the
  essential core (I, you, my, want, go, more, stop, help, like, no, yes, please,
  look, eat, we); the folder row closes level 4 and the quick words arrive at
  level 5. A fresh install seeds at level 1.
- The navigation bar shows the active level, so a caregiver can see why words are
  missing instead of assuming the app lost them.

### Fixed — speech and editing P0s
- **TTS warm-up**: the engine is bound, the offline voice selected and the audio
  attributes applied at start-up, so the first Speak of a session no longer pays
  engine binding plus voice enumeration.
- **Stale highlight race**: utterances carry a generation token. Stopping a
  sentence bumps it, so the cancelled sentence's `finally`/progress callbacks can
  no longer blank the highlight of the sentence that replaced it.
- **Silent word loss**: `saveButton` now updates the existing row by id (it used
  to insert with `REPLACE`, minting a new id and deleting whatever other word
  shared the slot) and refuses a new word on an occupied slot with a translated
  message instead of destroying its neighbour.
- **Audio focus**: nothing to add — the plugin already requests
  `AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK` per utterance, so music ducks under the
  voice. An attempt to force Android *navigation* audio attributes was reverted:
  it is not required for ducking, and on real hardware it could throw inside
  engine setup, which left `_initialized` false and made **every** later
  utterance fail. Engine setup now contains only what speech cannot work without.
- **Voice selection made tolerant**: voices whose engine omits `network_required`
  are no longer discarded, and a tablet with only a regional variant (es-AR,
  en-IN…) can now speak that language instead of reporting "no offline voice".
  Both cases previously produced silence with a misleading message.

### Fixed — labels and duplicated chrome
- **Tile labels never truncate.** The label now gets a fixed 30 % band of the
  tile height and sits in a `FittedBox(fit: BoxFit.scaleDown)` with a capped
  width, so "Quiero", "Necesito" or "Colegio" shrink to fit instead of becoming
  "Quie", "Nec", "Cole". The previous `maxLines: 2` + `TextOverflow.ellipsis`
  pair, squeezed by the symbol's `Expanded`, was the cause. No ellipsis remains
  anywhere on a tile, and `test/aac_tile_test.dart` pins it (overflow, maxLines
  and softWrap are asserted, plus a folder chevron and an empty slot).
- **One Speak control.** The toolbar's Speak/Stop duplicate is gone: the round
  green button in the sentence bar is the single toggle, so there is one place
  to start and stop the voice and only one state to keep in sync.
- **Single 48 px chrome bar.** The separate navigation bar and bottom toolbar
  were collapsed into one row — Back (inside a folder), Type, the board name
  (tappable, opens the picker), Edit, Settings — reclaiming ~50 px of vertical
  space and removing the duplicate "Inicio"/"Hablar" labels. The standalone
  toolbar is gone. History moved into the Type sheet, which is the phrase-tool
  surface it belongs to.
- **Sentence bar gives its width to the chips.** Chips flex in an `Expanded`
  list, the backspace is a fixed 40 px control (tap = last word, long press =
  clear, so the bin button could go), and Speak is a 48 px round green button
  instead of a pill.
- **Label floor of 10 px.** `kMinTileLabelSize` is applied to the rendered
  font size, and the band now grows to two lines at full size *before* any
  scaling, so a four-column phone tile prints "Necesito" rather than shrinking
  it to ~7 px. The band is also capped by the tile height so the symbol can
  never be squeezed to nothing.

- **Core-board verbs use the form the user speaks.** Spanish and Portuguese
  first-person singular instead of the infinitive: Voy, Miro, Me gusta, Paro,
  Como, Bebo, Juego, Vengo, Leo, Hago, Siento (and Vou, Olho, Gosto, Como, Bebo,
  Brinco, Venho, Leio, Faço, Sinto). That is both the correct grammar for a core
  board and a shorter label than the infinitive it replaces. The Verbs folder
  keeps infinitives deliberately: it is a word list to browse, not a sentence.


  that folder grey is darker than every word colour, the five level geometries,
  level clamping, label scaling and the "no level = show everything" fallback.
- `test/levels_test.dart` pins the level-1 core list, that every level adds
  reachable words, that folder navigation arrives at level 4 and that the quick
  words arrive at level 5.
- Verified with Flutter 3.50.2 / Dart 3.14.2: `flutter analyze` reports no errors
  or warnings, all 40 tests pass, and `flutter build apk --debug` produces an APK
  once Android NDK 28.2.13676358 is installed.
- Boards already on a tablet are not re-cut; they migrate at the level matching
  their current grid. Use Settings → Restore starter boards to pick up the new
  ordering, which preserves the chosen level.
- The vocabulary is still our own core-word list, not Unity/WordPower.


### Changed — one symbol set (Phase 1)
- **134 ARASAAC symbols, up from 118.** The 16 Verbs-folder words that were
  falling back to Material glyphs and emoji now have real art: open, close, give,
  take, put, listen, ride, dance, cut, talk, sing, hug, push, pull, throw, catch.
  The fetch reported `Downloaded: 134   missing: 0`.
- **`tool/fetch_pictograms.ps1` now normalises every symbol**: it pulls ARASAAC's
  500 px master and renders it onto a **384 px white square** with the subject
  scaled to **80 %** and centred (`-Size`, `-Fill`). Tiles top out around 160 dp,
  so 384 px covers a 2.4× screen at half the weight of 512; the complete set is
  ~3.1 MB. Identical canvas and optical size is what makes a board of ARASAAC
  symbols read as one family instead of a collage.
- **The per-word fallback map is gone.** `pictogram_view.dart` no longer carries
  ~150 hand-picked Material icons/emoji per slug; a word whose symbol is not
  bundled shows one neutral mark (`kMissingSymbolIcon`). An empty slot still
  draws nothing at all, so the placeholder can never make a board look full of
  blank words.
- No re-tinting: ARASAAC's own colours sit on the pastel tile.
- Verified after the swap: `flutter analyze` clean, **49/49 tests pass**,
  `flutter build apk --debug` exit 0.

## 2026-12-07 — Saved phrases and voice volume

### Added
- **Saved phrases.** The phrase sheet now has a "Saved phrases" section above the
  recency list: the current sentence can be kept with one tap, recalled into the
  sentence bar by tapping it, and removed individually. Saving the same sentence
  twice moves the existing entry to the top instead of duplicating it (compared
  case-insensitively on the English text). Stored as JSON in `app_settings` so
  the phrases travel inside backup archives; capped at 40.
- **Voice volume.** `SpeechService.setVolume` plus a Settings slider (20–100 %),
  persisted as `speech_volume`. Speed alone is not enough for AAC: the same board
  is used in a quiet bedroom and a noisy classroom. The subtitle states that
  Android media volume still applies on top.
- Both settings are allow-listed in `saveSetting`, have defaults in
  `_createSettings`, and are translated into Spanish and Portuguese.
- `test/saved_phrases_test.dart` pins the JSON round trip the store relies on,
  the duplicate-collapsing key and the empty-phrase case.

### Notes
- `flutter analyze` clean, **52/52 tests pass**, `flutter build apk --debug`
  exit 0, installed and launched on the emulator.
- Saved phrases reuse `PhraseHistoryEntry`, so a phrase written by one feature
  can be read by the other and the backup format does not grow a second codec.



### Changed
- The Actions folder is now **Verbs** in English, **Verbos** in Spanish and
  **Verbos** in Portuguese, which matches how Proloquo2Go names its verb page.
  The database key stays `actions`, so existing folders keep working.
- The folder grew from 8 to 24 high-frequency verbs on a 6x4 grid: open,
  close, give, take, put, listen, run, jump, walk, swim, ride, dance, wash,
  sleep, write, draw, cut, talk, sing, hug, push, pull, throw and catch.
- The original eight starter verbs keep their relative order inside the new
  rows, so the position a child has already learned does not move.
- The home board's folder tile now reads Verbs / Verbos / Verbos instead of
  Actions / Acciones / Ações.
- `tool/pictograms.json` carries Spanish and English search terms for the
  sixteen new verbs, so `tool/fetch_pictograms.ps1` can bundle their ARASAAC
  symbols. Until that script runs, the new tiles use Material fallback icons
  added to `lib/core/widgets/pictogram_view.dart`.
- `test/starter_boards_test.dart` now pins the Verbs folder geometry and its
  vocabulary so the grid cannot drift from a full 6x4 set.

### Notes
- Boards already stored on a tablet are not rewritten by this change. Use
  Settings → Restore starter boards (caregiver PIN required) to load the
  expanded Verbs folder on an existing install.
- This is a vocabulary change only; it has not been reviewed by a
  speech-language therapist. Check the verb selection and grid positions with
  the intended user before relying on them.

## 2026-11-26 — Undo accidental message clearing

- Clear and long-press clear now preserve the composed words behind an Undo action.
- The Undo message is translated in Spanish and Portuguese.
- Backup import still clears the phrase without showing an unrelated undo prompt.

## 2026-11-25 — Portuguese and a three-language vocabulary

### Changed
- Settings offers **EN / ES / PT**. Portuguese is a complete language: toolbar,
  message window, edit banner, history, type sheet, caregiver editor, PIN
  prompts, backup dialogs, error messages, Settings and the board words.
- Every starter word now carries an English, Spanish and Portuguese label, and
  every folder carries the three names. Language changes no longer leave the
  board in the previous language.
- The caregiver editor gained "Portuguese label" and "Portuguese speech text"
  fields. They are optional: an empty Portuguese label falls back to English.
- Text to speech uses `pt-BR`, falling back to `pt-PT` when that is the only
  offline voice installed. English and Spanish also accept a secondary locale
  (`en-GB`, `es-MX`).

### Schema
- Version 4 adds `label_pt`, `speech_text_pt` to `buttons` and `name_es`,
  `name_pt` to `boards`.
- The migration copies the English text into the Portuguese columns first, then
  replaces the rows that still match a bundled starter word with its Portuguese
  translation. Custom buttons therefore fall back to English instead of showing
  an empty tile.
- Columns are added only when missing, because a database upgraded from version
  1 or 2 receives them from the version 3 rebuild.
- Backups written before this version are still accepted: the validator keeps
  the old required columns, and the restored file is migrated when it reopens.

### Fixed
- `speech_rate` was missing from the list of settings the database accepts, so
  the new voice-speed slider silently failed to persist. It is stored now.

## 2026-11-25 — Proloquo-style chrome and flat tiles

### Changed
- The single white HUD bar is replaced by the reference app's structure:
  - a white **message window** with the assembled phrase and a black round
    button that deletes the last word (long-press clears the message);
  - a black **navigation bar** with the current board name in a white pill and
    a back arrow inside folders;
  - a black **bottom toolbar** with Speak, Type, History, Clear, Edit and
    Settings, each with an icon and a visible label.
- Speak becomes **Stop** while the voice is running, and tapping any word
  interrupts the current sentence instead of waiting for it to finish.
- Grid tiles are now flat (no gradient), with a 4 px radius, a darker outline
  and a larger bold label, and they shrink slightly while pressed.
- Removed the orange chevron badge from folder tiles; folders read as ordinary
  tiles, matching the reference board.
- Grid gaps narrow from 6 px to 4 px, so the words gain a little size back.
- The Android launcher label is now "Comunicador" instead of "offline_aac".
- "Restore starter boards" now asks for the caregiver PIN first when one is
  set. It erases every board, so it must not be reachable by a child tapping
  through Settings.
- Settings now has an **EN / ES** selector. Until now the language was only
  read from the database, so the Spanish labels could not be reached at all.
- System Back inside a folder returns to the core board instead of closing the
  app; on the core board it still leaves the app.
- The whole interface is translated. Every visible string now lives in
  `lib/core/i18n/strings.dart` and the language chosen in Settings applies
  immediately to the toolbar, the caregiver editor, PIN prompts, backup
  dialogs, error messages and Settings itself. Spanish used to reach only the
  board labels.
- **Voice speed** is configurable in Settings (20–80 %, default 45 %) with a
  "Test voice" button. The rate is stored as `speech_rate` and applied on
  start-up, so it survives reinstalls of the database.
- The board name in the navigation bar is now a **board picker**: tapping it
  lists every board and jumps straight there, instead of only going home.
- Every tile press gives a short **haptic tick** (`selectionClick`), which
  helps the child feel that the touch registered.
- Settings explains the three-second hold that opens edit mode; it was
  previously undiscoverable.

### Height budget
- Chrome costs about 164 px (message 70 + nav 42 + toolbar 52). On a 10" tablet
  in landscape an eight-row board still gives tiles around 74 px tall; on a
  tablet in portrait they stay above 90 px.

### Verification
- `flutter analyze`, `flutter test` and the debug APK build must pass on CI.
- Manual checks still needed: toolbar label legibility at 9 px, tile hit size
  with the added chrome, and Stop interrupting speech cleanly.

## 2026-11-24 — Quick words row on the core board

### Changed
- The home board grew from 7x7 to 7x8 (56 slots). The added row restores the
  words the caregiver relied on before the redesign: Thank you, Sorry,
  Bathroom, I need, Different, Feel and Wait.
- Bundled seven more ARASAAC pictograms (`thank-you`, `sorry`, `bathroom`,
  `need`, `different`, `feel`, `wait`), now 118 symbols in total.
- Nothing was removed to make room: the reference layout keeps its six content
  rows and its folder row.

### Trade-off
- One extra row makes each tile about 12% shorter on the same screen. If that
  hurts touch accuracy on the tablet, the row can be dropped or turned into a
  folder instead.

### Verification
- `flutter analyze`, `flutter test` and the debug APK build must pass on CI.
- A tablet that already ran "Restore starter boards" must run it again to pick
  up the new row, because the seeded boards are only written on first install
  or on an explicit restore.

## 2026-11-24 — Reference board: white HUD, 7x7 grid, pictograms, history and typing

### Changed
- Replaced the two-band header (dark teal bar + separate speech card) with a single
  white rounded HUD bar: Home and Speak on the left, the message strip in the
  middle, then Back, Clear, History, Type and Settings, each with its label.
- The message strip now renders real pictogram tiles the size of the grid cells
  and scrolls to the newest word automatically.
- Removed the dark "adult mode" theme and its stored setting. The app is
  light-only, matching the reference layout.
- Core Words is now a 7x7 (49 slot) board laid out as pronouns, verbs,
  descriptors, questions, social words, little words and a folder row.
- Added eight starter folders — People, Actions, Feelings, Food, Classroom,
  Descriptions, Places and Little Words — with eight buttons each.
- Added the `question` (purple) and `littleWord` (beige) Fitzgerald categories,
  so "what/where/who/why" and "in/on/to/with/for/and" no longer collapse into
  noun or folder colours.
- Bundled 111 ARASAAC symbols under `assets/pictograms/`; tiles, the message
  strip and the editor's pictogram picker all use them, with a Material icon
  fallback for old boards and caregiver-created buttons.
- Added Message History: the last 20 spoken phrases are stored as JSON in
  `app_settings` and can be replayed into the message bar or cleared.
- Added Type: a keyboard sheet whose words are appended to the message as
  transient buttons that are never written to the database.
- Added "Restore starter boards" in Settings, so the new layout can be adopted
  on a tablet that still has the old 6x4 seed.
- The caregiver editor now lists every bundled pictogram with a thumbnail
  instead of a hard-coded icon list.

### Database
- Schema version 3. Board geometry is now `grid_columns IN (4,6,7,8)` and
  `grid_rows BETWEEN 2 AND 8`; `word_type` accepts `question` and `littleWord`.
  SQLite cannot alter a CHECK constraint, so the version 2 to 3 migration
  rebuilds both tables and copies the rows across. Foreign keys stay off for
  that one open, then are re-enabled.
- `adult_mode` is no longer written or required; backups made with it still
  import because the setting is now optional.
- Backup validation accepts 7 columns and up to 64 slots.

### Verification
- `flutter analyze` and `flutter test` must pass, and the GitHub Actions debug
  APK build must succeed, before this is treated as tested. Manual checks still
  needed on a tablet: tap targets on a 7x7 grid, pictogram legibility, TTS for
  typed words and the restore-starter-boards path.

### Known limitations / next work
- The pictograms are ARASAAC (CC BY-NC-SA 4.0): attribution must remain visible
  and the app cannot be sold as-is. Attribution appears in Settings.
- Typed words are spoken as typed; there is no spelling correction or
  word-prediction yet.
- Grammar/conjugation, kiosk mode and the personalised neural voice remain
  unimplemented.
- History stores labels only, so a history entry restored after a board edit
  uses the stored wording rather than the current button text.

## 2026-11-23 — Caregiver hold authentication fix

### Changed
- The hidden three-second caregiver hold gesture now opens the existing caregiver PIN dialog.
- The hold gesture no longer sets edit mode directly.
- Added an inline security comment explaining that the gesture is only a discreet way to request authentication and must not grant access.

### Reason
The previous hold callback enabled caregiver edit mode without checking the PIN. This bypassed the authentication used by the lock icon.

### Verification
- The change is committed to `main`.
- GitHub Actions is configured to run formatting, static analysis, unit/widget tests and a debug APK build.
- The run triggered by the preceding Android manifest verification commit was cancelled when this newer commit arrived; the new commit's run must be checked before treating the change as tested.

### Known limitations / next work
- Replace the previous default PIN with a caregiver-created 6–8 digit PIN. Store a random 128-bit salt and PBKDF2-HMAC-SHA256 hash locally; do not persist the PIN itself.
- Five incorrect attempts trigger a one-minute lockout. Failed-attempt and lockout state is persisted locally.
- Added unit tests for PIN length and numeric-only policy. A full UI authentication/hold-gesture test is still needed.
- Implement and test Android Device Owner / Lock Task kiosk mode; it is not implemented yet.
- Re-check the generated Android manifest and offline build after the latest commit.
- This MVP is not clinically validated and must be evaluated with the intended communicator and a qualified speech-language professional before real-world reliance.

## 2026-11-23 — Android manifest consolidation and offline APK verification

### Changed
- Merged the Android TTS service visibility declaration into Flutter's existing `<queries>` element instead of creating a duplicate.
- Updated the manifest preparation script so generated scaffolds receive the same single queries element.
- Added CI checks for exactly one main-manifest `<queries>` element and for the absence of `android.permission.INTERNET` from the final merged debug APK.

### Verification
- Current main manifest contains the camera permission, TTS service query and Flutter's process-text query in one `<queries>` block.
- The build/test run for this latest change is pending; do not mark the APK verified until GitHub Actions completes all steps, including the merged-permissions check.

### Known limitations / next work
- Replace the default caregiver PIN with a caregiver-configurable salted credential and recovery flow.
- Add widget coverage for the caregiver PIN gate and hold gesture.
- Configure app identity, release signing and kiosk/device-owner mode before a production release.
- Evaluate AAC vocabulary, access method, grid positioning, voice intelligibility and motor-planning consistency with the intended user and their speech-language therapist.


## 2026-11-23 — Configurable caregiver PIN and brute-force throttling

### Changed
- Added local caregiver PIN setup on first attempt to enter edit mode. The PIN must be 6–8 digits and is confirmed before being saved.
- Removed the hard-coded `1234` credential from the unlock flow.
- Added a per-install random 128-bit salt and PBKDF2-HMAC-SHA256 (120,000 iterations) hash. Only the salt and derived hash are stored in local SQLite settings.
- Added persistent throttling: five incorrect attempts trigger a one-minute lockout.
- Added unit tests for PIN length and numeric-only validation.
- Added the `cryptography` dependency; all credential derivation runs locally with no network service.

### Verification status
- Source and tests are committed to `main`.
- CI must complete formatting, dependency resolution, analysis, tests, APK build and merged-manifest checks before this change is considered verified.
- The initial PIN setup and lockout UI still require manual tablet testing. No recovery/reset mechanism has been implemented yet; retain a safe caregiver recovery plan before deploying to a child’s device.

### Next
- Add a dedicated caregiver security settings page to change the PIN after verifying the existing one.
- Add widget tests for first-run PIN setup, correct/incorrect PIN entry, lockout and the long-press route.
- Implement Device Owner / Lock Task kiosk mode with documented provisioning steps.


### Follow-up — caregiver credential management
- Added a caregiver PIN management entry in Settings. Existing PINs must be verified before a change; new PINs are confirmed before replacing the stored hash.
- First-run PIN setup remains available from the caregiver edit lock.
- Manual verification on a physical Android tablet and a dedicated UI test suite remain outstanding.
