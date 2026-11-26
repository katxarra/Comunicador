# Custom voice training and import

## Goal

Allow a caregiver or developer to train or adapt a voice on a PC, export a portable voice pack, and import it into Comunicador. After import, speech synthesis must run locally on the Android tablet with airplane mode enabled.

The age range is a voice preference label, not an automatic claim about the speaker's real age. A voice should only be labelled child, teen, adult or older adult when the model has actually been trained or validated to sound appropriate for that range. Never infer age from a filename or let a UI label disguise an adult voice as a child voice.

## Recommended workflow

1. Record or collect a dataset on a PC from one consenting speaker.
2. Prepare clean, single-speaker recordings and exact transcripts. Remove music, background voices, clipping and long silences; keep a consistent microphone and room where possible.
3. Split training, validation and test utterances by sentence so evaluation does not simply replay training material.
4. Fine-tune a supported model on the PC. Keep the original checkpoint, training configuration, dataset manifest and evaluation samples.
5. Export the model to the Android runtime format supported by the selected backend. Initial target: sherpa-onnx Piper/VITS ONNX model and its required config/phoneme assets.
6. Build a versioned .aacvoice pack, validate it on the PC, then transfer it to the tablet using Android's system file picker.
7. The app validates the pack, copies it into app-private storage, registers the voice, and allows preview/selection. No network permission or cloud service is required.

## Training options

### Piper / VITS fine-tuning (first training target)

A PC pipeline based on Piper VITS is a practical starting point for a genuinely trainable custom voice. The community project cafeina13/custom-tts-voice demonstrates a PC pipeline with dataset preparation, Piper training and sherpa-onnx export for Android. Treat it as a technical reference, not as an endorsed or automatically production-ready dependency.

Reference: https://github.com/cafeina13/custom-tts-voice

### Reference-audio cloning (separate feature)

Some sherpa-onnx model families such as ZipVoice and Pocket support reference-audio cloning at inference time. That is not the same as training a new model. It can provide a quicker personalised-voice path, but we must test Spanish (Spain), latency, memory use, model licensing and the exact Android API before choosing it.

Reference: https://github.com/HayaiApp/HayaiTTS

### Existing Supertonic voice styles

Supertonic 3 is our current working bundled engine. Its ten built-in speaker IDs are not age-labelled, and its upstream fixed-voice model is not our first choice for age-specific fine-tuning. Keep the current engine as the reliable fallback while a custom-voice backend is developed and validated.

## Portable voice pack format — proposed v1

A .aacvoice file is a ZIP archive with this layout:

    voice.aacvoice
    ├── manifest.json
    ├── model/
    │   ├── model.onnx
    │   ├── tokens.txt
    │   └── other backend-required files
    ├── samples/
    │   └── preview_es.wav
    └── LICENSE.txt

Example manifest:

    {
      "format": "comunicador-voice",
      "formatVersion": 1,
      "voiceId": "custom-es-es-001",
      "displayName": "Mi voz",
      "language": "es-ES",
      "backend": "sherpa-onnx-piper",
      "modelFiles": {
        "model": "model/model.onnx",
        "tokens": "model/tokens.txt",
        "config": "model/config.json"
      },
      "profile": {
        "ageRange": "adult",
        "presentation": "female"
      },
      "sampleRate": 22050,
      "licenseFile": "LICENSE.txt"
    }

The manifest is a proposed app interchange contract, not yet a supported import API. The final schema must match the exact runtime model requirements and be validated before the importer is enabled. Allowed age ranges: 3-5, 6-9, 10-12, 13-17, 18-29, 30-59, 60+, or unspecified. Presentation is optional and descriptive; do not infer it from audio.

## Importer requirements

- Use Android Storage Access Framework (ACTION_OPEN_DOCUMENT) so the caregiver chooses a local file.
- Accept only the documented .aacvoice ZIP format; enforce archive size, entry count, uncompressed size and path traversal protections.
- Reject absolute paths, .. path segments, symlinks, duplicate paths and unexpected executable files.
- Parse and validate manifest fields, required model files, backend compatibility, language and sample rate.
- Verify SHA-256 checksums listed in the manifest for every model file.
- Copy validated files into app-private storage; never execute imported code.
- Preserve and display the model licence and attribution.
- Provide a preview phrase and an easy way to switch back to the built-in voice.
- Keep the existing Supertonic voice available if an imported model fails.
- Do not silently overwrite a voice. Give imported voices stable IDs and support remove/export.
- Do not require INTERNET permission; imports are local file operations.

## Consent, privacy and safeguarding

- Only train or clone a voice with explicit permission from the speaker or their legal guardian where applicable.
- For a child's voice, require guardian consent and clearly explain that the model can reproduce the child's speech. Avoid uploading recordings or weights to public repositories by default.
- Do not scrape voices from videos, social media or other sources without rights and consent.
- Keep raw training audio and transcripts on the PC unless the caregiver explicitly chooses to transfer them. The tablet needs only the exported model pack.
- Keep the model licence, dataset provenance, consent record and speaker attribution with the training project.
- Age profile refers to the desired sound, not the AAC user's age or identity.

## PC requirements and workflow

Training is separate from Android runtime. The PC is used for dataset preparation, training/fine-tuning, export and evaluation. The tablet only performs inference. A CUDA-capable NVIDIA GPU is helpful and can substantially speed up training; exact VRAM requirements depend on model size, batch size and fine-tuning method. Do not promise a fixed training time or minimum VRAM before selecting a model and dataset.

The current PCs (RTX 5080 16 GB and RTX 4080 SUPER) are suitable candidates for experimenting with small/medium VITS fine-tuning workflows, subject to the chosen training recipe and batch-size limits. Larger models may require smaller batches, gradient accumulation or CPU/offloaded strategies.

## Implementation plan

- [x] Keep current Supertonic engine as a built-in fallback.
- [x] Add this training/import architecture and safety contract.
- [ ] Build a reproducible PC training environment and dataset validator.
- [ ] Choose and pin a Piper/VITS base model with a reviewed licence and Spanish (Spain) phonemizer configuration.
- [ ] Produce one consented test voice and evaluate intelligibility, pronunciation, latency and similarity.
- [ ] Implement .aacvoice export and manifest/checksum generation in the PC tooling.
- [ ] Implement Android SAF import, ZIP hardening, checksum validation and app-private installation.
- [ ] Add an imported-voice catalogue with preview, age-range filter, language and voice presentation filters.
- [ ] Add backend routing so custom Piper voices can be used without changing the existing Supertonic path.
- [ ] Add tests for malformed archives, path traversal, missing assets, incompatible backend, checksum mismatch and offline playback.
- [ ] Verify the imported voice on the physical tablet in airplane mode.

## Acceptance criteria

A custom voice is complete only when a caregiver can import a valid pack, preview it, select it for AAC phrases, restart the tablet, and continue speaking offline. Invalid or incompatible packs must fail safely without breaking the built-in voice.
