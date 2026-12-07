# Offline AAC — Flutter Android MVP

Trilingual English/Spanish/Portuguese AAC communicator for Android tablets. App features do not call external APIs and do not require cloud accounts or in-app AI. Board data is stored in local SQLite; picked photos are copied into app-private storage.

## Implemented
- Riverpod state providers and feature-first project structure.
- Local SQLite schema (version 4) with stable button slots and a unique board/position constraint.
- First-run seed: a 56-button 7x8 Core Words board (pronouns, verbs, descriptors, questions, social words, little words, a folder row and a quick-words row) plus seven 4x2 category boards of eight items each and a 24-verb **Verbs** board on a 6x4 grid.
- Reference-style chrome: a white message window with a delete-last-word button, a black navigation bar showing the current board in a white pill, and a black bottom toolbar with Speak, Type, History, Clear, Edit and Settings.
- Speak doubles as Stop, and tapping a word interrupts the sentence that is being spoken.
- Adjustable voice speed (20–80 %) with an offline test button; the setting is stored locally.
- The board name in the black navigation bar opens a picker with every board, so any category is one tap away.
- A short haptic tick confirms every tile press.
- Fitzgerald Key pastel colours for eight categories — including question (purple) and little word (beige) — with flat, boldly labelled tiles in a non-scrolling, responsive grid.
- 111 bundled ARASAAC pictograms (CC BY-NC-SA 4.0) that render offline, with a Material icon fallback for older boards.
- Full English/Spanish/Portuguese interface: the switch in Settings translates the board words, folder names, toolbar, caregiver editor, PIN prompts, backup dialogs, error messages and Settings itself immediately, and the choice is stored locally.
- Phrase assembly, speak, per-word speech highlighting, backspace and clear; the strip auto-scrolls to the newest word.
- Message history: the last 20 spoken phrases are stored locally and can be restored into the message bar.
- Type mode: a keyboard sheet adds transient words to the message; typed words are never stored as buttons.
- Caregiver editor protected by a caregiver-created 6–8 digit PIN. The PIN is stored locally as a salted PBKDF2-HMAC-SHA256 hash; five failed attempts trigger a one-minute lockout. Caregivers can set a PIN on first unlock and change it later from settings.
- Camera/gallery photos copied into an app-private `aac_images/` directory; portable relative paths are stored in SQLite and photos render on the grid.
- Touch accommodations: release-to-select can track a finger across cells and activate the cell under the finger on pointer-up; configurable repeat-contact debounce is 0–1000 ms.
- Caregiver three-second press-and-hold gesture opens the PIN prompt; it does not bypass authentication.
- "Restore starter boards" in Settings replaces the on-device vocabulary with the bundled layout.
- ZIP export and import using the Android file picker. Restore preflights the ZIP central directory before extraction, validates allowed paths and size limits, checks SQLite integrity/schema, closes the live DB, installs staged files and restores the previous DB/images if installation fails.

## Pictograms
Symbols come from ARASAAC (Gobierno de Aragón) under CC BY-NC-SA 4.0 and are bundled
in `assets/pictograms/`. Attribution is shown in Settings and must stay with the app.
To refresh the set:

```powershell
powershell -ExecutionPolicy Bypass -File tool/fetch_pictograms.ps1
```

That script reads `tool/pictograms.json`, downloads missing symbols and regenerates
`lib/core/assets/pictogram_assets.dart`. Unmapped slugs fall back to Material icons.

## Offline speech setup
The app uses Android's installed TTS engine. On each tablet, download the English (US) and Spanish (Spain) voice data in Android system Text-to-speech settings before using the tablet without connectivity. The application does not download voice packs itself.

## Build
Requires Flutter and Dart installed on the build computer. The Android platform scaffold is generated and committed by GitHub Actions.

```bash
cd flutter_aac
flutter pub get
dart run tool/prepare_android_manifest.dart
flutter analyze
flutter test
flutter build apk --debug
```

The GitHub Actions workflow generates the Android scaffold, applies the offline manifest configuration, and verifies that the app source manifest contains no `android.permission.INTERNET` permission while retaining the camera and TTS declarations. The gallery picker uses Android's system photo picker and does not require broad storage permission. Re-check the merged manifest when adding or upgrading plugins.

## Development notes
- See [`CHANGELOG.md`](CHANGELOG.md) for dated implementation notes, verification status, known limitations and the next work items. Update it with every substantial code change so development can resume from the repository.

## Verification and release notes
- GitHub Actions runs formatting, static analysis, unit tests and a debug APK build when Flutter source changes.
- The Android Gradle project is committed under `android/`, so the Flutter app can be opened directly in Android Studio.
- A successful debug build is not clinical validation. Test button size, dwell/touch settings, vocabulary, speech voices and grid motor-planning consistency with the intended user and their speech-language therapist before real-world deployment.
- Before a production release, configure a release application ID, signing key, app icon, privacy notice, data retention policy and a tested recovery process for interrupted imports.
