import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/macbook-wifi-band"
FAKE_NMCLI = r'''#!/usr/bin/env bash
case "$*" in
    *"-g connection.type "*) printf '%s\n' "$FAKE_TYPE" ;;
    *"-g 802-11-wireless.mode "*) printf '%s\n' "$FAKE_MODE" ;;
    *"-g 802-11-wireless.band "*) printf '%s\n' "$FAKE_BAND" ;;
    *"-g 802-11-wireless.bssid "*) printf '%s\n' "$FAKE_BSSID" ;;
    *"-g 802-11-wireless.ssid "*) printf '%s\n' "$FAKE_SSID" ;;
    *"device wifi list"*) printf '%s\n' "$FAKE_SCAN" ;;
    *) printf '%s\n' "$*" >> "$FAKE_LOG" ;;
esac
'''
MODIFY = "connection modify uuid test-uuid 802-11-wireless.band bg"
RECONNECT = "--wait 0 connection up uuid test-uuid ifname wlp2s0"


class MacBookWifiBandTests(unittest.TestCase):
    def run_hook(self, scan, *, model="MacBookAir5,1", action="up", **values):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for name, content in (("nmcli", FAKE_NMCLI), ("logger", "#!/bin/sh\n")):
                (root / name).write_text(content)
                (root / name).chmod(0o755)
            (root / "product_name").write_text(model + "\n")
            environment = {**os.environ, "PATH": f"{root}:{os.environ['PATH']}", "CONNECTION_UUID": "test-uuid",
                           "SPECTRUM_PRODUCT_NAME_FILE": str(root / "product_name"), "FAKE_LOG": str(root / "log"),
                           "FAKE_TYPE": "802-11-wireless", "FAKE_MODE": "infrastructure", "FAKE_BAND": "",
                           "FAKE_BSSID": "", "FAKE_SSID": "Cafe: Uno", "FAKE_SCAN": "\n".join(scan), **values}
            subprocess.run([str(SCRIPT), "wlp2s0", action], env=environment, check=True)
            log = root / "log"
            return log.read_text().splitlines() if log.exists() else []

    both = ["*:5805 MHz:80:Cafe: Uno", " :2437 MHz:70:Cafe: Uno", " :2412 MHz:99:Other"]

    def test_joined_on_5_ghz_saves_and_reconnects(self):
        self.assertEqual(self.run_hook(self.both), [MODIFY, RECONNECT])

    def test_joined_on_2_4_ghz_saves_without_dropping_the_connection(self):
        self.assertEqual(self.run_hook([" :5805 MHz:80:Cafe: Uno", "*:2437 MHz:70:Cafe: Uno"]), [MODIFY])

    def test_networks_without_a_good_2_4_ghz_signal_are_untouched(self):
        self.assertEqual(self.run_hook(["*:5805 MHz:80:Cafe: Uno", " :2412 MHz:99:Other"]), [])
        self.assertEqual(self.run_hook(["*:5805 MHz:80:Cafe: Uno", " :2437 MHz:20:Cafe: Uno"]), [])
        self.assertEqual(self.run_hook([]), [])

    def test_choices_other_models_and_other_connections_are_untouched(self):
        for values in ({"FAKE_BAND": "a"}, {"FAKE_BAND": "bg"}, {"FAKE_BSSID": "00:11:22:33:44:55"},
                       {"FAKE_MODE": "ap"}, {"FAKE_TYPE": "802-3-ethernet"},
                       {"model": "MacBookAir6,1"}, {"action": "down"}):
            with self.subTest(values=values):
                self.assertEqual(self.run_hook(self.both, **values), [])

    def test_base_package_ships_the_dispatcher(self):
        # El archivo fuente no trae las recetas; en la compilación limpia están en /startdir.
        path = ROOT / "packages/spectrum-base/PKGBUILD"
        recipe = (path if path.is_file() else Path("/startdir/PKGBUILD")).read_text()
        self.assertIn('"$pkgdir/usr/lib/NetworkManager/dispatcher.d/60-igor-macbook-wifi-band"', recipe)


if __name__ == "__main__":
    unittest.main()
