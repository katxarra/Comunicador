#!/usr/bin/env python3
"""Fetch and verify the pinned Android sherpa runtime and offline voice model.

All downloads happen during developer/CI builds. The installed AAC app does
not download models or libraries and does not request INTERNET permission.
"""
from __future__ import annotations

import hashlib
import shutil
import sys
import tarfile
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
LIB_DIR = ROOT / "app" / "libs"
ASSETS_DIR = ROOT / "app" / "src" / "main" / "assets" / "tts"

RUNTIME_VERSION = "2.0.1"
RUNTIME_ASSET = f"sherpa-onnx-{RUNTIME_VERSION}.aar"
RUNTIME_URL = (
    f"https://github.com/k2-fsa/sherpa-onnx/releases/download/"
    f"v{RUNTIME_VERSION}/{RUNTIME_ASSET}"
)
RUNTIME_SHA256 = "a8d09d1d32f3eb8520482c6d3d43fae674681c5b050385967c70a3c2c9bf0ee7"

MODEL_DIR_NAME = "sherpa-onnx-supertonic-3-tts-int8-2026-05-11"
MODEL_ASSET = f"{MODEL_DIR_NAME}.tar.bz2"
MODEL_URL = (
    "https://github.com/k2-fsa/sherpa-onnx/releases/download/"
    f"tts-models/{MODEL_ASSET}"
)
MODEL_SHA256 = "82fa96f91c4ef8abaae3a14a3f4153facf88bed821d1f7331cec2700f432c427"
MODEL_FILES = (
    "duration_predictor.int8.onnx",
    "text_encoder.int8.onnx",
    "vector_estimator.int8.onnx",
    "vocoder.int8.onnx",
    "tts.json",
    "unicode_indexer.bin",
    "voice.bin",
)


def download(url: str, destination: Path) -> None:
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "Comunicador-AAC-build/1.0"},
    )
    with urllib.request.urlopen(request, timeout=300) as response:
        with destination.open("wb") as output:
            shutil.copyfileobj(response, output)


def verify_sha256(path: Path, expected: str) -> None:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    actual = digest.hexdigest()
    if actual != expected:
        path.unlink(missing_ok=True)
        raise RuntimeError(
            f"SHA-256 mismatch for {path.name}: expected {expected}, got {actual}"
        )
    print(f"Verified SHA-256: {path.name}")


def prepare_runtime() -> None:
    LIB_DIR.mkdir(parents=True, exist_ok=True)
    runtime = LIB_DIR / RUNTIME_ASSET
    if not runtime.exists():
        print(f"Downloading official Android runtime {RUNTIME_ASSET}...")
        download(RUNTIME_URL, runtime)
    verify_sha256(runtime, RUNTIME_SHA256)

    with zipfile.ZipFile(runtime) as aar:
        native_entries = [
            name for name in aar.namelist()
            if name.startswith("jni/arm64-v8a/") and name.endswith(".so")
        ]
    if not native_entries:
        raise RuntimeError(
            f"{RUNTIME_ASSET} has no arm64-v8a native libraries; refusing to continue"
        )
    print(f"Verified Android arm64-v8a runtime libraries: {len(native_entries)}")


def safe_extract_model(archive_path: Path, destination_root: Path) -> None:
    destination_root.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive_path, "r:bz2") as archive:
        for member in archive.getmembers():
            relative = PurePosixPath(member.name)
            if relative.is_absolute() or ".." in relative.parts:
                raise RuntimeError(f"Unsafe model archive path: {member.name}")
            if member.issym() or member.islnk() or not (member.isdir() or member.isfile()):
                raise RuntimeError(f"Unsupported model archive entry: {member.name}")

            destination = destination_root.joinpath(*relative.parts)
            if member.isdir():
                destination.mkdir(parents=True, exist_ok=True)
                continue

            destination.parent.mkdir(parents=True, exist_ok=True)
            source = archive.extractfile(member)
            if source is None:
                raise RuntimeError(f"Could not read model archive entry: {member.name}")
            with source, destination.open("wb") as output:
                shutil.copyfileobj(source, output)


def prepare_model() -> None:
    LIB_DIR.mkdir(parents=True, exist_ok=True)
    ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    archive_path = LIB_DIR / MODEL_ASSET
    model_dir = ASSETS_DIR / MODEL_DIR_NAME
    required = [model_dir / name for name in MODEL_FILES]

    if not all(path.is_file() for path in required):
        if not archive_path.exists():
            print(f"Downloading offline Supertonic voice model {MODEL_ASSET}...")
            download(MODEL_URL, archive_path)
        verify_sha256(archive_path, MODEL_SHA256)

        if model_dir.exists():
            shutil.rmtree(model_dir)
        safe_extract_model(archive_path, ASSETS_DIR)

    missing = [path.name for path in required if not path.is_file()]
    if missing:
        raise RuntimeError(
            "The Supertonic archive is missing required files: " + ", ".join(missing)
        )
    print(f"Verified bundled multilingual voice model: {MODEL_DIR_NAME}")


def main() -> int:
    try:
        prepare_runtime()
        prepare_model()
        return 0
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
