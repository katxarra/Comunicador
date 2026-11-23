# Ziovo AAC — offline-first Flutter MVP

Bilingual (English/Spanish), local-only AAC board app. No accounts, analytics, remote APIs, cloud sync or in-app AI.

## Included
- SQLite board/button storage and deterministic position slots.
- First-run 6×4 bilingual Core Word board plus Food and Places folders (8 words each).
- Riverpod state, responsive fixed communication grid, speech bar, TTS, language and theme toggles.
- Caregiver PIN lock (default 1234), edit/create/delete button sheet, camera/gallery images.
- Tap-on-release and hold-delay settings.
- ZIP export/import containing SQLite database and app-managed custom images.

## Run
1. Install Flutter stable and Android Studio / Android SDK.
2. Run ./bootstrap_android.sh once to generate the Android host project.
3. Run flutter pub get
4. Run flutter run

Android TTS depends on offline English and Spanish voice packs installed on the device. Validate on target hardware before clinical use; this is an MVP, not a certified medical device.
