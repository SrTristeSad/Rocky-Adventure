"""Build a verified local Android test APK or retrieve its local performance report."""
from pathlib import Path
import argparse
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
import zipfile

import validate_local as local
from android_verify import parse_badging, launch_smoke

ROOT = local.ROOT
PACKAGE = "com.srtristesad.rockyadventure.test"
PRESET = "Android Teste"
ABIS = ("armeabi-v7a", "arm64-v8a")


def timestamp():
    return datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")


def required_apk_entries():
    return {"AndroidManifest.xml", "classes.dex", "assets/assets/scenery/stages.json",
            *(f"assets/levels/{i:02d}.json" for i in range(1, 31)),
            *(f"lib/{abi}/libgodot_android.so" for abi in ABIS)}


def inspect_apk(path, root=ROOT):
    """Check the archive's integrity, both engine libraries and exact JSON content.
    This does not replace apksigner verification or installation on a phone.
    """
    with zipfile.ZipFile(path) as archive:
        names = set(archive.namelist())
        missing = required_apk_entries() - names
        if missing:
            raise ValueError("APK missing: " + ", ".join(sorted(missing)))
        if archive.testzip() is not None:
            raise ValueError("APK contains a damaged entry")
        for name in sorted(required_apk_entries()):
            if archive.getinfo(name).file_size <= 0:
                raise ValueError("Empty APK entry: " + name)
            if name.endswith(".json"):
                expected = json.loads((root / name.removeprefix("assets/")).read_text(encoding="utf-8"))
                if json.loads(archive.read(name)) != expected:
                    raise ValueError("APK contains stale or invalid data: " + name)
        if any(n.startswith(("assets/tools/", "assets/docs/", "assets/.validation/")) for n in names):
            raise ValueError("Development-only files included in APK")
    digest = hashlib.sha256()
    with path.open("rb") as file:
        for block in iter(lambda: file.read(1024 * 1024), b""):
            digest.update(block)
    return {"apk": path.name, "bytes": path.stat().st_size, "sha256": digest.hexdigest(),
            "architectures": list(ABIS), "levels_verified": 30, "scenery_verified": True}


def validate_report(raw):
    data = json.loads(raw)
    if not isinstance(data, dict) or data.get("schema") != 1:
        raise ValueError("Unsupported diagnostic report")
    if type(data.get("stage")) is not int or not 1 <= data["stage"] <= 30:
        raise ValueError("Invalid diagnostic stage")
    summary = data.get("summary")
    if not isinstance(summary, dict) or type(summary.get("frames")) is not int or summary["frames"] <= 0:
        raise ValueError("Report does not contain recorded frames")
    if not isinstance(data.get("samples"), list):
        raise ValueError("Invalid sample history")
    return data


def find_sdk(explicit=None):
    if explicit:
        path = Path(explicit).expanduser().resolve()
        if not path.is_dir():
            raise ValueError("Android SDK directory does not exist: " + str(path))
        return path
    candidates = [os.environ.get("ANDROID_HOME"), os.environ.get("ANDROID_SDK_ROOT")]
    if os.environ.get("LOCALAPPDATA"):
        candidates.append(str(Path(os.environ["LOCALAPPDATA"]) / "Android" / "Sdk"))
    candidates.append(str(Path.home() / "Android" / "Sdk"))
    return next((Path(p).expanduser().resolve() for p in candidates if p and Path(p).expanduser().is_dir()), None)


def sdk_tool(sdk, relative, name):
    suffix = ".bat" if os.name == "nt" and name == "apksigner" else ".exe" if os.name == "nt" else ""
    path = sdk / relative / (name + suffix) if sdk else None
    return str(path) if path and path.is_file() else local.executable(name + suffix)


def packaging_tools(sdk):
    tools = tuple(sdk_tool(sdk, Path("build-tools") / "34.0.0", name)
                  for name in ("apksigner", "aapt"))
    if not all(tools):
        raise ValueError("apksigner/aapt not found. Configure Android SDK Build-Tools 34.0.0.")
    return tools


