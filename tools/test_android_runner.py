"""Exercise the entire Python entry point with simulated tools, not a real APK."""
import ast
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch
import zipfile

import android_test as android


class AndroidRunnerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.project = self.root / "project.godot"
        self.preset = self.root / "export_presets.cfg"
        self.project.write_text('config/version="0.55.1"\n', encoding="utf-8")
        self.preset.write_text('version/code=57\n', encoding="utf-8")
        root_patch = patch.object(android, "ROOT", self.root)
        root_patch.start()
        self.addCleanup(root_patch.stop)
        self.fixture = self.root / "fixture.apk"
        with zipfile.ZipFile(self.fixture, "w") as archive:
            for name in sorted(android.required_apk_entries()):
                raw = b"fixture"
                if name.endswith(".json"):
                    p = self.root / name.removeprefix("assets/")
                    p.parent.mkdir(parents=True, exist_ok=True)
                    raw = b'{"fixture":true}'
                    p.write_bytes(raw)
                archive.writestr(name, raw)
        self.badging = (f"package: name='{android.PACKAGE}' versionCode='57' versionName='0.55.1'\n"
                        "application-debuggable\nlaunchable-activity: name='com.godot.game.GodotApp'\n"
                        "native-code: 'arm64-v8a' 'armeabi-v7a'\n")

    def test_source_has_one_entry_point(self):
        tree = ast.parse(Path(android.__file__).read_text(encoding="utf-8"))
        defs = [node.name for node in tree.body if isinstance(node, ast.FunctionDef)]
        for name in ("expected_version", "verify_package", "build", "collect", "check_existing", "main"):
            self.assertEqual(defs.count(name), 1, name)

    def test_version_contract(self):
        self.assertEqual(android.expected_version(), (57, "0.55.1"))
        self.preset.write_text("version/code=57\nversion/code=58\n")
        with self.assertRaises(ValueError):
            android.expected_version()
        self.preset.write_text("version/code=0\n")
        with self.assertRaises(ValueError):
            android.expected_version()
        self.preset.write_text("version/code=57\n")
        self.project.write_text('config/version=""\n')
        with self.assertRaises(ValueError):
            android.expected_version()

    def run_command(self, command, override=None):
        calls = []
        logs = {"version": "4.3.stable.official\n", "smoke": "\n".join(f"Instantiated stage {i:02d}" for i in range(1, 31)) + "\nSmoke test failures: 0\n", "manifest": self.badging}
        logs.update(override or {})
        def step(name, argv, folder, timeout, check=None):
            calls.append((name, argv))
            if name == "export":
                shutil.copyfile(self.fixture, argv[-1])
            output = logs.get(name, "OK\n")
            p = folder / (name + ".log")
            p.write_text(output, encoding="utf-8")
            ok = check is None or bool(check(output))
            return {"step": name, "ok": ok, "log": p.name}
        out = self.root / "runs"
        with patch.object(android.local, "run_step", side_effect=step), \
             patch.object(android.local, "find_godot", return_value="godot"), \
             patch.object(android, "packaging_tools", return_value=("apksigner", "aapt")):
            code = android.main(command + ["--output", str(out)])
        folder = next(out.iterdir())
        return code, calls, folder

    def test_build_checks_signature_and_manifest(self):
        code, calls, folder = self.run_command(["build"])
        self.assertEqual(code, 0)
        self.assertEqual([name for name, _ in calls], ["static", "version", "import", "smoke", "export", "signature", "manifest"])
        self.assertEqual(calls[-2][1][0], "apksigner")
        self.assertEqual(calls[-1][1][:3], ["aapt", "dump", "badging"])
        report = json.loads((folder / "build-summary.json").read_text())
        self.assertTrue(report["ok"])
        self.assertEqual(report["manifest"]["version_code"], 57)
        self.assertTrue((folder / "rocky-test.apk").is_file())

    def test_failed_smoke_stops_export(self):
        code, calls, folder = self.run_command(["build"], {"smoke": "Smoke test failures: 1\n"})
        self.assertEqual(code, 1)
        self.assertEqual(calls[-1][0], "smoke")
        self.assertFalse((folder / "rocky-test.apk").exists())
        self.assertFalse(json.loads((folder / "build-summary.json").read_text())["ok"])

    def test_bad_manifest_quarantines_package(self):
        code, calls, folder = self.run_command(["build"], {"manifest": self.badging.replace("versionCode='57'", "versionCode='56'")})
        self.assertEqual(code, 1)
        self.assertEqual(calls[-1][0], "manifest")
        self.assertFalse((folder / "rocky-test.apk").exists())
        self.assertTrue((folder / "rocky-test.unverified").is_file())
        self.assertFalse(json.loads((folder / "build-summary.json").read_text())["ok"])

    def test_verify_existing_never_installs(self):
        code, calls, folder = self.run_command(["verify", "--apk", str(self.fixture)])
        self.assertEqual(code, 0)
        self.assertEqual([name for name, _ in calls], ["signature", "manifest"])
        self.assertTrue(json.loads((folder / "verification-summary.json").read_text())["ok"])


if __name__ == "__main__":
    unittest.main()
