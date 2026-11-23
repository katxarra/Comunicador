# Development log

This file records the implementation state so work can resume without relying on chat history.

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

## 2026-11-23 — Android Device Owner / Lock Task kiosk foundation

### Changed
- Added an Android DeviceAdminReceiver declaration and Device Owner component for dedicated-tablet provisioning.
- Added a native MethodChannel for checking Device Owner status, checking Lock Task status, enabling the app-only allowlist and starting Lock Task, and stopping Lock Task.
- Set the launcher activity to `android:lockTaskMode="if_whitelisted"`; kiosk mode remains off unless a Device Owner explicitly enables it.
- Added caregiver-PIN-gated kiosk controls in Settings, with clear Device Owner prerequisites and an explicit confirmation before entering or leaving kiosk mode.
- Added ADB provisioning instructions and a warning that provisioning normally requires a freshly reset/prepared tablet.
- Added tests for the Dart-to-native kiosk channel wrapper.
- Added a 30-minute CI job timeout to prevent a stuck Android build from holding the branch workflow indefinitely.

### Safety boundaries
- The app does not attempt to grant itself Device Owner privileges.
- Only this app is allowlisted for Lock Task.
- Caregiver PIN verification is required before changing kiosk state.
- Kiosk mode has not been validated on a physical tablet. Do not enable it on a device until the caregiver exit route has been tested on that exact device and Android build.
- Device Owner provisioning is device-dependent and may require a freshly reset/prepared tablet. Back up data and follow the tablet manufacturer's requirements.

### Verification
- Changes are on branch `feature/android-kiosk-mode` in draft PR #1.
- Dart formatting, static analysis and unit/widget tests passed on the branch.
- The Android APK build is pending in CI; merged APK permission verification and artifact upload have not yet completed.

### Remaining work
- Complete and verify the kiosk branch APK build and artifact upload.
- Test Device Owner provisioning, Lock Task entry/exit, app restart and caregiver access on a physical tablet.
- Add UI tests for caregiver PIN-gated kiosk controls.
- Add a safe caregiver recovery procedure before any real-world deployment.
- The MVP is not clinically validated; assess vocabulary, access method, touch settings and speech with the intended user and a qualified speech-language professional.

## 2026-11-23 — Kiosk CI verification and recovery warning

### Verification completed
- Kiosk branch workflow run [#45204760863](https://github.com/katxarra/Comunicador/actions/runs/45204760863) completed successfully.
- Formatting, static analysis, unit/widget tests, Android debug APK build, merged APK permission check and artifact upload all passed.
- The merged APK does not request Android `INTERNET` permission.
- Debug APK artifact was downloaded and extracted for manual tablet testing.
- Draft PR #1 description updated to reflect the successful build and remaining physical-device checks.

### Safety documentation added
- README now explicitly states that there is no in-app caregiver PIN reset or emergency kiosk-exit bypass.
- Caregivers are warned that forgotten credentials or a failed exit route may require administrator recovery or factory reset, potentially losing local boards, photos and settings.
- Export and verify a backup and test the caregiver exit route before enabling kiosk mode or storing important communication data.

### Remaining work
- Physical-device testing is still mandatory; CI cannot prove Device Owner provisioning or real Lock Task exit behavior on the target tablet.
- Add UI tests for caregiver PIN-gated kiosk controls and a safe, documented caregiver recovery process.
- Do not treat the debug APK as a signed production release or the app as clinically validated.


## 2026-11-23 — Category-first AAC board expansion

### Changed
- Expanded the home board from 24 to 32 stable slots, preserving the original core vocabulary and appending eight category folders.
- Added bilingual People, Actions, Things, Feelings, Describing, Social, Body and Time boards, each with 12 starter vocabulary items.
- Kept the existing Food and Places folders and their vocabulary.
- Folder tiles now use a white background, a clear orange outline and a folder marker, visually separating navigation from coloured communication words.
- Added a version 3 SQLite migration that appends the new folders and vocabulary to existing installations without deleting caregiver-created boards, buttons or photos.

### Verification
- Automated formatting, static analysis, tests and Android debug build are running through the PR workflow.
- The new folder layout and migration still require visual and data-preservation testing on the target tablet.


## 2026-11-23 — Folder navigation and visual refinement

### Changed
- Added a back-to-previous-folder control while browsing category boards; Home still returns directly to the core board.
- Added navigation history so nested folders can be traversed without losing the previous location.
- Strengthened folder labels with a darker warm accent and bold typography while retaining white tiles and the orange folder marker.
- Kept the communication phrase strip and the original word-category colours unchanged.

### Verification still required
- Re-run the full Flutter CI workflow on this commit.
- Verify the 8×4 home board, folder navigation, caregiver editing, and migration from a pre-existing database on the target Android tablet.