def expected_version():
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    version = re.search(r'^config/version="([^"]+)"
    godot = local.find_godot(args.godot)
    if not godot:
        raise ValueError("Godot 4.3 not found. Use --godot or GODOT_BIN.")
    sdk = find_sdk(args.sdk)
    tools = packaging_tools(sdk)
    folder = args.output.resolve() / timestamp()
    folder.mkdir(parents=True, exist_ok=False)
    report = {"ok": False, "steps": []}
    apk = folder / "rocky-test.apk"
    print("Build folder:", folder, flush=True)

    def step(name, command, seconds, check=None):
        result = local.run_step(name, command, folder, seconds, check)
        report["steps"].append(result)
        if not result["ok"]:
            raise ValueError("Failed step: " + name)
        return (folder / result["log"]).read_text(encoding="utf-8", errors="replace")

    try:
        step("static", [sys.executable, str(ROOT / "tools" / "validate.py")], 120)
        step("version", [godot, "--version"], 20, lambda s: re.search(r"(?m)^4\.3(?:[.\-]|$)", s) is not None)
        step("import", [godot, "--headless", "--path", str(ROOT), "--editor", "--import"], 180,
             lambda s: "SCRIPT ERROR:" not in s)
        step("smoke", [godot, "--headless", "--path", str(ROOT), "--script", "res://tools/smoke.gd"], 180, local.smoke_ok)
        step("export", [godot, "--headless", "--path", str(ROOT), "--export-debug", PRESET, str(apk)], 300,
             lambda s: "SCRIPT ERROR:" not in s and apk.is_file())
        report.update(verify_package(apk, tools, step))
        report["ok"] = True
        print("Test APK:", apk, flush=True)
        print("SHA256:", report["sha256"], flush=True)
        return 0
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        report["error"] = str(exc)
        print("Build failed:", exc, flush=True)
        if apk.exists():
            apk.rename(folder / "rocky-test.unverified")
        return 1
    finally:
        (folder / "build-summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print("Build summary:", folder / "build-summary.json", flush=True)


def collect(args):
    adb = local.executable(args.adb) if args.adb else sdk_tool(find_sdk(args.sdk), Path("platform-tools"), "adb")
    if not adb:
        raise ValueError("ADB not found. Use --adb or --sdk.")
    command = [adb]
    if args.serial:
        command += ["-s", args.serial]
    # run-as accesses only this debuggable test application's private directory.
    result = subprocess.run(command + ["exec-out", "run-as", PACKAGE, "cat", "files/rocky-performance.json"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    if result.returncode != 0:
        raise ValueError("ADB could not read the saved report: " + result.stderr.decode("utf-8", "replace"))
    validate_report(result.stdout)
    args.output.mkdir(parents=True, exist_ok=True)
    path = args.output.resolve() / ("rocky-performance-" + timestamp() + ".json")
    path.write_bytes(result.stdout)
    print("Saved report:", path, flush=True)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    b = sub.add_parser("build", help="Run tests, export and verify a debug APK")
    b.add_argument("--godot")
    b.add_argument("--sdk")
    b.add_argument("--output", type=Path, default=ROOT / ".export" / "android")
    c = sub.add_parser("report", help="Copy a manually saved diagnostic report over USB")
    c.add_argument("--adb")
    c.add_argument("--sdk")
    c.add_argument("--serial")
    c.add_argument("--output", type=Path, default=ROOT / ".validation" / "android")
    for name, help_text in (("verify", "Verify an existing test APK without installing"),
                            ("device", "Verify, install/update and relaunch only the test app")):
        p = sub.add_parser(name, help=help_text)
        p.add_argument("--apk", required=True, type=Path)
        p.add_argument("--sdk")
        p.add_argument("--output", type=Path, default=ROOT / ".validation" / "android")
        if name == "device":
            p.add_argument("--adb")
            p.add_argument("--serial")
    args = parser.parse_args(argv)
    try:
        if args.command == "build":
            return build(args)
        if args.command == "report":
            return collect(args)
        return check_existing(args)
    except (ValueError, OSError, subprocess.TimeoutExpired, zipfile.BadZipFile) as exc:
        print(str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
, project, re.M)
    code = re.search(r'^version/code=(\d+)
    godot = local.find_godot(args.godot)
    if not godot:
        raise ValueError("Godot 4.3 not found. Use --godot or GODOT_BIN.")
    sdk = find_sdk(args.sdk)
    signer = sdk_tool(sdk, Path("build-tools") / "34.0.0", "apksigner")
    if not signer:
        raise ValueError("apksigner not found. Configure Android SDK build-tools 34.0.0 and --sdk.")
    folder = args.output.resolve() / timestamp()
    folder.mkdir(parents=True, exist_ok=False)
    report = {"ok": False, "steps": []}
    apk = folder / "rocky-test.apk"
    print("Build folder:", folder, flush=True)

    def step(name, command, seconds, check=None):
        result = local.run_step(name, command, folder, seconds, check)
        report["steps"].append(result)
        if not result["ok"]:
            raise ValueError("Failed step: " + name)

    try:
        step("static", [sys.executable, str(ROOT / "tools" / "validate.py")], 120)
        step("version", [godot, "--version"], 20, lambda s: re.search(r"(?m)^4\.3(?:[.\-]|$)", s) is not None)
        step("import", [godot, "--headless", "--path", str(ROOT), "--editor", "--import"], 180,
             lambda s: "SCRIPT ERROR:" not in s)
        step("smoke", [godot, "--headless", "--path", str(ROOT), "--script", "res://tools/smoke.gd"], 180, local.smoke_ok)
        step("export", [godot, "--headless", "--path", str(ROOT), "--export-debug", PRESET, str(apk)], 300,
             lambda s: "SCRIPT ERROR:" not in s and apk.is_file())
        report.update(inspect_apk(apk))
        step("signature", [signer, "verify", "--verbose", str(apk)], 120)
        report["ok"] = True
        print("Test APK:", apk, flush=True)
        print("SHA256:", report["sha256"], flush=True)
        return 0
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        report["error"] = str(exc)
        print("Build failed:", exc, flush=True)
        if apk.exists():
            apk.rename(folder / "rocky-test.unverified")
        return 1
    finally:
        (folder / "build-summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print("Build summary:", folder / "build-summary.json", flush=True)


def collect(args):
    adb = local.executable(args.adb) if args.adb else sdk_tool(find_sdk(args.sdk), Path("platform-tools"), "adb")
    if not adb:
        raise ValueError("ADB not found. Use --adb or --sdk.")
    command = [adb]
    if args.serial:
        command += ["-s", args.serial]
    # run-as accesses only this debuggable test application's private directory.
    result = subprocess.run(command + ["exec-out", "run-as", PACKAGE, "cat", "files/rocky-performance.json"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    if result.returncode != 0:
        raise ValueError("ADB could not read the saved report: " + result.stderr.decode("utf-8", "replace"))
    validate_report(result.stdout)
    args.output.mkdir(parents=True, exist_ok=True)
    path = args.output.resolve() / ("rocky-performance-" + timestamp() + ".json")
    path.write_bytes(result.stdout)
    print("Saved report:", path, flush=True)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    b = sub.add_parser("build", help="Run tests, export and verify a debug APK")
    b.add_argument("--godot")
    b.add_argument("--sdk")
    b.add_argument("--output", type=Path, default=ROOT / ".export" / "android")
    c = sub.add_parser("report", help="Copy a manually saved diagnostic report over USB")
    c.add_argument("--adb")
    c.add_argument("--sdk")
    c.add_argument("--serial")
    c.add_argument("--output", type=Path, default=ROOT / ".validation" / "android")
    args = parser.parse_args(argv)
    try:
        return build(args) if args.command == "build" else collect(args)
    except (ValueError, OSError, subprocess.TimeoutExpired, zipfile.BadZipFile) as exc:
        print(str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
, preset, re.M)
    if not version or not code:
        raise ValueError("Project Android version configuration missing")
    return int(code.group(1)), version.group(1)


def verify_package(apk, tools, step):
    signer, aapt = tools
    result = inspect_apk(apk)
    step("signature", [signer, "verify", "--verbose", str(apk)], 120)
    output = step("manifest", [aapt, "dump", "badging", str(apk)], 60)
    code, version = expected_version()
    result["manifest"] = parse_badging(output, PACKAGE, code, version, ABIS)
    return result


def check_existing(args):
    apk = args.apk.resolve()
    sdk = find_sdk(args.sdk)
    tools = packaging_tools(sdk)
    folder = args.output.resolve() / timestamp()
    folder.mkdir(parents=True, exist_ok=False)
    report = {"ok": False, "mode": args.command, "steps": []}
    print("Validation folder:", folder, flush=True)

    def step(name, command, seconds, check=None):
        result = local.run_step(name, command, folder, seconds, check)
        report["steps"].append(result)
        if not result["ok"]:
            raise ValueError("Failed step: " + name)
        return (folder / result["log"]).read_text(encoding="utf-8", errors="replace")

    try:
        report.update(verify_package(apk, tools, step))
        if args.command == "device":
            adb = local.executable(args.adb) if args.adb else sdk_tool(sdk, Path("platform-tools"), "adb")
            if not adb:
                raise ValueError("ADB not found. Use --adb or --sdk.")
            command = [adb] + (["-s", args.serial] if args.serial else [])
            report["device"] = launch_smoke(step, command, apk, report["manifest"], ABIS)
        report["ok"] = True
        print("PASS:", args.command, flush=True)
        return 0
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        report["error"] = str(exc)
        print("Verification failed:", exc, flush=True)
        return 1
    finally:
        (folder / "verification-summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print("Summary:", folder / "verification-summary.json", flush=True)


def build(args):
    godot = local.find_godot(args.godot)
    if not godot:
        raise ValueError("Godot 4.3 not found. Use --godot or GODOT_BIN.")
    sdk = find_sdk(args.sdk)
    signer = sdk_tool(sdk, Path("build-tools") / "34.0.0", "apksigner")
    if not signer:
        raise ValueError("apksigner not found. Configure Android SDK build-tools 34.0.0 and --sdk.")
    folder = args.output.resolve() / timestamp()
    folder.mkdir(parents=True, exist_ok=False)
    report = {"ok": False, "steps": []}
    apk = folder / "rocky-test.apk"
    print("Build folder:", folder, flush=True)

    def step(name, command, seconds, check=None):
        result = local.run_step(name, command, folder, seconds, check)
        report["steps"].append(result)
        if not result["ok"]:
            raise ValueError("Failed step: " + name)

    try:
        step("static", [sys.executable, str(ROOT / "tools" / "validate.py")], 120)
        step("version", [godot, "--version"], 20, lambda s: re.search(r"(?m)^4\.3(?:[.\-]|$)", s) is not None)
        step("import", [godot, "--headless", "--path", str(ROOT), "--editor", "--import"], 180,
             lambda s: "SCRIPT ERROR:" not in s)
        step("smoke", [godot, "--headless", "--path", str(ROOT), "--script", "res://tools/smoke.gd"], 180, local.smoke_ok)
        step("export", [godot, "--headless", "--path", str(ROOT), "--export-debug", PRESET, str(apk)], 300,
             lambda s: "SCRIPT ERROR:" not in s and apk.is_file())
        report.update(inspect_apk(apk))
        step("signature", [signer, "verify", "--verbose", str(apk)], 120)
        report["ok"] = True
        print("Test APK:", apk, flush=True)
        print("SHA256:", report["sha256"], flush=True)
        return 0
    except (ValueError, OSError, zipfile.BadZipFile) as exc:
        report["error"] = str(exc)
        print("Build failed:", exc, flush=True)
        if apk.exists():
            apk.rename(folder / "rocky-test.unverified")
        return 1
    finally:
        (folder / "build-summary.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
        print("Build summary:", folder / "build-summary.json", flush=True)


def collect(args):
    adb = local.executable(args.adb) if args.adb else sdk_tool(find_sdk(args.sdk), Path("platform-tools"), "adb")
    if not adb:
        raise ValueError("ADB not found. Use --adb or --sdk.")
    command = [adb]
    if args.serial:
        command += ["-s", args.serial]
    # run-as accesses only this debuggable test application's private directory.
    result = subprocess.run(command + ["exec-out", "run-as", PACKAGE, "cat", "files/rocky-performance.json"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    if result.returncode != 0:
        raise ValueError("ADB could not read the saved report: " + result.stderr.decode("utf-8", "replace"))
    validate_report(result.stdout)
    args.output.mkdir(parents=True, exist_ok=True)
    path = args.output.resolve() / ("rocky-performance-" + timestamp() + ".json")
    path.write_bytes(result.stdout)
    print("Saved report:", path, flush=True)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    b = sub.add_parser("build", help="Run tests, export and verify a debug APK")
    b.add_argument("--godot")
    b.add_argument("--sdk")
    b.add_argument("--output", type=Path, default=ROOT / ".export" / "android")
    c = sub.add_parser("report", help="Copy a manually saved diagnostic report over USB")
    c.add_argument("--adb")
    c.add_argument("--sdk")
    c.add_argument("--serial")
    c.add_argument("--output", type=Path, default=ROOT / ".validation" / "android")
    args = parser.parse_args(argv)
    try:
        return build(args) if args.command == "build" else collect(args)
    except (ValueError, OSError, subprocess.TimeoutExpired, zipfile.BadZipFile) as exc:
        print(str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
