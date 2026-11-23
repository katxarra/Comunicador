# Offline AAC — Flutter Android MVP

Bilingual English/Spanish AAC communicator for Android tablets. Board data, photos, speech synthesis and settings run locally. The app does not require cloud accounts, external APIs, or an Internet connection at runtime.

## Implemented
- Riverpod state providers and feature-first project structure.
- Local SQLite schema with stable button slots and a unique board/position constraint.
- First-run category-first board with core words and dedicated bilingual category folders.
- Fitzgerald Key pastel colours for communication words, with distinct white pictogram folder tiles.
- English/Spanish toggle updates board labels and the assembled phrase strip without moving slots.
- Phrase assembly, speak, per-word speech highlighting, backspace and clear.
- **Built-in offline speech:** American English and Castilian Spanish neural voices are bundled inside the APK. Speech is generated locally with sherpa-onnx and Piper phonemization; Android system TTS is not used.
- Caregiver editor protected by a caregiver-created 6–8 digit PIN, stored locally as a salted PBKDF2-HMAC-SHA256 hash. Five failed attempts trigger a one-minute lockout.
- Camera/gallery photos copied into app-private storage.
- Touch accommodations, caregiver authentication, ZIP backup/restore with validation and rollback safeguards.
- Optional Android Device Owner / Lock Task kiosk mode, inactive until explicitly provisioned and enabled by a caregiver.

## Built-in offline voices

The APK includes two quantized Piper VITS voices:

| Language | Bundled voice | Voice model license |
|---|---|---|
| English (United States) | en_US-joe-medium-int8 | CC0 |
| Spanish (Spain) | es_ES-davefx-medium-int8 | CC0 |

The model archives are pinned by SHA-256 in `tool/prepare_voice_assets.sh`. The build script verifies each archive, discovers the actual ONNX model/token filenames and copies them into stable asset paths. Each upstream MODEL_CARD is bundled with the app to retain provenance and license information.

**No Android voice installation is required.** Both voices are packaged into the APK and speech works without a network connection after installation.

### Voice dependency licenses
- sherpa-onnx: Apache-2.0.
- piper_phonemize: GPL-3.0-or-later.
- Selected English and Spanish voice models: CC0, according to their upstream model cards.

Review and comply with each dependency and model license before distributing the app. The model cards are retained in the APK assets.

## Android kiosk mode

The app includes an optional Android Lock Task integration. It is deliberately inactive until the tablet is provisioned as Device Owner; the app cannot grant itself this privilege. Settings requires the caregiver PIN before enabling or disabling kiosk mode.

For a dedicated tablet, provision Device Owner during initial device setup (normally after a factory reset and before adding accounts or completing normal setup). With USB debugging/ADB available, run:

```bash
adb shell dpm set-device-owner com.example.offline_aac/.AacDeviceAdminReceiver
```

Then open the app, go to Settings → Kiosk mode, and enable it. The app allowlists only itself for Lock Task. Test the caregiver exit path on the actual tablet before enabling kiosk mode.

**Important recovery warning:** there is currently no in-app PIN reset or emergency kiosk-exit bypass. If the caregiver PIN is forgotten or the Settings exit route fails, regaining normal tablet access may require administrator recovery or a factory reset, potentially erasing local boards, photos and settings. Export and verify a backup first.

## Build

Requires Flutter, Dart, Bash, curl, tar and sha256sum. Voice model archives are fetched and checksum-verified at build time, then embedded in the APK. The installed app never downloads voice models.

```bash
cd flutter_aac
bash tool/prepare_voice_assets.sh
flutter pub get
dart run tool/prepare_android_manifest.dart
dart format lib test tool
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```

GitHub Actions runs the same voice preparation script, formatting, static analysis, tests, and debug/release APK builds. It checks that neither merged APK requests `android.permission.INTERNET`. The release APK uses temporary debug signing for evaluation; it is **not a signed production release**.

## Verification and release notes
- Test both bundled voices in airplane mode on the target tablet, including pronunciation, phrase length, startup time and audio interruption.
- A successful build is not clinical validation. Test vocabulary, access method, speech intelligibility and motor-planning consistency with the intended user and their speech-language therapist.
- Before production release, configure a release application ID, protected signing key, app icon, privacy notice, data retention policy and a tested recovery process.
