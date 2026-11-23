#!/usr/bin/env bash
set -euo pipefail

# Download pinned sherpa-onnx VITS archives, verify their SHA-256 digests,
# then normalise their contents to stable asset paths. Upstream archive
# directory/model filenames may vary by quantisation suffix.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VOICE_DIR="$ROOT/assets/tts"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
mkdir -p "$VOICE_DIR"

download_extract() {
  local url="$1" checksum="$2" archive="$3" extract_dir="$4"
  curl --fail --location --retry 3 --output "$archive" "$url"
  echo "$checksum  $archive" | sha256sum --check
  mkdir -p "$extract_dir"
  tar -xjf "$archive" -C "$extract_dir"
}

normalise_voice() {
  local source_dir="$1" target_dir="$2" model_target="$3"
  local model_file tokens_file card_file
  model_file="$(find "$source_dir" -type f -name '*.onnx' -print -quit)"
  tokens_file="$(find "$source_dir" -type f -name 'tokens.txt' -print -quit)"
  card_file="$(find "$source_dir" -type f -name 'MODEL_CARD' -print -quit)"
  test -n "$model_file" && test -s "$model_file" || {
    echo "No ONNX model found under $source_dir" >&2; exit 1;
  }
  test -n "$tokens_file" && test -s "$tokens_file" || {
    echo "No tokens.txt found under $source_dir" >&2; exit 1;
  }
  test -n "$card_file" && test -s "$card_file" || {
    echo "No MODEL_CARD found under $source_dir" >&2; exit 1;
  }
  mkdir -p "$target_dir"
  cp "$model_file" "$target_dir/$model_target"
  cp "$tokens_file" "$target_dir/tokens.txt"
  cp "$card_file" "$target_dir/MODEL_CARD"
}

download_extract \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-en_US-joe-medium-int8.tar.bz2" \
  "644527f29eca0ada5595d7b6e4daf6388f5ac0c4870b4d42996a6687fcefeb37" \
  "$WORK_DIR/en.tar.bz2" "$WORK_DIR/en"
download_extract \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-es_ES-davefx-medium-int8.tar.bz2" \
  "8bb8ac1cefb727caec9bd9c6c3185c673c8b42c53bd29bb25d5a7715dac37125" \
  "$WORK_DIR/es.tar.bz2" "$WORK_DIR/es"

normalise_voice "$WORK_DIR/en" "$VOICE_DIR/bundled-en-us" "model.onnx"
normalise_voice "$WORK_DIR/es" "$VOICE_DIR/bundled-es-es" "model.onnx"

for required in \
  "bundled-en-us/model.onnx" \
  "bundled-en-us/tokens.txt" \
  "bundled-en-us/MODEL_CARD" \
  "bundled-es-es/model.onnx" \
  "bundled-es-es/tokens.txt" \
  "bundled-es-es/MODEL_CARD"; do
  test -s "$VOICE_DIR/$required" || {
    echo "Missing normalised voice file: $required" >&2; exit 1;
  }
done
