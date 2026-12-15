"""Manifest checks and opt-in ADB launch smoke for the Rocky test package."""
import re
import time


FORBIDDEN = {
    "android.permission.INTERNET", "android.permission.READ_EXTERNAL_STORAGE",
    "android.permission.WRITE_EXTERNAL_STORAGE", "android.permission.MANAGE_EXTERNAL_STORAGE",
    "android.permission.READ_MEDIA_IMAGES", "android.permission.READ_MEDIA_VIDEO",
    "android.permission.READ_MEDIA_AUDIO", "android.permission.READ_MEDIA_VISUAL_USER_SELECTED",
}


def parse_badging(output, package, version_code, version_name, abis):
    match = re.search(r"^package: name='([^']+)' versionCode='([^']+)' versionName='([^']*)'", output, re.M)
    if not match or match.groups() != (package, str(version_code), version_name):
        raise ValueError("Unexpected APK package or version")
    if not re.search(r"^application-debuggable\s*$", output, re.M):
        raise ValueError("APK is not debuggable")
    match = re.search(r"^launchable-activity: name='([^']+)'", output, re.M)
    if not match:
        raise ValueError("APK has no launcher activity")
    activity = match.group(1)
    if activity.startswith("."):
        activity = package + activity
    if not re.fullmatch(r"[A-Za-z_$][A-Za-z0-9_$.]*", activity):
        raise ValueError("Unexpected launcher activity name")
    permissions = sorted(set(re.findall(r"^uses-permission(?:-sdk-\d+)?: name='([^']+)'", output, re.M)))
    blocked = FORBIDDEN.intersection(permissions)
    if blocked:
        raise ValueError("Unexpected permission: " + ", ".join(sorted(blocked)))
    match = re.search(r"^native-code:(.*)$", output, re.M)
    found = set(re.findall(r"'([^']+)'", match.group(1))) if match else set()
    if found != set(abis):
        raise ValueError("Unexpected APK native architectures")
    return {"package": package, "version_code": version_code, "version_name": version_name,
            "debuggable": True, "activity": activity, "permissions": permissions,
            "architectures": sorted(found)}


def launch_smoke(step, command, apk, manifest, abis, sleep=time.sleep):
    """Run only after APK validation; step returns its successful log or raises.

    Never clear data, uninstall, downgrade or grant permissions. Relaunch only
    the verified test package. This checks startup, not gameplay or FPS.
    """
    package = manifest["package"]
    component = package + "/" + manifest["activity"]
    step("device-state", command + ["get-state"], 15, lambda s: s.strip() == "device")
    supported = step("device-abi", command + ["shell", "getprop", "ro.product.cpu.abilist"], 15,
                     lambda s: bool(set(s.strip().split(",")) & set(abis)))
    step("install", command + ["install", "-r", str(apk)], 180,
         lambda s: bool(re.search(r"^Success\s*$", s, re.M)))
    step("launch", command + ["shell", "am", "start", "-W", "-S", "-n", component], 60,
         lambda s: bool(re.search(r"^Status: ok\s*$", s, re.M)) and not re.search(r"^Error", s, re.M))
    sleep(3)
    def has_pid(log):
        return bool(re.fullmatch(r"[1-9]\d*(?:\s+[1-9]\d*)*", log.strip()))
    first = step("process-start", command + ["shell", "pidof", package], 15, has_pid)
    sleep(5)
    second = step("process-alive", command + ["shell", "pidof", package], 15, has_pid)
    if set(first.split()) != set(second.split()):
        raise ValueError("Application process changed during startup smoke")
    step("report-access", command + ["shell", "run-as", package, "id"], 15,
         lambda s: s.strip().startswith("uid=") and "not debuggable" not in s)
    return {"device_abis": supported.strip().split(","), "launchable_activity": component,
            "process_survived": True, "run_as_available": True,
            "note": "Startup check only; no gameplay or performance measurement."}
