from importlib.machinery import SourceFileLoader
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]


def load():
    loader = SourceFileLoader("macbook_power", str(ROOT / "scripts/macbook-power"))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    loader.exec_module(module)
    return module


class MacBookPowerTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.module = load()
        self.module.SYS, self.module.PROC_SYS = root / "sys", root / "proc"
        self.module.STATE, self.module.PROFILE = root / "run/state.json", root / "state.ini"
        self.turbo = self.put("sys/devices/system/cpu/intel_pstate/no_turbo", "0", root)
        self.writeback = self.put("proc/vm/dirty_writeback_centisecs", "500", root)
        self.watchdog = self.put("proc/kernel/nmi_watchdog", "1", root)
        self.online = self.put("sys/class/power_supply/ADP1/online", "0", root)
        self.put("sys/class/power_supply/ADP1/type", "Mains", root)
        self.put("sys/class/dmi/id/sys_vendor", "Apple Inc.", root)
        self.model = self.put("sys/class/dmi/id/product_name", "MacBookAir5,1", root)
        self.pci = {}
        for name, driver in (("audio", "snd_hda_intel"), ("usb", "ehci-pci")):
            self.pci[name] = self.put(f"sys/bus/pci/devices/{name}/power/control", "on", root)
            (root / "drivers" / driver).mkdir(parents=True)
            (root / "sys/bus/pci/devices" / name / "driver").symlink_to(root / "drivers" / driver)
        self.profile("power-saver")

    def put(self, name, value, root):
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(value + "\n")
        return path

    def profile(self, name):
        self.module.PROFILE.write_text(f"[State]\nProfile={name}\n")

    def run_command(self, command="apply"):
        with mock.patch("sys.argv", ["macbook-power", command]):
            self.assertEqual(self.module.main(), 0)

    def values(self):
        return [path.read_text().strip() for path in (self.turbo, self.writeback, self.watchdog, *self.pci.values())]

    def test_battery_then_charger_restores_everything(self):
        before = self.values()
        self.run_command()
        self.assertEqual(self.values(), ["1", "1500", "0", "auto", "on"])
        self.run_command()
        self.online.write_text("1\n")
        self.run_command()
        self.assertEqual(self.values(), before)

    def test_turbo_follows_the_power_mode(self):
        self.run_command()
        self.profile("balanced")
        self.run_command()
        self.assertEqual(self.values()[:2], ["0", "1500"])

    def test_later_changes_by_others_are_respected(self):
        self.run_command()
        self.writeback.write_text("3000\n")
        self.run_command("restore")
        self.assertEqual(self.values(), ["0", "3000", "1", "on", "on"])

    def test_other_models_are_untouched(self):
        before = self.values()
        self.model.write_text("MacBookPro9,2\n")
        self.run_command()
        self.assertEqual(self.values(), before)
        self.assertFalse(self.module.STATE.exists())


    def test_boot_order_has_no_cycle(self):
        unit = (ROOT / "system/systemd/system/igor-macbook-power.service").read_text()
        self.assertIn("After=power-profiles-daemon.service", unit)
        self.assertIn("WantedBy=graphical.target", unit)
        self.assertNotIn("WantedBy=multi-user.target", unit)


if __name__ == "__main__":
    unittest.main()
