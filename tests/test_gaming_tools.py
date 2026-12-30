from importlib.machinery import SourceFileLoader
from pathlib import Path
import importlib.util
import json
import os
import subprocess
import tempfile
import unittest
from unittest import mock


ROOT = Path(__file__).resolve().parents[1]


def load(name):
    loader = SourceFileLoader(name.replace("-", "_"), str(ROOT / "scripts" / name))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class SystemTuneTests(unittest.TestCase):
    def setUp(self):
        self.module = load("gaming-system-tune")
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.module.STATE = root / "run/state.json"
        self.module.PROC_SYS = root / "sys"
        self.module.SWAPS = root / "swaps"
        (root / "sys/vm").mkdir(parents=True)
        self.values = {"swappiness": "10", "compaction_proactiveness": "20", "watermark_boost_factor": "15000"}
        for name, value in self.values.items():
            (root / "sys/vm" / name).write_text(value + "\n")
        self.vm = root / "sys/vm"
        self.swaps("/dev/zram0")
        self.weights = {"CPUWeight": "", "IOWeight": ""}
        self.module.slice_weights = lambda: dict(self.weights)
        self.module.set_weights = self.weights.update

    def swaps(self, *devices):
        self.module.SWAPS.write_text("Filename Type Size Used Priority\n" + "".join(f"{d} partition 1 0 1\n" for d in devices))

    def current(self):
        return {name: (self.vm / name).read_text().strip() for name in self.values}

    def test_applies_and_restores_everything(self):
        self.module.start()
        self.assertEqual(self.current(), {"swappiness": "180", "compaction_proactiveness": "0", "watermark_boost_factor": "0"})
        self.assertEqual(self.weights, {"CPUWeight": "20", "IOWeight": "20"})
        self.module.stop()
        self.assertEqual(self.current(), self.values)
        self.assertEqual(self.weights, {"CPUWeight": "", "IOWeight": ""})

    def test_disk_swap_keeps_its_swappiness(self):
        for devices in (("/dev/sda2",), ("/dev/zram0", "/dev/sda2"), ()):
            self.swaps(*devices)
            self.assertNotIn("vm/swappiness", self.module.wanted_sysctls())

    def test_a_value_changed_meanwhile_is_respected(self):
        self.module.start()
        (self.vm / "swappiness").write_text("60")
        self.module.stop()
        self.assertEqual(self.current()["swappiness"], "60")


