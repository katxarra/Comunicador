# Offline neural speech integration — engineering decision

Status: the official sherpa-onnx v2.0.1 Android AAR is now fetched and checksum-verified by the build preparation script, and CI checks its Android ABI packaging. The app-facing neural voice engine, bundled model assets and on-device synthesis validation are still pending; the prototype temporarily continues to use Android system TTS.

## Product constraints

- No cloud speech service.
- No Android system TTS fallback in the final product.
- No `android.permission.INTERNET` in the installed application.
- Model files must be shipped inside the APK/split APK or installed locally by a caregiver before first use. No first-run model download.
- Spanish must be Spanish (Spain); English is a second selectable language.
- Synthesis and playback must run off the Compose main thread, with stop/cancel support.

## Runtime

- Runtime: official Android AAR `sherpa-onnx-2.0.1.aar` from the upstream v2.0.1 GitHub release.
- Build preparation: `python3 scripts/prepare_sherpa_android.py` downloads the AAR, verifies it against the SHA-256 digest published in the upstream GitHub Release API, and refuses to continue unless arm64-v8a native libraries are present.
- Gradle consumes the verified local AAR from `app/libs/`; the binary is intentionally not committed to Git.
- The app build does not download anything at runtime. Network access is only needed by the developer/CI build preparation step.
- Official Android examples expose `OfflineTts`, `getOfflineTtsConfig`, model-specific configuration and `GeneratedAudio`.
- Pin the exact runtime version. Do not mix 1.x and 2.x API examples.

Official references:
- https://k2-fsa.github.io/sherpa/onnx/java-api/gradle-kts-tts.html
- https://github.com/k2-fsa/sherpa-onnx/tree/master/android/SherpaOnnxTtsEngine


## Android native packaging gate (must pass before engine integration)

The generic Java Gradle TTS guide demonstrates the JitPack coordinate
`com.github.k2-fsa:sherpa-onnx:v2.0.1`, but that guide is a JVM example. A
successful dependency resolution or desktop/JVM test is not proof that the
Android app contains the correct native libraries.

For Android, use the upstream Android TTS integration as the reference:
`android/SherpaOnnxTtsEngine` (and its `TtsEngine.kt` implementation).
Before writing the app-facing engine, verify all of the following against the
exact pinned release:

- The Android build resolves the sherpa-onnx Kotlin/Java API classes.
- The APK contains sherpa-onnx native libraries for at least `arm64-v8a`;
  include `armeabi-v7a` only if the target tablet requires it.
- The APK does not accidentally package desktop-only JNI libraries.
- Native library loading succeeds on a physical Android tablet, not merely in
  local unit tests.
- The app can construct `OfflineTts` using Android assets or app-private files,
  synthesize PCM, play it with Android audio APIs, stop playback, and release
  native resources.
- The app still has no `INTERNET` permission.

The official Android AAR is now the selected packaging route. CI verifies its
checksum and arm64-v8a native libraries before Gradle runs, then inspects the
APK for the packaged ABI. Do not claim neural TTS is integrated until an
on-device synthesis smoke test passes.

Official references:
- Java/JVM Gradle TTS example: https://k2-fsa.github.io/sherpa/onnx/java-api/gradle-kts-tts.html
- Android TTS engine source: https://github.com/k2-fsa/sherpa-onnx/tree/master/android/SherpaOnnxTtsEngine
- Android native build and ABI guidance: https://k2-fsa.github.io/sherpa/onnx/android/build-sherpa-onnx.html

## Model candidates

### Candidate A — Supertonic 3

- Multilingual model card lists Spanish (`es`) and English (`en`) among 31 languages.
- The upstream model uses OpenRAIL-M; preserve its licence and use restrictions with any redistributed weights.
- Full ONNX bundle is large (roughly 398 MB); FP16 repackaging is smaller (roughly 191–200 MB), but a repackaged layout must be validated against the exact sherpa-onnx release before use.
- Do not use a community quantized variant for the release build until Spanish pronunciation and intelligibility have been evaluated on-device.
- Preferred candidate for a single multilingual voice package, subject to APK size and Spanish quality tests.

Model card: https://huggingface.co/Supertone/supertonic-3

### Candidate B — Piper VITS voices

Piper offers separate language-specific models and requires model metadata plus the correct phonemizer data or lexicon. Two discovered candidates are:

- Spanish (Spain): `es_ES-davefx-medium`, 22,050 Hz, single speaker, medium model; ONNX file about 63.2 MB. Its model card identifies Spanish (Spain). Pin reviewed repository revision `1f265c6bbb3612a8581fc384c91b23fe0b5a0297`; ONNX SHA-256: `6658b03b1a6c316ee4c265a9896abc1393353c2d9e1bca7d66c2c442e222a917`.
- English (US): `en_US-lessac-medium`, 22,050 Hz, single speaker, medium model; ONNX file about 63.2 MB. The model collection metadata labels the voice collection MIT, but model training provenance and commercial-use terms must be reviewed separately before redistribution.

Piper references:
- https://huggingface.co/rhasspy/piper-voices/tree/1f265c6bbb3612a8581fc384c91b23fe0b5a0297/es/es_ES/davefx/medium
- https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/en/en_US/lessac/medium
- https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/COMMERCIAL_USE.md

Do not assume a repository-level licence badge settles every model-weight, dataset, speaker, or generated-audio right. Confirm the exact model's applicable terms before shipping it.

## Required implementation sequence

1. Resolve the pinned sherpa-onnx Android dependency in GitHub Actions and verify supported ABIs are packaged.
2. Choose one model family and exact immutable revision. Add a build-time model-fetch script that checks SHA-256 and places assets in the APK. The app itself must never fetch models.
3. Implement an app-owned speech manager with asynchronous model initialization, Spanish/English routing, rate and volume controls, audio focus, stop/cancel and deterministic native-resource release.
4. Remove the Android `TextToSpeech` fallback and the current prompt telling caregivers to install a system voice only after bundled neural voice initialization is proven.
5. Add JVM tests for configuration, language mapping and asset manifests. Add an instrumentation/smoke test that loads the model and synthesizes a short phrase in both languages.
6. Verify the APK contains all required model assets and still has no INTERNET permission. Test the installed APK in airplane mode on a physical tablet.
7. Record APK size, cold-start model load time, synthesis latency and intelligibility observations before accepting the model.

## Current verified baseline

The previous Kotlin branch workflow `45272472909` completed successfully: unit tests, debug APK build, source permission scan and packaged APK permission scan all passed. The generated APK was about 9.2 MB, so it did not contain a bundled neural voice model. The current follow-up workflow must confirm the newly added runtime dependency resolves and builds on Android.

Workflow baseline: https://github.com/katxarra/Comunicador/actions/runs/45272472909
