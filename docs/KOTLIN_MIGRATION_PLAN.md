# Kotlin + Jetpack Compose migration plan

## Why this branch exists

The Android product target is native Kotlin + Jetpack Compose. The previous Flutter MVP remains in `flutter_aac/` as a reference for behaviour, content and acceptance criteria while the native implementation is brought to parity.

Do not delete the Flutter reference until the Kotlin app has passed the parity checklist and has been tested on the target tablet.

## Product requirements to preserve

- Offline-first: no cloud services and no network permission in the production app.
- AAC board with large pictogram-first touch targets, readable labels and a phrase strip.
- Landscape tablet home screen matching the user's supplied reference: everyday vocabulary in the main grid, category folders grouped in a separate lower area, utility/navigation controls always visible.
- Portrait fallback with fewer columns and scrolling.
- Category boards: Food, Places, People, Actions, Things, Feelings, Describing, Social, Body and Time, plus useful subboards.
- Phrase composition, per-token removal, clear, speak, repeat and stop.
- English/Spanish vocabulary and persisted language selection.
- Fitzgerald-style colour coding for word classes.
- Caregiver editor, local photo selection and local pictogram library (target: 500 concepts).
- Caregiver PIN with a secure password hash, rate limiting and a safe recovery procedure.
- Local backup/export and validated restore.
- Optional Android Device Owner / Lock Task kiosk mode, disabled by default and with a tested caregiver exit route.
- Bundled neural speech voices for English and Castilian Spanish. Android system TTS and cloud speech are not acceptable as the final voice implementation.

## Migration phases

### Phase 1 — Native foundation
- Make the root Android Gradle project the primary app.
- Establish reproducible Gradle/Android CI.
- Keep Flutter untouched as a reference.
- Stabilise Compose navigation, screen state and tablet layout.

### Phase 2 — Communication experience
- Rebuild the complete home board and category boards.
- Migrate phrase building, grammar toggle, language selection and audio controls.
- Add built-in voice selection and an in-settings preview for the selected speaker style.
- Add accessibility semantics, touch sizing and orientation-specific layouts.

### Phase 3 — Local data and caregiver tools
- Migrate board persistence to Room with explicit schema migrations.
- Preserve user-created boards and photos across upgrades.
- Rebuild the caregiver editor, PIN security, import/export and settings.

### Phase 4 — Offline speech
- [x] Integrate the official sherpa-onnx v2.0.1 Android AAR with a pinned SHA-256 digest and ARM64 native-library check.
- [x] Bundle the Supertonic 3 INT8 multilingual voice model at build time with a pinned SHA-256 digest; the installed app performs no model downloads.
- [x] Add an app-owned Kotlin speech manager with off-main-thread initialization and synthesis, Spanish/English routing, speed and app-only volume controls, audio focus, stop/cancel and native-resource cleanup.
- [x] Expose LOADING/READY/ERROR state to the Compose UI.
- [ ] Finish CI unit tests, APK build and packaged native/model/permission checks.
- [ ] Add an instrumentation/smoke test that loads the model and synthesizes a short phrase in both languages.
- [ ] Evaluate Spanish pronunciation on a physical tablet. Supertonic's generic `es` language option does not guarantee a Spain-specific accent; retain a Spain-specific model alternative if the target voice is not acceptable.
- [ ] Verify speech in airplane mode on the target physical tablet; no Android system TTS fallback.

### Phase 5 — Kiosk and release readiness
- Implement Device Owner / Lock Task with safe provisioning and a verified exit flow.
- Run upgrade, data-retention, accessibility, audio and physical-device tests.
- Produce signed release builds only after caregiver recovery and kiosk exit are validated.

## Acceptance gates

- [ ] Debug APK builds in GitHub Actions.
- [ ] APK requests no `android.permission.INTERNET`.
- [ ] Landscape home screen visually matches the supplied reference at common tablet resolutions.
- [x] All 10 category folders are reachable and populated in the default board model.
- [x] Phrase selection, token removal, stop and clear are wired in the Compose prototype.\n- [ ] Verify phrase speech and all controls on a physical tablet.
- [x] English/Spanish selection is persisted and the current vocabulary has an initial translation map.\n- [ ] Complete translation coverage for every board and editor screen; core settings, voice preview, PIN and backup/restore dialogs now have Spanish, English and Portuguese strings.
- [ ] Verify pictograms and user photos load offline on a physical tablet.
- [ ] Existing caregiver content survives schema upgrades.
- [ ] Bundled voices work in airplane mode without Android system voices.\n- [ ] TTS dependency, native ABI packaging, model metadata, voice licence and model checksum are pinned and verified.
- [ ] Caregiver lock cannot be bypassed through ordinary app navigation.
- [ ] Kiosk mode has a tested caregiver exit and recovery procedure.
- [ ] Physical tablet tests pass before production release.

## Current known gaps

The Kotlin prototype is still an early migration milestone. The neural speech implementation is now in place, but CI compilation and physical-device audio validation are not yet complete. Board persistence still uses a JSON blob in SharedPreferences rather than Room. The caregiver PIN has now moved to salted PBKDF2-HMAC-SHA256 with a persisted five-attempt cooldown, and legacy SHA-256 PINs are upgraded after successful verification; safe recovery still needs design. Selected photos are copied into app-private storage with file-size and image-dimension validation. The vocabulary and editor remain a subset of the Flutter MVP, and language translation coverage is incomplete. Built-in neural voice styles can now be selected and previewed in settings; these are generic speaker IDs, not age-trained voices. None of these interim features should be described as production-ready.
