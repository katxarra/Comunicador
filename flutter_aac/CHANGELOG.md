# Development log

This file records the implementation state so work can resume without relying on chat history.

## 2026-11-23 — Android Device Owner / Lock Task kiosk foundation

### Changed
- Added an Android DeviceAdminReceiver declaration and Device Owner component for dedicated-tablet provisioning.
- Added a native MethodChannel for checking Device Owner status, checking Lock Task status, enabling the app-only allowlist and starting Lock Task, and stopping Lock Task.
- Set the launcher activity to `android:lockTaskMode="if_whitelisted"`; kiosk mode remains off unless a Device Owner explicitly enables it.
- Added caregiver-PIN-gated kiosk controls in Settings, with clear Device Owner prerequisites and an explicit confirmation before entering or leaving kiosk mode.
- Added ADB provisioning instructions and a warning that provisioning normally requires a freshly reset/prepared tablet.
- Added tests for the Dart-to-native kiosk channel wrapper.

### Safety boundaries
- The app does not attempt to grant itself Device Owner privileges.
- Only this app is allowlisted for Lock Task.
- Caregiver PIN verification is required before changing kiosk state.
- Kiosk mode has not been validated on a physical tablet. Do not enable it on a device until the caregiver exit route has been tested on that exact device and Android build.
- Device Owner provisioning is destructive/preparation-sensitive and varies by OEM. Back up the tablet and follow its vendor setup requirements.

### Verification
- Changes are on branch `feature/android-kiosk-mode`; CI must pass Android compilation, Dart analysis, tests and merged APK permission verification before merging.
- The independent main-branch debug APK workflow is still running; this feature branch uses its own workflow run.

### Remaining work
- Complete and verify the current main-branch APK build and artifact upload.
- Test Device Owner provisioning, Lock Task entry/exit, app restart and caregiver access on a physical tablet.
- Add UI tests for caregiver PIN-gated kiosk controls.
- Add a safe caregiver recovery procedure before any real-world deployment.
- The MVP is not clinically validated; assess vocabulary, access method, touch settings and speech with the intended user and a qualified speech-language professional.

