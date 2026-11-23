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
