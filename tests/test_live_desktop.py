from importlib.machinery import SourceFileLoader
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


def module(name):
    spec = importlib.util.spec_from_loader(name.replace("-", "_"), SourceFileLoader(name.replace("-", "_"), str(ROOT / "scripts" / name)))
    result = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(result)
    return result


class LiveDesktopTests(unittest.TestCase):
    def test_stages_stock_theme_with_live_paths_and_writable_user_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            temporary = Path(directory)
            theme = temporary / "theme"
            current = theme / "generations/original"
            current.mkdir(parents=True)
            (theme / "current").symlink_to("generations/original")
            (current / "generation.json").write_text(json.dumps({"wallpaper": "/build/source/1.png"}))
            (current / "hyprland.lua").write_text('wallpaper = "/build/source/1.png"')
            destination = temporary / "live"
            module("stage-live-desktop").stage(ROOT, destination, theme)
            home = destination / "home/spectrum"
            active = home / ".cache/spectrumos/theme/current"
            self.assertTrue((active / "hyprland.lua").is_file())
            self.assertNotIn("/build/source", (active / "hyprland.lua").read_text())
            self.assertEqual(json.loads((active / "generation.json").read_text())["wallpaper"],
                             "/usr/share/spectrumos/installer/wallpaper.png")
            self.assertEqual((home / "Pictures/Wallpapers").readlink(), Path("/usr/share/backgrounds/spectrumos"))
            self.assertEqual((home / ".config/kitty/kitty.conf").read_bytes(),
                             (ROOT / "configs/terminal/kitty-user.conf").read_bytes())
            self.assertFalse((home / ".config/spectrumos/language.json").exists())

    def test_current_desktop_is_required_in_the_indexed_package(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            project = root / "project"
            entries = {
                "spectrum-desktop": {
                    "usr/lib/spectrumos/wallpaper-restore": "scripts/wallpaper-restore",
                    "usr/share/spectrumos/spectrum-shell/shell.qml": "configs/spectrum-shell/shell.qml",
                    "usr/share/spectrumos/branding/logo.svg": "assets/branding/logo.svg",
                },
                "spectrum-base": {
                    "usr/share/backgrounds/spectrumos/1.png": "IgorLinux/Wallpapers/1.png",
                    "usr/lib/spectrumos/appearance-stage": "scripts/appearance-stage",
                    "usr/share/spectrumos/branding/igor-linux.png": "assets/branding/igor-linux.png",
                    "usr/share/spectrumos/release.toml": "system/release/release.toml",
                },
                "spectrum-plymouth": {
                    f"usr/share/plymouth/themes/igorlinux/{name}": f"IgorLinux/plymouth/{name}"
                    for name in ("igorlinux.script", "igorlinux.plymouth",
                                 *(f"ilp{number:04}.png" for number in range(1, 150)))
                },
            }
            index = root / "index"
            for name, files in entries.items():
                for target, original in files.items():
                    for path in (project / original, root / name / target):
                        path.parent.mkdir(parents=True, exist_ok=True)
                        path.write_text("current")
                package = root / f"{name}-fixture.pkg.tar.zst"
                subprocess.run(["bsdtar", "-cf", str(package), "-C", str(root / name), "usr"], check=True)
                description = index / f"{name}-1" / "desc"
                description.parent.mkdir(parents=True)
                description.write_text(f"%NAME%\n{name}\n%FILENAME%\n{package.name}\n")
            subprocess.run(["bsdtar", "-cf", str(root / "spectrumos.db.tar.zst"), "-C",
                            str(index), *(path.name for path in sorted(index.iterdir()))], check=True)
            source = project / "configs/spectrum-shell/shell.qml"
            checker = module("check-live-desktop")
            checker.check(project, root)
            source.write_text("newer")
            with self.assertRaisesRegex(ValueError, "Rebuild and sign spectrum-desktop"):
                checker.check(project, root)
            source.write_text("current")
            (project / "IgorLinux/plymouth/ilp0149.png").write_text("newer")
            with self.assertRaisesRegex(ValueError, "spectrum-plymouth.*ilp0149"):
                checker.check(project, root)

    def test_only_live_sessions_expose_the_installer_and_share_language(self):
        session = (ROOT / "installer/spectrum-live-session").read_text()
        shell = (ROOT / "configs/spectrum-shell/shell.qml").read_text()
        controls = (ROOT / "configs/spectrum-shell/BarControls.qml").read_text()
        self.assertIn("export SPECTRUM_LIVE_SESSION=1", session)
        self.assertIn("export SPECTRUM_TRANSLATIONS_DIR=", session)
        self.assertIn('Quickshell.env("SPECTRUM_LIVE_SESSION") === "1"', shell)
        self.assertIn('action === "install" && shell.liveSession', shell)
        self.assertIn('theme.liveSession === true ? ["install"] : []', controls)
        builder = (ROOT / "scripts/build-iso").read_text()
        self.assertIn('GPGDir = ', builder)
        self.assertIn('Required DatabaseRequired TrustedOnly', builder)
        self.assertIn('file_permissions[', builder)
        self.assertIn("1000:1000:", builder)
        for locale in ("en_US", "es_MX", "pt_BR"):
            self.assertIn(locale + ".UTF-8 UTF-8", (ROOT / "iso/spectrumos/airootfs/etc/locale.gen").read_text())
