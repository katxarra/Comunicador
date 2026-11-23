# Offline AAC — Flutter MVP source

Bilingual English/Spanish AAC starter for Android tablets. It has no app API integrations, cloud services, analytics or in-app AI. Communication boards and buttons are persisted in local SQLite.

## Included
- Riverpod providers and feature-first folder structure.
- SQLite schema with stable slot indices and a unique board/slot constraint.
- First-run seeding: 24 Core Words buttons, Food folder and Places folder, each with eight vocabulary items.
- Fitzgerald Key pastel colours and responsive fixed-grid communication view.
- Phrase strip, English/Spanish toggle, speak, undo and clear.
- Offline Android TTS through flutter_tts (uses installed OS voice packs).
- Caregiver PIN editor (default 1234), bilingual labels and speech text, word type and folder target selection.
- Camera/gallery image-picker entry points.
- ZIP export for the SQLite database and app-private aac_images folder.

## MVP limitations before production / clinical deployment
- Import/restore is not wired yet. A safe restore needs file selection, ZIP path traversal checks, database close/reopen, transactional replacement and rollback.
- Image picking currently stores the picked path in the button record; copying the image into a managed app-private folder and rendering that file in the grid remain to be implemented.
- Tap-on-release and hold-delay settings are currently preference placeholders, not applied to grid interaction.
- The three-second caregiver hold lock is not separately implemented; caregiver access currently uses PIN 1234.
- Offline speech requires English (US) and Spanish (Spain) TTS voice packs downloaded in Android settings on the tablet before disconnecting it.
- This directory is Flutter source, not a generated Android scaffold or signed APK.

## Run
```bash
cd flutter_aac
flutter create . --platforms=android
flutter pub get
flutter run
```
No INTERNET permission is required. Add CAMERA permission to the Android manifest when using camera capture.
