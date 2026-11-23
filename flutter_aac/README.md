# Offline AAC — Flutter Android MVP

Bilingual English/Spanish AAC communicator for Android tablets. App features do not call external APIs and do not require cloud accounts or in-app AI. Board data is stored in local SQLite; picked photos are copied into app-private storage.

## Implemented
- Riverpod state providers and feature-first project structure.
- Local SQLite schema with stable button slots and a unique board/position constraint.
- First-run seed: 24-button 6×4 Core Words board, plus Food and Places sub-boards with eight items each.
- Fitzgerald Key pastel colours for communication words, with distinct white pictogram folder tiles and a non-scrolling, responsive 8×4 home grid.
- English/Spanish toggle updates both board labels and the assembled phrase strip without moving slots.
- Phrase assembly, speak, per-word speech highlighting, backspace and clear.
- Caregiver editor protected by a caregiver-created 6–8 digit PIN. The PIN is stored locally as a salted PBKDF2-HMAC-SHA256 hash; five failed attempts trigger a one-minute lockout. Caregivers can set a PIN on first unlock and change it later from settings.
- Camera/gallery photos copied into an app-private `aac_images/` directory; portable relative paths are stored in SQLite and photos render on the grid.
- Touch accommodations: release-to-select can track a finger across cells and activate the cell under the finger on pointer-up; configurable repeat-contact debounce is 0–1000 ms.
- Caregiver three-second press-and-hold gesture opens the PIN prompt; it does not bypass authentication.
- ZIP export and import using the Android file picker. Restore preflights the ZIP central directory before extraction, validates allowed paths and size limits, checks SQLite integrity/schema, closes the live DB, installs staged files and restores the previous DB/images if installation fails.

## Android kiosk mode

The app includes an optional Android Lock Task integration. It is deliberately inactive until the tablet is provisioned as Device Owner; the app cannot grant itself this privilege. The Settings entry requires the caregiver PIN before enabling or disabling kiosk mode.

For a dedicated tablet, provision Device Owner during initial device setup (normally after a factory reset and before adding accounts or completing normal setup). With USB debugging/ADB available, run:

```bash
adb shell dpm set-device-owner com.example.offline_aac/.AacDeviceAdminReceiver
```

Then open the app, go to Settings → Kiosk mode, and enable it. The app allowlists only itself for Lock Task. To leave kiosk mode, return to the app's Settings → Kiosk mode and authenticate with the caregiver PIN. Do not enable kiosk mode until you have tested the caregiver exit path on the actual tablet. Device Owner provisioning is device/Android-version dependent; some manufacturers impose additional setup restrictions.

**Important recovery warning:** there is currently no in-app PIN reset or emergency kiosk-exit bypass. If the caregiver PIN is forgotten or the Settings exit route fails, regaining normal tablet access may require administrator recovery or a factory reset, potentially erasing local boards, photos and settings. Export and verify a backup first, keep the recovery instructions and credentials in a safe place, and test both entering and leaving kiosk mode before storing important communication data on the device. Do not deploy kiosk mode if the caregiver cannot reliably recover access.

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
flutter build apk --release
```

GitHub Actions runs formatting, static analysis, unit/widget tests, and builds both debug and optimized release APKs. It checks that neither merged APK requests `android.permission.INTERNET`. The release APK currently uses the Android project's temporary debug signing configuration so it can be installed for evaluation; it is **not a signed production release**. The gallery picker uses Android's system photo picker and does not require broad storage permission. Re-check the merged manifest when adding or upgrading plugins.

## Development notes
- See [`CHANGELOG.md`](CHANGELOG.md) for dated implementation notes, verification status, known limitations and the next work items. Update it with every substantial code change so development can resume from the repository.

## Verification and release notes
- The CI debug build is intended for debugging; the optimized release build is intended for faster real-device evaluation.
- The Android Gradle project is committed under `android/`, so the Flutter app can be opened directly in Android Studio.
- A successful build is not clinical validation. Test button size, dwell/touch settings, vocabulary, speech voices and grid motor-planning consistency with the intended user and their speech-language therapist before real-world deployment.
- Before a production release, configure a release application ID, a protected production signing key, app icon, privacy notice, data retention policy and a tested recovery process for interrupted imports.
