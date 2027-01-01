import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class RetireTransmissionTests(unittest.TestCase):
    def run_script(self, folder, installed=True, removal=0):
        tools = folder / "bin"
        tools.mkdir(exist_ok=True)
        (tools / "pacman").write_text(f'#!/bin/sh\necho "pacman $*" >> {folder}/calls\n'
                                      f'case $1 in -Qq) exit {0 if installed else 1};; -Rs) exit {removal};; esac\n')
        (tools / "systemctl").write_text(f'#!/bin/sh\necho "systemctl $*" >> {folder}/calls\n')
        for tool in tools.iterdir():
            tool.chmod(0o755)
        result = subprocess.run(["bash", str(ROOT / "scripts/retire-transmission")], capture_output=True, text=True,
                                env={**os.environ, "PATH": f"{tools}:{os.environ['PATH']}", "IGOR_ROOT": str(folder)})
        return result.returncode, (folder / "calls").read_text()

    def test_removes_the_package_and_only_our_overrides(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            drop_in = folder / "etc/systemd/system/transmission-daemon.service.d"
            drop_in.mkdir(parents=True)
            (drop_in / "10-spectrumos-download-dir.conf").touch()
            (drop_in / "mine.conf").touch()
            code, calls = self.run_script(folder)
            self.assertEqual(code, 0)
            self.assertIn("pacman -Rs --noconfirm transmission-cli", calls)
            self.assertEqual([path.name for path in drop_in.iterdir()], ["mine.conf"])
            self.assertTrue((folder / "var/lib/spectrumos/transmission-retired").exists())

    def test_failed_removal_is_tried_again_and_absence_is_fine(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            code, _ = self.run_script(folder, removal=1)
            self.assertNotEqual(code, 0)
            self.assertFalse((folder / "var/lib/spectrumos/transmission-retired").exists())
            code, calls = self.run_script(folder, installed=False)
            self.assertEqual((code, calls.count("-Rs")), (0, 1))
            self.assertTrue((folder / "var/lib/spectrumos/transmission-retired").exists())


if __name__ == "__main__":
    unittest.main()