class BenchmarkTests(unittest.TestCase):
    def setUp(self):
        self.module = load("gaming-benchmark")
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.module.STATE = Path(temporary.name)
        self.module.notify = mock.Mock()

    def test_lows_come_from_the_slowest_frames(self):
        result = self.module.summarize([10.0] * 990 + [50.0] * 10)
        self.assertEqual(result, {"average": 96.2, "low_1": 20.0, "low_01": 20.0, "frames": 1000})

    def test_reads_mangohud_logs(self):
        log = self.module.STATE / "game.csv"
        log.write_text("os,cpu,gpu\nIgor,Ryzen,Radeon\nfps,frametime,cpu_load\n100,10.0,5\n50,20.0,5\nbroken\n")
        self.assertEqual(self.module.frame_times(log), [10.0, 20.0])

    def test_finds_only_our_game_sockets(self):
        sockets = self.module.STATE / "unix"
        sockets.write_text("0: 2 0 0 1 1 9 @igor-bench-42\n0: 3 0 0 1 3 9 @igor-bench-42\n0: 2 0 0 1 1 8 @mangohud\n")
        self.module.UNIX_SOCKETS = sockets
        self.assertEqual(self.module.games(), [(42, "igor-bench-42")])

    def test_explains_how_to_prepare_a_game(self):
        with mock.patch.object(self.module.shutil, "which", return_value="/usr/bin/mangohud"), \
             mock.patch.object(self.module, "games", return_value=[]):
            self.assertEqual(self.module.measure(1, 0), 1)
        self.assertIn("igor-benchmark %command%", self.module.notify.call_args.args[1])

    def test_keeps_user_mangohud_settings_and_opens_one_socket(self):
        home = self.module.STATE / "config"
        (home / "MangoHud").mkdir(parents=True)
        (home / "MangoHud/MangoHud.conf").write_text("font_size=20\noutput_folder=/elsewhere\n")
        for inline, expected in (("", ["font_size=20"]), ("read_cfg,gpu_temp", ["font_size=20", "gpu_temp"]), ("fps_only", ["fps_only"])):
            environment = {"XDG_CONFIG_HOME": str(home), "MANGOHUD_CONFIG": inline}
            with mock.patch.dict(os.environ, environment), \
                 mock.patch.object(self.module.shutil, "which", return_value="/usr/bin/mangohud"), \
                 mock.patch.object(self.module.os, "execvp") as execute:
                self.module.launch(["game"])
                self.assertNotIn("MANGOHUD_CONFIG", os.environ)
                lines = Path(os.environ["MANGOHUD_CONFIGFILE"]).read_text().splitlines()
            execute.assert_called_once_with("mangohud", ["mangohud", "game"])
            self.assertEqual(lines, [*expected, "control=igor-bench-%p", f"output_folder={self.module.STATE}", "log_interval=0"])

    def test_game_still_opens_without_mangohud(self):
        with mock.patch.object(self.module.shutil, "which", return_value=None), \
             mock.patch.object(self.module.os, "execvp") as execute:
            self.module.launch(["game", "--flag"])
        execute.assert_called_once_with("game", ["game", "--flag"])

    def test_history_survives_and_compares(self):
        first = {"game": "a", "average": 60.0, "low_1": 40.0, "low_01": 30.0}
        self.module.save(first)
        self.assertEqual(self.module.history(), [first])
        text = self.module.describe({**first, "average": 66.0, "low_1": 39.0}, first)
        self.assertIn("average +6.0, 1% low -1.0", text)


class ToolsInstallTests(unittest.TestCase):
    def run_script(self, answer, installed=()):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "bin").mkdir()
            for name in ("sudo", "paru"):
                (root / "bin" / name).write_text(f'#!/bin/sh\necho "{name} $*" >> {root}/calls\n')
                (root / "bin" / name).chmod(0o755)
            (root / "bin/pacman").write_text(
                "#!/bin/sh\nshift\nfor name; do case \" $INSTALLED \" in *\" $name \"*) ;; *) echo $name ;; esac; done\nexit 127\n")
            (root / "bin/pacman").chmod(0o755)
            (root / "bin/pacman-conf").write_text("#!/bin/sh\necho core\n")
            (root / "bin/pacman-conf").chmod(0o755)
            subprocess.run([str(ROOT / "scripts/gaming-tools-install")], input=answer, text=True, check=True,
                           capture_output=True, env={**os.environ, "PATH": f"{root}/bin:/usr/bin", "INSTALLED": " ".join(installed),
                                                     "IGOR_GAMING_LISTS": str(ROOT / "bootstrap/packages")})
            calls = root / "calls"
            return calls.read_text() if calls.exists() else ""

    def test_nothing_happens_without_confirmation(self):
        self.assertEqual(self.run_script("n\n"), "")

    def test_enables_multilib_before_installing(self):
        calls = self.run_script("y\n")
        self.assertLess(calls.index("multilib"), calls.index("pacman -Syu --needed gamemode"))
        self.assertIn("paru -S --needed proton-ge-custom-bin", calls)


    def test_only_missing_tools_are_installed(self):
        adapter = load("gaming-adapter")
        adapter.LISTS = ROOT / "bootstrap/packages"
        everything = adapter.packages()
        self.assertEqual(self.run_script("", everything), "")
        calls = self.run_script("y\n", [name for name in everything if name != "vkbasalt"])
        self.assertEqual(calls, "paru -S --needed vkbasalt\n")
        calls = self.run_script("y\n", [name for name in everything if name != "lutris"])
        self.assertIn("pacman -Syu --needed lutris\n", calls)
        self.assertNotIn("paru", calls)


