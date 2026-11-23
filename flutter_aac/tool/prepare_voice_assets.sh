#!/usr/bin/env bash
set -euo pipefail
# Pinned upstream sherpa-onnx archives; verify every download before packaging.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VOICE_DIR="$ROOT/assets/tts"
mkdir -p "$VOICE_DIR"
download_and_verify() {
  local url="$1" checksum="$2" archive="$3"
  curl --fail --location --retry 3 --output "$archive" "$url"
  echo "$checksum  $archive" | sha256sum --check
  tar -xjf "$archive" -C "$VOICE_DIR"
  rm -f "$archive"
}
download_and_verify \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-en_US-joe-medium-int8.tar.bz2" \
  "644527f29eca0ada5595d7b6e4daf6388f5ac0c4870b4d42996a6687fcefeb37" \
  "/tmp/aac-voice-en.tar.bz2"
download_and_verify \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-es_ES-davefx-medium-int8.tar.bz2" \
  "8bb8ac1cefb727caec9bd9c6c3185c673c8b42c53bd29bb25d5a7715dac37125" \
  "/tmp/aac-voice-es.tar.bz2"
for required in \
  "vits-piper-en_US-joe-medium-int8/en_US-joe-medium-int8.onnx" \
  "vits-piper-en_US-joe-medium-int8/tokens.txt" \
  "vits-piper-en_US-joe-medium-int8/MODEL_CARD" \
  "vits-piper-es_ES-davefx-medium-int8/es_ES-davefx-medium-int8.onnx" \
  "vits-piper-es_ES-davefx-medium-int8/tokens.txt" \
  "vits-piper-es_ES-davefx-medium-int8/MODEL_CARD"; do
  test -s "$VOICE_DIR/$required" || { echo "Missing voice file: $required" >&2; exit 1; }
done
