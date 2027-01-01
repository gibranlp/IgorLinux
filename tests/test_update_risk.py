import importlib.machinery
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
LOADER = importlib.machinery.SourceFileLoader("update_risk", str(ROOT / "scripts/update-risk"))
RISK = importlib.util.module_from_spec(importlib.util.spec_from_loader(LOADER.name, LOADER))
LOADER.exec_module(RISK)
SAFE = {"installed": set(), "boot_free": 700 * 1024 ** 2, "quickshell_qt": "6.12.0", "restore_points": True, "news": []}


def identifiers(updates, **facts):
    return [risk["id"] for risk in RISK.assess(updates, {**SAFE, **facts})]


class UpdateRiskTests(unittest.TestCase):
    def test_ordinary_updates_are_quiet(self):
        self.assertEqual(identifiers({"firefox": ("1-1", "2-1")}), [])
        self.assertEqual(identifiers({}, restore_points=False, news=[{"title": "x", "link": ""}]), [])

    def test_qt_mismatch_is_reported_unless_quickshell_updates_too(self):
        updates = {"qt6-base": ("6.12.0-1", "6.13.0-1")}
        self.assertEqual(identifiers(updates), ["quickshell-qt"])
        self.assertEqual(identifiers({"qt6-base": ("6.12.0-1", "6.12.1-2")}), [])
        self.assertEqual(identifiers({**updates, "quickshell": ("0.3.2-1", "0.3.2-2")}), [])
        self.assertEqual(identifiers({"qt6-base": ("6.12.0-1", "6.12.0-2")}), [])
        self.assertEqual(identifiers(updates, quickshell_qt=""), [])

    def test_kernel_updates_check_space_and_nvidia(self):
        updates = {"linux": ("7.3.1-1", "7.3.2-1")}
        self.assertEqual(identifiers(updates), ["kernel"])
        self.assertEqual(identifiers(updates, boot_free=50 * 1024 ** 2), ["boot-space", "kernel"])
        self.assertEqual(identifiers(updates, installed={"nvidia-open"}), ["nvidia-kernel", "kernel"])
        self.assertEqual(identifiers({**updates, "nvidia-open": ("1-1", "1-2")}, installed={"nvidia-open"}), ["kernel"])
        self.assertEqual(identifiers({"linux-firmware": ("1-1", "2-1")}), [])

    def test_hyprland_only_warns_on_a_new_major_version(self):
        self.assertEqual(identifiers({"hyprland": ("0.57.1-1", "0.57.2-1")}), [])
        self.assertEqual(identifiers({"hyprland": ("0.57.2-1", "0.58.0-1")}), ["hyprland"])
        self.assertEqual(identifiers({"hyprland": ("0.57.2-1", "0.58.0-1"), "igor-hyprland": ("1-1", "2-1")}), [])

    def test_news_and_missing_restore_points(self):
        news = [{"title": "Manual step", "link": "https://archlinux.org/news/x/"}]
        risks = RISK.assess({"a": ("1-1", "2-1")}, {**SAFE, "news": news, "restore_points": False})
        self.assertEqual([risk["id"] for risk in risks], ["no-restore-point", "news"])
        self.assertEqual(risks[1]["link"], news[0]["link"])

    def test_news_keeps_only_items_after_the_last_upgrade(self):
        feed = b"""<rss><channel>
        <item><title>new</title><link>l</link><pubDate>Mon, 28 Dec 2026 10:00:00 +0000</pubDate></item>
        <item><title>old</title><link>l</link><pubDate>Thu, 24 Dec 2026 19:10:55 +0000</pubDate></item></channel></rss>"""
        with tempfile.TemporaryDirectory() as temporary:
            log = Path(temporary) / "pacman.log"
            log.write_text("[2026-12-27T21:47:43-0500] [PACMAN] starting full system upgrade\n[2026-12-27T21:48:00-0500] [ALPM] x\n")
            with mock.patch.object(RISK, "PACMAN_LOG", log), mock.patch.object(RISK.urllib.request, "urlopen") as opened:
                opened.return_value.__enter__.return_value.read.return_value = feed
                self.assertEqual([item["title"] for item in RISK.news_since(RISK.last_upgrade())], ["new"])
        with mock.patch.object(RISK.urllib.request, "urlopen", side_effect=OSError):
            self.assertIsNone(RISK.news_since(RISK.dt.datetime.now(RISK.dt.timezone.utc)))

    def test_versions_drop_epoch_and_release(self):
        self.assertEqual(RISK.upstream("1:6.12.1-3"), "6.12.1")

    def test_uncertain_quickshell_version_is_ignored(self):
        with tempfile.TemporaryDirectory() as temporary:
            binary = Path(temporary) / "quickshell"
            for data, expected in ((b"\0006.12.0\0", "6.12.0"), (b"\0006.12.0\0\0006.11.1\0", ""), (b"none", "")):
                binary.write_bytes(data)
                with mock.patch.object(RISK.shutil, "which", return_value=str(binary)):
                    self.assertEqual(RISK.quickshell_qt(), expected)


if __name__ == "__main__":
    unittest.main()