class AdapterTests(unittest.TestCase):
    def setUp(self):
        self.module = load("gaming-adapter")
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.module.LISTS = ROOT / "bootstrap/packages"
        self.module.RUNTIME = self.root
        self.benchmark = load("gaming-benchmark")
        self.benchmark.STATE = self.root / "state"
        self.benchmark.RUNTIME = self.root
        for name in ("LOCK", "PROGRESS", "GAMING_STATUS"):
            setattr(self.benchmark, name, self.root / name)
        self.benchmark.notify = mock.Mock()

    def test_a_tool_is_missing_when_any_of_its_packages_is(self):
        self.module.run = mock.Mock(return_value="lib32-mangohud\nvkbasalt\n")
        tools = {item["name"]: item["installed"] for item in self.module.tools()}
        self.assertEqual([name for name, installed in tools.items() if not installed], ["MangoHud", "vkBasalt"])
        self.assertEqual(set(tools), set(self.module.TOOLS))

    def test_the_fullscreen_game_is_preferred_over_its_launcher(self):
        (self.root / "gaming-status.json").write_text(json.dumps({"windowPids": [1, 2]}))
        self.module.run = mock.Mock(return_value=json.dumps([
            {"pid": 1, "title": "Launcher", "fullscreen": 0, "focusHistoryID": 0},
            {"pid": 2, "title": "Game", "fullscreen": 2, "focusHistoryID": 1},
            {"pid": 3, "title": "Browser", "fullscreen": 2, "focusHistoryID": 2}]))
        self.assertEqual(self.module.current_game(), {"game": "Game", "fullscreen": True})

    def test_results_are_recent_first_and_compare_the_same_game(self):
        for game, average in (("a", 60.0), ("b", 30.0), ("a", 66.5)):
            self.benchmark.save({"game": game, "average": average})
        self.assertEqual([(item["game"], item["change"]) for item in self.module.results(self.benchmark)],
                         [("a", 6.5), ("b", None), ("a", None)])

    def test_progress_is_visible_only_while_measuring_and_never_twice(self):
        seen = []

        def measure(seconds, delay):
            self.benchmark.set_progress("measuring", 60)
            seen.append(self.module.progress(self.benchmark))
            seen.append(self.benchmark.start(1, 0))
            return 0

        with mock.patch.object(self.benchmark, "measure", side_effect=measure) as call:
            self.assertEqual(self.benchmark.start(60, 5), 0)
        call.assert_called_once()
        self.assertEqual(seen, [{"phase": "measuring", "remaining": 60}, 1])
        self.assertIsNone(self.module.progress(self.benchmark))


class PolicyTests(unittest.TestCase):
    def test_only_the_gaming_unit_can_be_started_without_a_password(self):
        rules = (ROOT / "system/polkit/50-spectrumos-gamemode.rules").read_text()
        self.assertIn('action.lookup("unit") === "igor-gaming.service"', rules)
        self.assertIn('["start", "stop"].indexOf(action.lookup("verb"))', rules)

    def test_tearing_is_opt_in(self):
        with tempfile.TemporaryDirectory() as directory:
            environment = {**os.environ, "XDG_CONFIG_HOME": directory}
            layout = str(ROOT / "scripts/spectrum-shell-layout")
            read = lambda: json.loads(subprocess.run([layout, "--json"], env=environment, text=True, check=True,
                                                     capture_output=True).stdout)["gaming_options"]
            self.assertFalse(read()["tearing"])
            self.assertTrue(read()["display"])
            subprocess.run([layout, "set-gaming-option", "tearing", "on"], env=environment, check=True)
            self.assertTrue(read()["tearing"])


if __name__ == "__main__":
    unittest.main()
