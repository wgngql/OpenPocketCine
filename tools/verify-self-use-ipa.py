#!/usr/bin/env python3
"""Reject a self-use IPA unless its packaged metadata activates the tested mode."""

import argparse
import hashlib
import json
import plistlib
import zipfile
from pathlib import Path


def verify(path, revision=None):
    path = Path(path)
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError("IPA ZIP checksum failure")
        names = archive.namelist()
        app = "Payload/OpenPocketCine.app/"
        info = plistlib.loads(archive.read(app + "Info.plist"))
        expected = {
            "CFBundleShortVersionString": "1.0.0",
            "CFBundleVersion": "2",
            "CFBundleIdentifier": "com.opencapture.openpocketcine",
            "MinimumOSVersion": "17.0",
        }
        for key, value in expected.items():
            if info.get(key) != value:
                raise ValueError(f"Unexpected {key}")
        if str(info.get("OPCSelfUseManualWiFi", "")).lower() not in ("true", "yes", "1"):
            raise ValueError("OPCSelfUseManualWiFi is missing or disabled")
        if revision is not None and info.get("OPCSourceRevision") != revision:
            raise ValueError("Unexpected source revision")
        if app + info["CFBundleExecutable"] not in names:
            raise ValueError("App executable is missing")
        if any(name.endswith("embedded.mobileprovision") for name in names):
            raise ValueError("Expected an unsigned package")
        watches = []
        for name in names:
            if name.startswith(app + "Watch/") and name.endswith(".app/Info.plist"):
                watch = plistlib.loads(archive.read(name))
                if watch["CFBundleVersion"] != "2":
                    raise ValueError("Watch build does not match")
                watches.append(watch["CFBundleIdentifier"])
        if len(watches) != 1:
            raise ValueError("Expected one embedded Watch app")
    with path.open("rb") as package:
        digest = hashlib.file_digest(package, "sha256").hexdigest()
    return {
        "file": path.name, "sha256": digest, "bytes": path.stat().st_size,
        "zipCRC": "passed", "version": info["CFBundleShortVersionString"],
        "build": info["CFBundleVersion"], "bundle": info["CFBundleIdentifier"],
        "minimumOS": info["MinimumOSVersion"], "manualWiFi": info["OPCSelfUseManualWiFi"],
        "sourceRevision": info.get("OPCSourceRevision"), "watch": watches,
        "provisioning": "unsigned; sign locally before installation",
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path)
    parser.add_argument("--revision")
    args = parser.parse_args()
    print(json.dumps(verify(args.ipa, args.revision), indent=2))
