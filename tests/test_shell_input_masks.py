from pathlib import Path
import re
import unittest

SHELL = Path(__file__).resolve().parents[1] / "configs/spectrum-shell"


def animated_surfaces(source):
    return set(re.findall(r"ShellMotion \{[^}]*?\bsurface: (\w+)", source))


class InputMaskTests(unittest.TestCase):
    def test_masks_never_follow_an_animated_surface(self):
        # Quickshell no recalcula la máscara cuando cambia una transformación: los clics se perderían.
        checked = 0
        for path in SHELL.glob("*.qml"):
            source = path.read_text()
            surfaces = animated_surfaces(source)
            for mask in re.findall(r"(?ms)^\s*mask: Region \{(.*?)^\s*(?:\}|\w+ \{|property |MouseArea)", source):
                items = re.findall(r"item: ([^\n}]*)", mask)
                checked += bool(surfaces and items)
                for item in items:
                    self.assertFalse(surfaces & set(re.findall(r"\w+", item)), f"{path.name}: {item.strip()}")
        self.assertGreaterEqual(checked, 3)


if __name__ == "__main__":
    unittest.main()
