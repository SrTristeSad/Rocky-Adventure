import tempfile
from pathlib import Path
import sys
import unittest
from unittest.mock import patch
import validate_local as runner


class RunnerTests(unittest.TestCase):
    def test_smoke_markers(self):
        complete = "\n".join(f"Instantiated stage {i:02d}" for i in range(1, 31)) + "\nSmoke test failures: 0\n"
        self.assertTrue(runner.smoke_ok(complete))
        self.assertFalse(runner.smoke_ok(complete.replace("Instantiated stage 03\n", "")))
        self.assertFalse(runner.smoke_ok(complete + "SCRIPT ERROR: test"))
        self.assertFalse(runner.smoke_ok(complete.replace("failures: 0", "failures: 1")))

    def test_step_results_and_logs(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            ok = runner.run_step("ok", [sys.executable, "-c", "print('marker')"], path, 10, lambda s: "marker" in s)
            self.assertTrue(ok["ok"])
            self.assertIn("marker", (path / "ok.log").read_text())
            fail = runner.run_step("fail", [sys.executable, "-c", "raise SystemExit(7)"], path, 10)
            self.assertFalse(fail["ok"])
            self.assertEqual(fail["exit_code"], 7)
            missing = runner.run_step("missing", [sys.executable, "-c", "print('x')"], path, 10, lambda s: "marker" in s)
            self.assertFalse(missing["ok"])
            timeout = runner.run_step("timeout", [sys.executable, "-c", "import time; time.sleep(2)"], path, .1)
            self.assertFalse(timeout["ok"])
            self.assertIn("Timeout", (path / "timeout.log").read_text())

    def test_explicit_executable(self):
        self.assertEqual(runner.find_godot(sys.executable), str(Path(sys.executable).resolve()))
        with patch.dict("os.environ", {"GODOT_BIN": "missing-godot-executable-xyz"}):
            self.assertIsNone(runner.find_godot())

    def test_static_only_and_failure_summary(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "tools").mkdir()
            fixture = root / "tools" / "validate.py"
            fixture.write_text("print('static fixture passed')\n")
            with patch.object(runner, "ROOT", root):
                self.assertEqual(runner.main(["--static-only"]), 0)
                fixture.write_text("raise SystemExit(1)\n")
                self.assertEqual(runner.main(["--static-only"]), 1)
            summaries = list((root / ".validation").glob("*/summary.json"))
            self.assertEqual(len(summaries), 2)
            import json
            self.assertEqual(sorted(json.loads(p.read_text())["ok"] for p in summaries), [False, True])


if __name__ == "__main__":
    unittest.main()
