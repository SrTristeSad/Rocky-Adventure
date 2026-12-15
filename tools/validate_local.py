"""Run Rocky's validation locally, with separate logs even when a step fails."""
from pathlib import Path
import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def executable(value):
    p = Path(value).expanduser()
    if p.is_file():
        return str(p.resolve())
    return shutil.which(value)


def find_godot(explicit=None):
    configured = explicit or os.environ.get("GODOT_BIN")
    if configured:
        return executable(configured)
    for name in ("godot4", "godot", "Godot_v4.3-stable_win64_console.exe"):
        found = shutil.which(name)
        if found:
            return found
    for folder in (ROOT, ROOT / "bin"):
        for p in sorted(folder.glob("Godot_v4.3*console.exe")):
            if p.is_file():
                return str(p.resolve())
    return None


def smoke_ok(log):
    return ("SCRIPT ERROR:" not in log and "Smoke test failures: 0" in log
            and re.findall(r"^Instantiated stage (\d{2})\s*$", log, re.M)
            == [f"{i:02d}" for i in range(1, 31)])


def run_step(name, cmd, folder, timeout, check=None, env=None):
    path = folder / (name + ".log")
    print(f"[{name}]", flush=True)
    code = None
    error = ""
    with path.open("wb") as log:
        try:
            result = subprocess.run(cmd, cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                                    stdout=log, stderr=subprocess.STDOUT, timeout=timeout)
            code = result.returncode
        except subprocess.TimeoutExpired:
            error = f"Timeout ({timeout}s)"
        except OSError as exc:
            error = str(exc)
        if error:
            log.write(("\n[runner] " + error + "\n").encode("utf-8", "replace"))
    output = path.read_text(encoding="utf-8", errors="replace")
    ok = code == 0 and (check is None or check(output))
    if not ok and not error:
        error = f"Exit code {code}" if code != 0 else "Required validation markers missing or script error"
    print("PASS" if ok else "FAIL: " + error, flush=True)
    if not ok:
        print("\n".join(output.splitlines()[-40:]), flush=True)
    return {"step": name, "ok": ok, "exit_code": code, "error": error, "log": path.name}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Godot 4.3 executable (prefer _console.exe on Windows)")
    parser.add_argument("--static-only", action="store_true", help="Python checks without Godot")
    parser.add_argument("--visual", action="store_true", help="Render all 90 views; requires a display")
    parser.add_argument("--output", type=Path, default=ROOT / ".validation", help="Parent log directory")
    args = parser.parse_args(argv)
    if args.static_only and args.visual:
        parser.error("--visual requires Godot")
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    folder = args.output.resolve() / stamp
    folder.mkdir(parents=True, exist_ok=False)
    report = {"mode": "static" if args.static_only else "runtime+visual" if args.visual else "runtime",
              "ok": False, "steps": []}
    print("Logs:", folder, flush=True)

    def step(name, cmd, timeout, check=None, env=None):
        result = run_step(name, cmd, folder, timeout, check, env)
        report["steps"].append(result)
        return result["ok"]

    def validate():
        if not step("static", [sys.executable, "tools/validate.py"], 120):
            return False
        if args.static_only:
            return True
        godot = find_godot(args.godot)
        if godot is None:
            report["error"] = "Godot 4.3 not found. Set GODOT_BIN or pass --godot with its executable path."
            print(report["error"], flush=True)
            return False
        if not step("version", [godot, "--version"], 20,
                    lambda s: re.search(r"(?m)^4\.3(?:[.\-]|$)", s) is not None):
            return False
        if not step("import", [godot, "--headless", "--path", str(ROOT), "--editor", "--import"], 180,
                    lambda s: "SCRIPT ERROR:" not in s):
            return False
        if not step("smoke", [godot, "--headless", "--path", str(ROOT), "--script", "res://tools/smoke.gd"], 180, smoke_ok):
            return False
        if args.visual:
            images = folder / "visual"
            images.mkdir()
            env = os.environ.copy()
            env["ROCKY_CAPTURE_DIR"] = str(images)
            if not step("visual", [godot, "--path", str(ROOT), "--rendering-method", "gl_compatibility",
                                   "--audio-driver", "Dummy", "--script", "res://tools/capture_stages.gd"], 240,
                        lambda s: "SCRIPT ERROR:" not in s and "Visual capture failures: 0" in s, env):
                return False
            if not step("gallery", [sys.executable, "tools/visual_gallery.py", str(images)], 90):
                return False
        return True

    try:
        report["ok"] = validate()
    except KeyboardInterrupt:
        report["error"] = "Interrupted by user"
    finally:
        (folder / "summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print("Validation passed" if report["ok"] else "Validation failed or incomplete", flush=True)
    print("Summary:", folder / "summary.json", flush=True)
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
