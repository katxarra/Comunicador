# Development log

This file records the implementation state so work can resume without relying on chat history.

## 2026-11-23 — Caregiver hold authentication fix

### Changed
- The hidden three-second caregiver hold gesture opens the existing caregiver PIN dialog.
- The hold gesture no longer grants edit access directly; authentication remains mandatory.

## 2026-11-23 — Offline manifest and caregiver security

### Changed
- Consolidated Android TTS service visibility into the single manifest `<queries>` element.
- Added merged-APK verification that rejects the Android `INTERNET` permission.
- Added caregiver-created 6–8 digit PINs using a random 128-bit salt and PBKDF2-HMAC-SHA256 (120,000 iterations); the PIN itself is never stored.
- Added persisted throttling: five incorrect attempts trigger a one-minute lockout.
- Added caregiver PIN change in Settings after verification of the existing PIN.
- Added the Android Device Owner / Lock Task kiosk foundation. It remains opt-in and requires caregiver PIN authentication.

### Safety boundaries
- The app cannot grant itself Device Owner privileges; provisioning normally requires a prepared/factory-reset device.
- There is no in-app PIN reset or emergency kiosk-exit bypass. A forgotten PIN or failed exit route may require administrator recovery or a factory reset, potentially losing local data.
- Do not enable kiosk mode until backup/restore and the caregiver exit route have been tested on the target tablet.

## 2026-11-23 — Category-first AAC board expansion

### Changed
- Expanded the home board to 32 stable slots, preserving the original 24 core slots and appending eight bilingual category folders.
- Added People, Actions, Things, Feelings, Describing, Social, Body and Time boards, each with 12 starter words.
- Retained Food and Places boards.
- Styled folder tiles as white pictogram cards with an orange outline and folder marker, visually distinct from Fitzgerald Key word tiles.
- Added a version 3 SQLite migration that appends new folders and words without deleting caregiver-created content.
- Added previous-folder navigation while retaining direct Home navigation.

## 2026-11-23 — Verified category-board APK

### Verification
- GitHub Actions run [#45211537257](https://github.com/katxarra/Comunicador/actions/runs/45211537257) passed formatting, static analysis, tests, debug APK build and merged-manifest offline permission verification.
- Downloaded and inspected the debug artifact; it contains `app-debug.apk`.
- The APK is a debug build for evaluation, not a signed production release.

### Remaining work
- Build an optimized release APK in CI and verify its merged manifest also has no Internet permission.
- Add UI coverage for caregiver PIN setup/verification, lockout, kiosk controls and category navigation.
- Test the app on the actual target tablet: grid readability, touch access, offline speech voices, database migration, backup/restore and kiosk entry/exit.
- Define a safe caregiver recovery process before kiosk deployment.
- The MVP is not clinically validated; vocabulary, access method and motor-planning consistency need evaluation with the intended user and a qualified speech-language professional.

## 2026-11-23 — Landscape AAC layout and grid stability

### Changed
- Reworked the home board for landscape tablets: 24 communication words occupy a six-column main board and the eight category folders sit in a dedicated two-column side rail.
- Portrait layouts now use four columns with vertical scrolling instead of compressing all 32 buttons into eight narrow columns.
- Reduced the speech-bar height to give the communication board more usable screen space.
- Increased pictogram size for clearer symbol recognition.
- Kept folder navigation and existing button slot IDs intact.

### Stability fix
- Reused each slot's GlobalKey across rebuilds instead of creating a new key after every phrase update. This addresses a likely cause of the reported Flutter framework `_dependents.isEmpty` assertion; the screenshot alone does not provide a stack trace, so confirm on-device after installing the next build.

### Verification still required
- Run CI formatting, analysis, tests and both APK builds.
- Test landscape and portrait layouts, phrase updates, folder navigation and touch-on-release on the target tablet.
- Confirm the reported framework assertion no longer occurs. Offline speech also needs an installed Android offline voice for each selected language.


## 2026-11-23 — Bundled offline bilingual speech

### Changed
- Replaced Android flutter_tts with local sherpa-onnx VITS synthesis and Piper phonemization.
- Added bundled, quantized English (US) en_US-joe-medium-int8 and Castilian Spanish es_ES-davefx-medium-int8 voices.
- Selected CC0 model releases and retained each upstream MODEL_CARD in packaged assets.
- Added a persistent background isolate for synthesis so neural inference does not block the communication board UI.
- Added local WAV playback and estimated word-by-word highlighting while the phrase is spoken.
- Added a build preparation script that downloads model archives and verifies pinned SHA-256 checksums before embedding them into the APK.
- Removed the requirement to install or configure Android system voice data. No voice download occurs at runtime.

### Licensing
- sherpa-onnx is Apache-2.0; piper_phonemize is GPL-3.0-or-later; the selected voice models are CC0 according to their upstream model cards.
- Review all dependency and model licenses before redistribution.

### Verification still required
- CI must resolve dependencies, format/analyze/test, build both APK variants and check the merged APKs for Internet permission.
- Test both voices on a physical Android tablet in airplane mode. Confirm Castilian Spanish pronunciation, startup latency, playback interruption and word highlighting.
- Verify background worker recovery after repeated language switching and app lifecycle changes.


## 2026-11-23 — Voice archive packaging correction

### CI finding
- The first bundled-voice CI attempt verified both downloaded archive checksums but stopped because the script assumed an ONNX filename containing an `.int8` suffix.
- The release archives use model filenames that are not guaranteed to include the quantisation suffix, even when the archive itself is quantised.

### Fix
- Updated the preparation script to discover the ONNX file, `tokens.txt` and `MODEL_CARD` after checksum verification.
- Normalised the discovered files into stable `bundled-en-us/` and `bundled-es-es/` asset directories.
- Updated Flutter asset declarations and the speech service to load those stable paths.

### Verification
- The corrected preparation script has been committed.
- Re-run CI to verify archive extraction, Flutter analysis/tests, APK packaging and the offline permission checks.


## 2026-11-23 — Full landscape reference layout

### Changed
- Reworked the landscape home board to follow the supplied communicator reference: a wide everyday-word grid with a separate category section below it.
- All folder buttons are filtered into the category section, including the original Food and Places folders as well as the eight added categories.
- Everyday words use six columns; category folders use a two-row, five-column layout so all ten categories are visible together on a landscape tablet.
- Changed tile corners from pill-like cards to compact rounded rectangles closer to the reference interface.
- Added prominent Go and Stop controls to the phrase bar; Stop interrupts local speech playback.

### Verification still required
- CI formatting, analysis, tests and APK builds.
- Visual check on the actual tablet in landscape and portrait.
- Confirm all ten category folders are visible, open correctly and preserve the back/home navigation.
