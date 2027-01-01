import importlib.machinery
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
LOADER = importlib.machinery.SourceFileLoader("health_adapter", str(ROOT / "scripts/health-adapter"))
HEALTH = importlib.util.module_from_spec(importlib.util.spec_from_loader(LOADER.name, LOADER))
LOADER.exec_module(HEALTH)


def answer(stdout="", code=0):
    return subprocess.CompletedProcess([], code, stdout, "")


class SystemHealthTests(unittest.TestCase):
    def test_only_units_that_failed_are_restarted(self):
        calls = []
        failed = {"system": ["a.service"], "user": ["b.service"]}

        def run(*command, timeout=20):
            calls.append(command)
            scope = "user" if "--user" in command else "system"
            if "--failed" in command:
                return answer("".join(f"{unit} loaded failed failed x\n" for unit in failed[scope]))
            failed[scope] = []
            return answer()
        with mock.patch.object(HEALTH, "run", side_effect=run):
            self.assertEqual(HEALTH.restart_services(), [])
        self.assertEqual([call for call in calls if "restart" in call],
                         [("systemctl", "restart", "a.service"), ("systemctl", "--user", "restart", "b.service")])

    def test_unknown_repairs_never_run_a_command(self):
        with mock.patch.object(HEALTH, "run") as run:
            for action in ("", "reboot", "restart-services; x", "clean-packages"):
                self.assertFalse(HEALTH.fix(action)["ok"])
        run.assert_not_called()

    def test_failed_repair_says_what_is_still_down(self):
        with mock.patch.object(HEALTH, "restart_services", return_value=["a.service"]):
            result = HEALTH.fix("restart-services")
        self.assertFalse(result["ok"])
        self.assertIn("a.service", result["error"])

    def test_restore_points_count_package_differences(self):
        with tempfile.TemporaryDirectory() as temporary:
            index = Path(temporary) / "points.json"
            index.write_text(json.dumps({"schema": 1, "bootable": True, "points": [
                {"id": "20261228T024744Z-pre-upgrade", "created_utc": "2026-12-28T02:47:45+00:00", "packages": ["a 1", "gone 1", "same 1"]}]}))
            with mock.patch.object(HEALTH, "INDEX", index), mock.patch.object(HEALTH, "run", return_value=answer("a 2\nsame 1\nnew 1\n")):
                points = HEALTH.restore_points()
        self.assertTrue(points["bootable"])
        self.assertEqual(points["points"][0]["changes"], 3)
        with mock.patch.object(HEALTH, "INDEX", Path("/nonexistent")):
            self.assertEqual(HEALTH.restore_points()["points"], [])

    def test_report_hides_personal_details(self):
        text = ("igor@box: /home/igor/x /home/other/y mail me@example.org 192.168.1.20 fe80::1ff:fe23:4567:890a "
                "aa:bb:cc:dd:ee:ff 1b4e28ba-2fa1-11d2-883f-0016d3cca427 ssid 'My Wifi' token=abc123 on box 12:34:56 mesa 1:26.3.3-1 igor-base 1.0.6-5")
        with mock.patch.dict(HEALTH.os.environ, {"USER": "igor", "HOME": "/home/igor"}), \
                mock.patch.object(HEALTH.os, "uname", return_value=mock.Mock(nodename="box")):
            clean = HEALTH.redact(text)
        for secret in ("/home/igor", "/home/other", "me@example", "192.168", "fe80", "aa:bb", "1b4e28ba", "My Wifi", "abc123", " box", "igor@"):
            self.assertNotIn(secret, clean)
        for kept in ("12:34:56", "1:26.3.3-1", "igor-base 1.0.6-5"):
            self.assertIn(kept, clean)

    def test_patch_releases_of_qt_do_not_alarm(self):
        for installed, warned in (("6.12.1-2", False), ("6.13.0-1", True)):
            risk = HEALTH.sibling("update-risk")
            risk.quickshell_qt = lambda: "6.12.0"
            with mock.patch.object(HEALTH, "sibling", return_value=risk), mock.patch.object(HEALTH, "run", return_value=answer(f"qt6-base {installed}\n")):
                self.assertEqual(bool(HEALTH.shell_item()), warned)

    def test_missing_modules_ask_for_a_restart(self):
        with mock.patch.object(HEALTH.os, "uname", return_value=mock.Mock(release="0.0.0-missing")):
            self.assertEqual(HEALTH.restart_item()["action"], "restart")

    def test_problems_come_first_and_old_restores_are_forgotten(self):
        items = [HEALTH.item("a", "ok", "a"), HEALTH.item("b", "warn", "b")]
        with mock.patch.multiple(HEALTH, services_item=lambda: items[0], doctor_items=lambda: [items[1]],
                                 disk_items=lambda: [HEALTH.item("c", "problem", "c")], restart_item=lambda: items[0],
                                 shell_item=lambda: None, configuration_item=lambda: None,
                                 restore_points=lambda: {"points": [{}]}, last_restore=lambda: None):
            self.assertEqual([entry["id"] for entry in HEALTH.status()["items"]], ["c", "b", "a", "a"])
        with tempfile.TemporaryDirectory() as temporary:
            record = Path(temporary) / "record.json"
            with mock.patch.object(HEALTH, "RESTORE_RECORD", record):
                record.write_text('{"restored_utc":"2020-01-01T00:00:00Z"}')
                self.assertIsNone(HEALTH.last_restore())
                now = HEALTH.dt.datetime.now(HEALTH.dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
                record.write_text(json.dumps({"status": "failed", "restored_utc": now}))
                self.assertEqual(HEALTH.last_restore()["status"], "failed")


if __name__ == "__main__":
    unittest.main()
