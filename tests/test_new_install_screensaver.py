from pathlib import Path
import json
import subprocess
import tempfile
import unittest

BACKEND = (Path(__file__).resolve().parents[1] / "installer/spectrum-installer-backend").read_text()


class NewInstallScreensaverTests(unittest.TestCase):
    def seed(self, target):
        start = BACKEND.index("if [[ ! -e $target/home/$username/.config/spectrumos/screensaver.json ]]")
        block = BACKEND[start:BACKEND.index("fi\n", start) + 3]
        subprocess.run(["bash", "-euc", "run() { :; }\ntarget=$1 username=igor\n" + block, "seed", target], check=True)

    def test_new_installations_start_with_questline(self):
        with tempfile.TemporaryDirectory() as target:
            path = Path(target) / "home/igor/.config/spectrumos/screensaver.json"
            path.parent.mkdir(parents=True)
            self.seed(target)
            self.assertEqual(json.loads(path.read_text()), {"effect": "questline"})

    def test_a_kept_home_folder_keeps_its_choice(self):
        with tempfile.TemporaryDirectory() as target:
            path = Path(target) / "home/igor/.config/spectrumos/screensaver.json"
            path.parent.mkdir(parents=True)
            path.write_text('{"effect":"igor"}')
            self.seed(target)
            self.assertEqual(path.read_text(), '{"effect":"igor"}')


if __name__ == "__main__":
    unittest.main()
