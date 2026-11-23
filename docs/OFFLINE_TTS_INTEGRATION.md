# Offline neural speech integration — engineering decision

Status: implementation not yet integrated. This note records the verified route and the gates that must pass before the feature is marked complete.

## Product constraints

- No cloud speech service.
- No Android system TTS fallback in the final product.
- No `android.permission.INTERNET` in the installed application.
- Model files must be shipped inside the APK/split APK or installed locally by a caregiver before first use. No first-run model download.
- Spanish must be Spanish (Spain); English is a second selectable language.
- Synthesis and playback must run off the Compose main thread, with stop/cancel support.

## Runtime candidate

Use the official sherpa-onnx Android/JVM runtime rather than hand-maintaining ONNX tensor inference. The current official Java Gradle TTS guide demonstrates the `OfflineTts` API and documents sherpa-onnx `v2.0.1` on JitPack. The same guide's generated configuration includes a Supertonic model configuration as well as Piper VITS.

- Runtime: `com.github.k2-fsa:sherpa-onnx:v2.0.1`
- Repository: `https://jitpack.io`
- API flow: `OfflineTtsConfig` → `OfflineTts` → `GenerationConfig` → `GeneratedAudio`; release native resources when the manager is destroyed.
- Pin the exact runtime version. Do not mix 1.x and 2.x API examples.

Official reference: https://k2-fsa.github.io/sherpa/onnx/java-api/gradle-tts.html

## Model candidates

### Candidate A — Supertonic 3

- Multilingual model card lists Spanish (`es`) and English (`en`) among 31 languages.
- The upstream model uses OpenRAIL-M; preserve its license and use restrictions with any redistributed weights.
- Full ONNX bundle is large (roughly 398 MB); FP16 repackaging is smaller (roughly 191–200 MB), but a repackaged layout must be validated against the exact sherpa-onnx release before use.
- Do not use a community quantized variant for the release build until Spanish pronunciation and intelligibility have been evaluated on-device.
- Preferred candidate for a single multilingual voice package, subject to APK size and Spanish quality tests.

Model card: https://huggingface.co/Supertone/supertonic-3

### Candidate B — Piper VITS voices

Piper offers separate language-specific models and requires model metadata plus the correct phonemizer data or lexicon. Two discovered candidates are:

- Spanish (Spain): `es_ES-davefx-medium`, 22,050 Hz, single speaker, medium model; ONNX file about 63.2 MB. Its model card identifies Spanish (Spain). Pin reviewed repository revision `1f265c6bbb3612a8581fc384c91b23fe0b5a0297`; ONNX SHA-256: `6658b03b1a6c316ee4c265a9896abc1393353c2d9e1bca7d66c2c442e222a917`.
- English (US): `en_US-lessac-medium`, 22,050 Hz, single speaker, medium model; ONNX file about 63.2 MB. The model card identifies English (US). The upstream repository metadata labels the voice collection MIT, but the model's dataset/training provenance and commercial-use terms must be reviewed separately before redistribution.

Piper references:
- https://huggingface.co/rhasspy/piper-voices/tree/1f265c6bbb3612a8581fc384c91b23fe0b5a0297/es/es_ES/davefx/medium
- https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/en/en_US/lessac/medium
- https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/COMMERCIAL_USE.md

Do not assume a repository-level license badge settles every model-weight, dataset, speaker, or generated-audio right. Confirm the exact model's applicable terms before shipping it.

## Required implementation sequence

1. Add JitPack and pin sherpa-onnx `v2.0.1`; prove the Android artifact resolves and packages supported ABIs.
2. Choose one model family and exact immutable revision. Add a build-time model-fetch script that checks SHA-256 and places assets in the APK. The app itself must never fetch models.
3. Implement an app-owned speech manager with asynchronous model initialization, Spanish/English routing, rate and volume controls, audio focus, stop/cancel and deterministic native-resource release.
4. Remove the Android `TextToSpeech` fallback and the current prompt telling caregivers to install a system voice.
5. Add JVM tests for configuration, language mapping and asset manifests. Add an instrumentation/smoke test that loads the model and synthesizes a short phrase in both languages.
6. Verify the APK contains all required model assets and still has no INTERNET permission. Test the installed APK in airplane mode on a physical tablet.
7. Record APK size, cold-start model load time, synthesis latency and intelligibility observations before accepting the model.

## Current verified baseline

The Kotlin branch's GitHub Actions run `45272472909` completed successfully: unit tests, debug APK build, source permission scan and packaged APK permission scan all passed. The generated APK was about 9.2 MB, so it does **not** contain a bundled neural voice model. This is a clean baseline, not a completed offline-speech release.

Workflow: https://github.com/katxarra/Comunicador/actions/runs/45272472909
