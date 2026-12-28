import importlib.machinery
import importlib.util
from pathlib import Path
import re
import sys
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("lock_ascii", str(ROOT / "scripts/lock-ascii"))
lock = importlib.util.module_from_spec(importlib.util.spec_from_loader("lock_ascii", loader))
loader.exec_module(lock)
COLORS = ("101218", "e9edf5", "76b7ff", "c49aff")


def plain(markup):
    return "".join(ET.fromstring(f"<markup>{markup}</markup>").itertext())


class LockAsciiTests(unittest.TestCase):
    def test_rain_is_valid_markup_that_fills_the_grid_and_moves(self):
        frames = [plain(lock.rain(120, 40, 1000 + second, *COLORS)) for second in range(3)]
        for frame in frames:
            rows = frame.split("\n")
            self.assertEqual((len(rows), {len(row) for row in rows}), (40, {120}))
            used = sum(char != " " for char in frame.replace("\n", "")) / 4800
            self.assertTrue(0.03 < used < 0.4, used)
        self.assertEqual(len(set(frames)), 3)

    def test_no_cell_stays_lit(self):
        lit = [[0] * 60 for _ in range(30)]
        for second in range(0, 1200, 4):
            for y, row in enumerate(plain(lock.rain(60, 30, second, *COLORS)).split("\n")):
                for x, char in enumerate(row):
                    lit[y][x] += char != " "
        self.assertLess(max(map(max, lit)) / 300, 0.7)

    def test_rain_begins_empty_and_enters_from_the_top(self):
        def lowest(second):
            rows = plain(lock.rain(120, 60, 1000 + second, *COLORS, begin=1000)).split("\n")
            return max((y for y, row in enumerate(rows) if row.strip()), default=-1)
        self.assertLessEqual(lowest(0), 0)
        self.assertLess(lowest(2), 20)
        self.assertGreater(lowest(40), 50)

    def test_every_stream_leaves_the_screen_before_its_turn_ends(self):
        for rows in (34, 69, 120):
            for column in range(60):
                previous = lock.stream(column, 0, rows)
                for step in range(1, 400):
                    current = lock.stream(column, step / 4, rows)
                    if current[0] < previous[0]:
                        self.assertGreaterEqual(previous[0] - previous[1], rows - 4)
                    previous = current

    def test_loop_waits_then_stops_with_the_lock(self):
        clock = [1000.0]
        frames = []
        with patch.object(lock.time, "time", lambda: clock[0]), \
                patch.object(lock.time, "sleep", lambda s: clock.__setitem__(0, clock[0] + s)), \
                patch.object(lock.os, "nice"), patch.object(lock, "canvas", return_value=(600, 600, True)), \
                patch.object(lock, "locked", lambda: clock[0] < 1010 + lock.RAIN_DELAY), \
                patch.object(lock, "write_frame", lambda text: frames.append(clock[0])), \
                patch.object(lock, "runtime") as folder:
            folder.return_value.__truediv__.return_value.read_text.return_value = "1000.0"
            lock.rain_loop("1000.0")
        self.assertGreaterEqual(frames[0], 1000 + lock.RAIN_DELAY)
        self.assertGreater(len(frames), 30)
        self.assertLess(clock[0], 1020 + lock.RAIN_DELAY)

    def test_phrase_falls_down_a_column(self):
        with patch.object(lock, "stream", side_effect=lambda column, now, rows, begin: (12, 10, column == 3)):
            rows = plain(lock.rain(6, 20, 0, *COLORS)).split("\n")
        self.assertEqual("".join(row[3] for row in rows[3:13]), lock.PHRASE)

    def test_drift_is_shared_slow_and_covers_the_range(self):
        points = [lock.drift(second) for second in range(0, 3600, 10)]
        self.assertEqual(lock.drift(101), lock.drift(109))
        for axis in range(2):
            values = [point[axis] for point in points]
            self.assertLess(min(values), -0.9)
            self.assertGreater(max(values), 0.9)
            self.assertLess(max(abs(a - b) for a, b in zip(values, values[1:])), 0.2)

    def test_text_moves_and_escapes_the_account_name(self):
        with patch.object(lock.pwd, "getpwuid") as account:
            account.return_value.pw_name = "a<b"
            texts = {lock.person(second, 13, *COLORS[1:3]) for second in range(0, 200, 10)}
        self.assertGreater(len(texts), 10)
        self.assertTrue(all("a<b" in plain(text) for text in texts))

    def test_info_survives_missing_helpers(self):
        with patch.object(lock.subprocess, "run", side_effect=FileNotFoundError):
            text = plain(lock.info(0, 13, *COLORS[1:4]))
            self.assertEqual(lock.canvas(), (1920, 1080, True))
        self.assertRegex(text, r"\d\d:\d\d")
        self.assertIn("Session locked", text)

    def test_picture_moves_inside_a_fixed_canvas(self):
        from PIL import Image
        art = Image.new("RGBA", (64, 64), "white")
        with patch("PIL.Image.open", return_value=art):
            boxes = set()
            for second in range(0, 600, 30):
                sheet = lock.picture("logo", second)
                self.assertEqual(sheet.size, (498, 498))
                box = sheet.getbbox()
                self.assertEqual((box[2] - box[0], box[3] - box[1]), (378, 378))
                boxes.add(box)
        self.assertGreater(len(boxes), 10)

    def test_every_way_to_lock_prepares_the_pictures_without_blocking(self):
        for path in ("scripts/session-menu", "scripts/panel", "configs/hyprland/keybindings.lua"):
            text = (ROOT / path).read_text()
            self.assertRegex(text, r"timeout 2 /usr/lib/spectrumos/lock-ascii prepare(?: \|\| true)?; (?:exec )?hyprlock -c")


if __name__ == "__main__":
    unittest.main()
