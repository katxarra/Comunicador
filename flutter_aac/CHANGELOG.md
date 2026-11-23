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
