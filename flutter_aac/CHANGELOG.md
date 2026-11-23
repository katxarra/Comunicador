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
- The caregiver PIN is still hard-coded as `1234`. Replace it with a caregiver-configurable credential stored as a salted hash, with a safe first-run setup and recovery flow.
- Add a widget test proving the long hold opens the PIN prompt and does not unlock edit mode without valid authentication.
- Implement and test Android Device Owner / Lock Task kiosk mode; it is not implemented yet.
- Re-check the generated Android manifest and offline build after the latest commit.
- This MVP is not clinically validated and must be evaluated with the intended communicator and a qualified speech-language professional before real-world reliance.
