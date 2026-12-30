from importlib.machinery import SourceFileLoader
from pathlib import Path
from types import SimpleNamespace
import tempfile
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
monitor = SourceFileLoader("spectrum_resource_monitor", str(ROOT / "scripts" / "resource-monitor")).load_module()


class ResourceMonitorTests(unittest.TestCase):
    def test_memory_levels_include_swap_pressure(self):
        healthy = {"MemTotal": 16_000, "MemAvailable": 8_000, "SwapTotal": 4_000, "SwapFree": 3_000}
        warning = {"MemTotal": 16_000, "MemAvailable": 2_000, "SwapTotal": 4_000, "SwapFree": 2_000}
        critical = {"MemTotal": 16_000, "MemAvailable": 1_000, "SwapTotal": 4_000, "SwapFree": 0}

        self.assertEqual(monitor.memory_level(healthy)[0], 0)
        self.assertEqual(monitor.memory_level(warning)[0], 1)
        self.assertEqual(monitor.memory_level(critical)[0], 2)

    def test_nearly_full_swap_warns_before_ram_is_critical(self):
        values = {"MemTotal": 16_000, "MemAvailable": 3_500, "SwapTotal": 4_000, "SwapFree": 400}
        level, _available, swap = monitor.memory_level(values)

        self.assertEqual(level, 1)
        self.assertEqual(swap, 90)

    def test_full_swap_does_not_warn_after_ram_recovers(self):
        values = {"MemTotal": 16_000, "MemAvailable": 8_000, "SwapTotal": 4_000, "SwapFree": 0}

        self.assertEqual(monitor.memory_level(values)[0], 0)

    def test_gaming_warns_earlier_only_when_swap_is_nearly_full(self):
        values = {"MemTotal": 16_000, "MemAvailable": 5_200, "SwapTotal": 8_000, "SwapFree": 900}
        self.assertEqual(monitor.memory_level(values)[0], 0)
        self.assertEqual(monitor.memory_level(values, gaming=True)[0], 1)
        self.assertEqual(monitor.memory_level({**values, "SwapFree": 1_300}, gaming=True)[0], 0)
        self.assertEqual(monitor.memory_level({**values, "MemAvailable": 5_400}, gaming=True)[0], 0)

    def test_tmp_usage_requires_a_matching_tmpfs_mount(self):
        with tempfile.TemporaryDirectory() as directory:
            mountinfo = Path(directory) / "mountinfo"
            mountinfo.write_text(
                "28 19 0:42 / /tmp rw - tmpfs tmpfs rw\n"
                "29 19 0:43 / /tmp rw - btrfs /dev/nvme rw\n",
                encoding="utf-8",
            )
            with patch.object(Path, "stat", return_value=SimpleNamespace(st_dev=monitor.os.makedev(0, 42))), \
                    patch.object(monitor.shutil, "disk_usage", return_value=SimpleNamespace(used=2 * monitor.GIB)):
                self.assertEqual(monitor.ram_backed_tmp_usage(mountinfo), 2 * monitor.GIB)
            with patch.object(Path, "stat", return_value=SimpleNamespace(st_dev=monitor.os.makedev(0, 43))):
                self.assertEqual(monitor.ram_backed_tmp_usage(mountinfo), 0)

    def test_gaming_warning_identifies_ram_backed_tmp_and_resident_processes(self):
        values = {"MemTotal": 16_000_000, "MemAvailable": 5_200_000, "SwapTotal": 8_000_000, "SwapFree": 900_000}
        with patch.object(monitor, "read_key_values", return_value=values), \
                patch.object(monitor, "ram_backed_tmp_usage", return_value=5 * monitor.GIB), \
                patch.object(monitor, "largest_memory_processes", return_value=[("Wow.exe", 3 * 1024**2)]), \
                patch.object(monitor, "notify") as send:
            monitor.ResourceMonitor().check_memory(now=0, gaming=True)
        send.assert_called_once()
        tag, level, title, body = send.call_args.args
        self.assertEqual((tag, level, title), ("memory", 1, "Gaming memory headroom is low"))
        self.assertIn("RAM-backed /tmp files: 5.0 GiB across RAM and swap", body)
        self.assertIn("Largest resident processes: Wow.exe 3.0 GiB", body)

    def test_game_scan_slows_only_when_idle_on_battery(self):
        idle = {"active": False, "detected": False}
        self.assertEqual(monitor.game_poll_seconds(idle, True), 5)
        self.assertEqual(monitor.game_poll_seconds(idle, False), 1)
        self.assertEqual(monitor.game_poll_seconds({"active": False, "detected": True}, True), 1)
        self.assertEqual(monitor.game_poll_seconds({"active": True, "detected": True}, True), 1)
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.assertFalse(monitor.on_battery(root))
            (root / "ADP1").mkdir()
            (root / "ADP1/type").write_text("Mains\n")
            for online, expected in (("0\n", True), ("1\n", False)):
                (root / "ADP1/online").write_text(online)
                self.assertEqual(monitor.on_battery(root), expected)

    def test_macbook_air_2012_only_follows_manual_game_mode(self):
        with tempfile.TemporaryDirectory() as directory:
            product = Path(directory) / "product_name"
            self.assertTrue(monitor.game_detection(product))
            for name, expected in (("MacBookAir5,1", False), ("MacBookAir5,2", False), ("83F5", True)):
                product.write_text(name + "\n")
                self.assertEqual(monitor.game_detection(product), expected)
        idle, active = {"active": False}, {"active": True}
        self.assertFalse(monitor.game_update_needed(idle, False, False))
        for status, detection, manual in ((None, False, False), (idle, False, True), (active, False, False), (idle, True, False)):
            self.assertTrue(monitor.game_update_needed(status, detection, manual))

    def test_cpu_percent_uses_busy_delta(self):
        self.assertEqual(monitor.cpu_percent((1_000, 400), (1_200, 450)), 75)

    def test_disk_levels_use_percent_and_absolute_floor(self):
        self.assertEqual(monitor.disk_level(100 * monitor.GIB, 20 * monitor.GIB)[0], 0)
        self.assertEqual(monitor.disk_level(100 * monitor.GIB, 9 * monitor.GIB)[0], 1)
        self.assertEqual(monitor.disk_level(100 * monitor.GIB, monitor.GIB)[0], 2)

    def test_largest_processes_are_grouped_by_name(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for pid, name, rss in (("10", "browser", 200), ("11", "browser", 300), ("12", "game", 900)):
                process = root / pid
                process.mkdir()
                (process / "comm").write_text(name, encoding="utf-8")
                (process / "status").write_text(f"Name:\t{name}\nVmRSS:\t{rss} kB\n", encoding="utf-8")

            self.assertEqual(monitor.largest_memory_processes(root, 2), [("game", 900), ("browser", 500)])

    def test_service_is_session_scoped_and_restarts(self):
        content = (ROOT / "system/systemd/user/spectrum-resource-monitor.service").read_text(encoding="utf-8")

        self.assertIn("PartOf=graphical-session.target", content)
        self.assertIn("After=graphical-session.target", content)
        self.assertNotIn("dunst.service", content)
        self.assertIn("ExecStart=/usr/lib/spectrumos/resource-monitor", content)
        self.assertIn("Restart=on-failure", content)


if __name__ == "__main__":
    unittest.main()
