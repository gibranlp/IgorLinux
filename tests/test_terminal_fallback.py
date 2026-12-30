import importlib.machinery
import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
loader = importlib.machinery.SourceFileLoader("spectrum_terminal", str(ROOT / "scripts/spectrum-terminal"))
spec = importlib.util.spec_from_loader(loader.name, loader)
TERMINAL = importlib.util.module_from_spec(spec)
loader.exec_module(TERMINAL)


class TerminalFallbackTests(unittest.TestCase):
    def launched(self, works, arguments):
        with patch.object(TERMINAL, "ghostty_works", return_value=works), patch.object(TERMINAL.os, "execvp") as run, \
                patch.object(TERMINAL.shutil, "which", return_value="/usr/bin/alacritty"):
            TERMINAL.main(arguments)
        return run.call_args.args[1]

    def test_ghostty_arguments_are_kept_or_translated(self):
        arguments = ["--gtk-single-instance=false", "--class=com.spectrumos.stash", "--title=App Store · X", "--wait-after-command=true",
                     "-e", "stash", "--class=other"]
        self.assertEqual(self.launched(True, arguments), ["ghostty"] + arguments)
        self.assertEqual(self.launched(False, arguments),
                         ["alacritty", "--class", "com.spectrumos.stash", "--title", "App Store · X", "--hold", "-e", "stash", "--class=other"])

    def test_default_terminal_changes_only_when_needed_and_comes_back(self):
        with tempfile.TemporaryDirectory() as temporary:
            home = Path(temporary)
            environment = {"XDG_CONFIG_HOME": str(home / "config"), "XDG_STATE_HOME": str(home / "state"),
                           "XDG_CACHE_HOME": str(home / "cache"), "XDG_CURRENT_DESKTOP": "Hyprland"}
            chosen = home / "config/hyprland-xdg-terminals.list"

            def choose(works, current=TERMINAL.GHOSTTY):
                answer = subprocess.CompletedProcess([], 0, current + "\n", "")
                with patch.dict(os.environ, environment), patch.object(TERMINAL, "ghostty_works", return_value=works), \
                        patch.object(TERMINAL.subprocess, "run", return_value=answer), \
                        patch.object(TERMINAL.shutil, "which", return_value="/usr/bin/alacritty"):
                    TERMINAL.choose_default()

            choose(True)
            self.assertFalse(chosen.exists())
            choose(False, "foot.desktop")
            self.assertFalse(chosen.exists())
            choose(False)
            self.assertEqual(chosen.read_text(), "Alacritty.desktop\n")
            choose(False, "Alacritty.desktop")
            self.assertEqual(chosen.read_text(), "Alacritty.desktop\n")
            choose(True)
            self.assertFalse(chosen.exists())
            chosen.write_text("Alacritty.desktop\n")
            choose(True)
            self.assertEqual(chosen.read_text(), "Alacritty.desktop\n", "a personal choice must stay")

    def test_every_launcher_uses_the_shared_terminal(self):
        for folder in ("scripts", "configs/spectrum-shell"):
            for path in (ROOT / folder).iterdir():
                if path.is_file() and path.name != "spectrum-terminal" and path.suffix in ("", ".qml"):
                    source = path.read_text(errors="ignore")
                    self.assertNotRegex(source, r"exec ghostty|-- ghostty|\[?[\"']ghostty[\"'], ?[\"']--|\"--\", \"ghostty\"", path.name)
        for path in ("configs/hyprland/autostart.lua", "installer/live-hyprland.lua"):
            self.assertIn("spectrum-terminal --choose-default", (ROOT / path).read_text())
        self.assertRegex((ROOT / "packages/spectrum-desktop/PKGBUILD").read_text(), r"\bspectrum-terminal spectrum-terminal-config\b")


if __name__ == "__main__":
    unittest.main()
