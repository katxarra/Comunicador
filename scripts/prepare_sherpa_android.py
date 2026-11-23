#!/usr/bin/env python3
"""Fetch and verify the pinned Android sherpa-onnx AAR for local builds.

This is a build-time download only. The installed AAC app does not download
models or libraries and does not request INTERNET permission.
"""
from __future__ import annotations

import hashlib
import re
import sys
import urllib.request
import zipfile
from pathlib import Path

VERSION = "2.0.1"
ASSET = f"sherpa-onnx-{VERSION}.aar"
BASE_URL = f"https://github.com/k2-fsa/sherpa-onnx/releases/download/v{VERSION}"
CHECKSUM_URL = f"{BASE_URL}/checksum.txt"
AAR_URL = f"{BASE_URL}/{ASSET}"
DESTINATION = Path(__file__).resolve().parents[1] / "app" / "libs" / ASSET


def download(url: str, destination: Path) -> None:
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "Comunicador-AAC-build/1.0"},
    )
    with urllib.request.urlopen(request, timeout=120) as response:
        destination.write_bytes(response.read())


def expected_sha256(checksum_text: str) -> str:
    for line in checksum_text.splitlines():
        if ASSET not in line:
            continue
        match = re.search(r"\b([0-9a-fA-F]{64})\b", line)
        if match:
            return match.group(1).lower()
    raise RuntimeError(f"No SHA-256 entry for {ASSET} in upstream checksum.txt")


def main() -> int:
    DESTINATION.parent.mkdir(parents=True, exist_ok=True)
    checksum_file = DESTINATION.parent / "sherpa-onnx-checksum.txt"
    try:
        print(f"Downloading upstream checksum for sherpa-onnx v{VERSION}...")
        download(CHECKSUM_URL, checksum_file)
        expected = expected_sha256(checksum_file.read_text(encoding="utf-8"))

        if not DESTINATION.exists():
            print(f"Downloading Android AAR ({ASSET})...")
            download(AAR_URL, DESTINATION)

        actual = hashlib.sha256(DESTINATION.read_bytes()).hexdigest()
        if actual != expected:
            DESTINATION.unlink(missing_ok=True)
            raise RuntimeError(
                f"SHA-256 mismatch for {ASSET}: expected {expected}, got {actual}"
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
