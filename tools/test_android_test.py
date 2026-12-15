import json
from pathlib import Path
import tempfile
import unittest
import zipfile

import android_test as android


class AndroidPackageTests(unittest.TestCase):
    def fixture(self, root, omit=None, stale=None, extra=None):
        path = root / "fixture.apk"
        with zipfile.ZipFile(path, "w") as archive:
            for name in sorted(android.required_apk_entries()):
                if name.endswith(".json"):
                    src = root / name.removeprefix("assets/")
                    src.parent.mkdir(parents=True, exist_ok=True)
                    src.write_text('{"test": 1}', encoding="utf-8")
                    content = b'{"test": 2}' if name == stale else src.read_bytes()
                else:
                    content = b"fixture"
                if name != omit:
                    archive.writestr(name, content)
            if extra:
                archive.writestr(extra, "development only")
        return path

    def test_complete_archive(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            report = android.inspect_apk(self.fixture(root), root)
            self.assertEqual(report["levels_verified"], 30)
            self.assertEqual(len(report["sha256"]), 64)
            self.assertEqual(report["architectures"], list(android.ABIS))

    def test_missing_level_and_library(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in ("assets/levels/30.json", "lib/arm64-v8a/libgodot_android.so"):
                with self.assertRaisesRegex(ValueError, "APK missing"):
                    android.inspect_apk(self.fixture(root, omit=name), root)

    def test_stale_map_and_development_file(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            with self.assertRaisesRegex(ValueError, "stale"):
                android.inspect_apk(self.fixture(root, stale="assets/levels/01.json"), root)
            with self.assertRaisesRegex(ValueError, "Development-only"):
                android.inspect_apk(self.fixture(root, extra="assets/tools/smoke.gd"), root)

    def test_report_schema(self):
        data = {"schema": 1, "stage": 30, "summary": {"frames": 60}, "samples": []}
        self.assertEqual(android.validate_report(json.dumps(data).encode()), data)
        for invalid in ({}, dict(data, stage=31), dict(data, summary={"frames": 0}), dict(data, samples=None)):
            with self.assertRaises(ValueError):
                android.validate_report(json.dumps(invalid).encode())
        with self.assertRaises(ValueError):
            android.validate_report(b"run-as: package not debuggable")


if __name__ == "__main__":
    unittest.main()
