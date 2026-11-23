#!/usr/bin/env python3
"""Fetch and verify the pinned Android sherpa-onnx AAR for local builds.

This is a build-time download only. The installed AAC app does not download
models or libraries and does not request INTERNET permission.
"""
from __future__ import annotations

import hashlib
import sys
import urllib.request
import zipfile
from pathlib import Path

VERSION = "2.0.1"
ASSET = f"sherpa-onnx-{VERSION}.aar"
AAR_URL = f"https://github.com/k2-fsa/sherpa-onnx/releases/download/v{VERSION}/{ASSET}"
# SHA-256 digest published by the GitHub Release API for this exact asset.
EXPECTED_SHA256 = "a8d09d1d32f3eb8520482c6d3d43fae674681c5b050385967c70a3c2c9bf0ee7"
DESTINATION = Path(__file__).resolve().parents[1] / "app" / "libs" / ASSET


def main() -> int:
    DESTINATION.parent.mkdir(parents=True, exist_ok=True)
    try:
        if not DESTINATION.exists():
            print(f"Downloading official Android AAR {ASSET}...")
            request = urllib.request.Request(
                AAR_URL,
                headers={"User-Agent": "Comunicador-AAC-build/1.0"},
            )
            with urllib.request.urlopen(request, timeout=180) as response:
                DESTINATION.write_bytes(response.read())

        actual = hashlib.sha256(DESTINATION.read_bytes()).hexdigest()
        if actual != EXPECTED_SHA256:
            DESTINATION.unlink(missing_ok=True)
            raise RuntimeError(
                f"SHA-256 mismatch for {ASSET}: expected {EXPECTED_SHA256}, got {actual}"
            )

        with zipfile.ZipFile(DESTINATION) as aar:
            native_entries = [
                name for name in aar.namelist()
                if name.startswith("jni/arm64-v8a/") and name.endswith(".so")
            ]
        if not native_entries:
            raise RuntimeError(
                f"{ASSET} has no arm64-v8a native libraries; refusing to continue"
            )

        print(f"Verified {ASSET} SHA-256: {actual}")
        print(f"Verified Android arm64-v8a native libraries: {len(native_entries)}")
        return 0
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
