# Offline AAC — Flutter MVP source

Bilingual English/Spanish AAC starter for Android tablets. No app API integrations, cloud services, analytics or in-app AI. Board data is stored in local SQLite.

## Included
- Riverpod providers and feature-first folder structure.
- SQLite schema with stable slot indices and a unique board/slot constraint.
- First-run seed: 24 Core Words buttons, Food folder and Places folder with eight words each.
- Fitzgerald Key colours and a fixed responsive communication grid.
- Phrase strip, English/Spanish toggle, speak, undo and clear.
- Android TTS via flutter_tts; device voice packs must be downloaded for offline speech.
- Caregiver PIN editor (default 1234), bilingual labels, word types and folder destination.
- Camera/gallery image picker entry points.
- ZIP export for database and the app-private aac_images folder.

## Gaps before production or clinical deployment
- ZIP import/restore is deliberately disabled. Safe restore needs file selection, archive path traversal validation, database close/reopen, replacement transaction and rollback.
- Picked images are currently stored as paths in SQLite, not copied into managed app-private storage or rendered on the grid.
- Tap-on-release and hold-delay are stored in settings but are not yet applied to the grid recognizer.
- The caregiver 3-second hold gesture is not implemented; edit access currently uses PIN 1234.
- Offline speech depends on voice packs installed in Android system settings. Download English (US) and Spanish (Spain) before disconnecting.
- This folder is source code only, not a generated Android scaffold or signed APK.

## Create Android scaffold and run
```bash
cd flutter_aac
flutter create . --platforms=android
flutter pub get
flutter run
```
No INTERNET permission is needed by the app. Add CAMERA permission to the Android manifest when camera capture is enabled.
