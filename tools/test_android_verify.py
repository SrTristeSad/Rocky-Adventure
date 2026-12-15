import unittest
from pathlib import Path

from android_verify import parse_badging, launch_smoke

PACKAGE = "com.srtristesad.rockyadventure.test"
ABIS = ("armeabi-v7a", "arm64-v8a")
BADGING = f"""package: name='{PACKAGE}' versionCode='55' versionName='0.54.1'
application-debuggable
uses-permission: name='android.permission.VIBRATE'
launchable-activity: name='com.godot.game.GodotApp' label='Rocky Adventure Teste' icon=''
native-code: 'arm64-v8a' 'armeabi-v7a'
"""


class AndroidVerificationTests(unittest.TestCase):
    def parse(self, data=BADGING):
        return parse_badging(data, PACKAGE, 55, "0.54.1", ABIS)

    def test_manifest_contract(self):
        result = self.parse()
        self.assertEqual(result["package"], PACKAGE)
        self.assertTrue(result["debuggable"])
        self.assertEqual(result["activity"], "com.godot.game.GodotApp")
        self.assertEqual(result["permissions"], ["android.permission.VIBRATE"])

    def test_reject_wrong_version_package_debug_and_launcher(self):
        for data in (BADGING.replace(PACKAGE, "com.example.other"), BADGING.replace("'55'", "'54'"),
                     BADGING.replace("'0.54.1'", "'0.54.0'"), BADGING.replace("application-debuggable\n", ""),
                     BADGING.replace("launchable-activity:", "activity:"),
                     BADGING.replace("com.godot.game.GodotApp", "invalid activity")):
            with self.subTest(data=data), self.assertRaises(ValueError):
                self.parse(data)

    def test_reject_permission_and_architecture(self):
        for permission in ("INTERNET", "WRITE_EXTERNAL_STORAGE", "READ_MEDIA_IMAGES"):
            with self.subTest(permission=permission), self.assertRaisesRegex(ValueError, "permission"):
                self.parse(BADGING + f"uses-permission-sdk-23: name='android.permission.{permission}'\n")
        with self.assertRaisesRegex(ValueError, "architectures"):
            self.parse(BADGING.replace(" 'armeabi-v7a'", ""))

    def fake_step(self, override=None):
        logs = {"device-state": "device\n", "device-abi": "arm64-v8a,armeabi-v7a\n",
                "install": "Performing Streamed Install\nSuccess\n", "launch": "Status: ok\n",
                "process-start": "123\n", "process-alive": "123\n", "report-access": "uid=10123(u0_a123)\n"}
        logs.update(override or {})
        calls = []
        def step(name, command, timeout, check):
            calls.append((name, command))
            if not check(logs[name]):
                raise ValueError("Failed step: " + name)
            return logs[name]
        return step, calls

    def test_successful_launch_plan(self):
        step, calls = self.fake_step()
        result = launch_smoke(step, ["adb", "-s", "device-1"], Path("test.apk"), self.parse(), ABIS, sleep=lambda _: None)
        self.assertTrue(result["process_survived"])
        self.assertEqual([name for name, _ in calls], ["device-state", "device-abi", "install", "launch", "process-start", "process-alive", "report-access"])
        commands = [command for _, command in calls]
        self.assertIn(["adb", "-s", "device-1", "install", "-r", "test.apk"], commands)
        for command in commands:
            self.assertFalse({"uninstall", "clear", "-d", "-g"}.intersection(command))

    def test_aborts_before_install_or_on_bad_launch(self):
        for override, final_step in (({"device-state": "unauthorized"}, "device-state"),
                                      ({"device-abi": "x86_64"}, "device-abi"),
                                      ({"install": "Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE]"}, "install"),
                                      ({"launch": "Error type 3"}, "launch"),
                                      ({"process-alive": ""}, "process-alive"),
                                      ({"process-alive": "456"}, "process-alive"),
                                      ({"report-access": "run-as: package not debuggable"}, "report-access")):
            with self.subTest(override=override):
                step, calls = self.fake_step(override)
                with self.assertRaises(ValueError):
                    launch_smoke(step, ["adb"], Path("test.apk"), self.parse(), ABIS, sleep=lambda _: None)
                self.assertEqual(calls[-1][0], final_step)


if __name__ == "__main__":
    unittest.main()
