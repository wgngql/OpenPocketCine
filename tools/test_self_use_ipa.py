"""Synthetic package fixtures; never load a tester's report or credentials."""

import importlib.util
import plistlib
import tempfile
import unittest
import zipfile
from pathlib import Path

SPEC = importlib.util.spec_from_file_location("verify_ipa", Path(__file__).with_name("verify-self-use-ipa.py"))
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class SelfUseIPATests(unittest.TestCase):
    def package(self, directory, *, flag="YES", build="2", watch="2", revision="synthetic-revision", binary=True,
                languages=False):
        path = Path(directory) / "test.ipa"
        info = {
            "CFBundleShortVersionString": "1.0.0", "CFBundleVersion": build,
            "CFBundleIdentifier": "com.opencapture.openpocketcine", "MinimumOSVersion": "17.0",
            "CFBundleExecutable": "OpenPocketCine", "OPCSourceRevision": revision,
        }
        if flag is not None:
            info["OPCSelfUseManualWiFi"] = flag
        fmt = plistlib.FMT_BINARY if binary else plistlib.FMT_XML
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr("Payload/OpenPocketCine.app/Info.plist", plistlib.dumps(info, fmt=fmt))
            archive.writestr("Payload/OpenPocketCine.app/OpenPocketCine", b"synthetic executable")
            archive.writestr("Payload/OpenPocketCine.app/Watch/Test.app/Info.plist", plistlib.dumps({
                "CFBundleIdentifier": "com.opencapture.openpocketcine.watchkitapp", "CFBundleVersion": watch,
            }, fmt=fmt))
            if languages:
                for language, word in (("en", "Continue"), ("zh-Hans", "继续")):
                    archive.writestr(f"Payload/OpenPocketCine.app/{language}.lproj/Localizable.strings",
                                     plistlib.dumps({"Continue": word}, fmt=plistlib.FMT_BINARY))
        return path

    def test_accepts_explicit_mode_in_xml_and_binary_packages(self):
        with tempfile.TemporaryDirectory() as directory:
            for binary in (True, False):
                with self.subTest(binary=binary):
                    result = MODULE.verify(self.package(directory, binary=binary), "synthetic-revision")
                    self.assertEqual(result["build"], "2")
                    self.assertEqual(result["manualWiFi"], "YES")

    def test_rejects_missing_disabled_or_unexpanded_mode(self):
        with tempfile.TemporaryDirectory() as directory:
            for flag in (None, "NO", "", "$(OPC_SELF_USE_MANUAL_WIFI)"):
                with self.subTest(flag=flag), self.assertRaisesRegex(ValueError, "OPCSelfUseManualWiFi"):
                    MODULE.verify(self.package(directory, flag=flag))

    def test_rejects_wrong_version_watch_or_revision(self):
        with tempfile.TemporaryDirectory() as directory:
            for changes in ({"build": "1"}, {"watch": "1"}, {"revision": "wrong"}):
                with self.subTest(changes=changes), self.assertRaises(ValueError):
                    MODULE.verify(self.package(directory, **changes), "synthetic-revision")

    def test_build_three_requires_both_compiled_languages(self):
        with tempfile.TemporaryDirectory() as directory:
            missing = self.package(directory, build="3", watch="3")
            with self.assertRaisesRegex(ValueError, "Missing packaged language"):
                MODULE.verify(missing, build="3", require_languages=True)
            complete = self.package(directory, build="3", watch="3", languages=True)
            result = MODULE.verify(complete, build="3", require_languages=True)
            self.assertEqual(result["languages"], ["en", "zh-Hans"])


if __name__ == "__main__":
    unittest.main()
