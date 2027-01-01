import unittest
from pathlib import Path

SHELL = Path(__file__).resolve().parents[1] / "configs/spectrum-shell"


class FullscreenShellTests(unittest.TestCase):
    def test_only_real_fullscreen_on_the_same_monitor_hides_the_shell(self):
        shell = (SHELL / "shell.qml").read_text()
        self.assertIn("fullscreenShown: !!shell.windowForMonitor(monitor, true)", shell)
        self.assertIn("(window.fullscreen & 2) !== 0", shell)
        self.assertIn("covered: fullscreenShown && !keyboardActive", shell)

    def test_frame_keeps_its_window_so_video_still_prevents_sleep(self):
        frame = (SHELL / "ShellFrame.qml").read_text()
        self.assertIn('visible: barProfile !== "gaming"\n', frame)
        self.assertIn("visible: !frame.covered", frame)

    def test_igor_hides_over_videos_but_still_visits_games(self):
        shell = (SHELL / "shell.qml").read_text()
        self.assertIn("covered: bar.fullscreenShown && !shell.gamingActive", shell)
        self.assertIn("!!targetScreen && !covered &&", (SHELL / "IgorVisitorModule.qml").read_text())

    def test_hidden_bars_ignore_clicks(self):
        self.assertIn("active: !bar.covered", (SHELL / "VerticalBar.qml").read_text())
        self.assertIn("active: !bar.covered", (SHELL / "shell.qml").read_text())


if __name__ == "__main__":
    unittest.main()
