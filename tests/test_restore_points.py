import importlib.machinery
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]


def load(name):
    loader = importlib.machinery.SourceFileLoader(name.replace("-", "_") + "_test", str(ROOT / "scripts" / name))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    loader.exec_module(module)
    return module


CONFIG = """timeout: 5
default_entry: 2

/Igor Linux (linux-zen)
    protocol: efi
    path: boot():/EFI/Linux/arch-linux-zen.efi
    cmdline: root=PARTUUID=x rootflags=subvol=@ rw quiet

/Windows
    protocol: efi_chainload
    path: boot():/EFI/Microsoft/Boot/bootmgfw.efi

/Igor Linux (Restore Last Good Snapshot)
    protocol: efi
    path: boot():/EFI/Linux/spectrumos-rescue.efi
    cmdline: root=PARTUUID=x rootflags=subvol=@ rw quiet spectrumos.restore=latest
"""
POINTS = [
    {"id": "20261228T024744Z-pre-upgrade", "created_utc": "2026-12-28T02:47:45+00:00", "packages": ["a 1", "gone 1"]},
    {"id": "20261225T234709Z", "created_utc": "2026-12-25T23:47:09+00:00", "packages": ["a 1"]},
]


class RestorePointTests(unittest.TestCase):
    def setUp(self):
        self.module = load("restore-points")

    def test_menu_lists_every_point_and_leaves_other_entries_alone(self):
        updated = self.module.render_menu(CONFIG, POINTS)
        self.assertTrue(updated.startswith(CONFIG))
        self.assertEqual(updated.count("spectrumos.restore=20261228T024744Z-pre-upgrade"), 1)
        self.assertEqual(updated.count("spectrumos.restore=20261225T234709Z"), 1)
        self.assertEqual(updated.count("\n//"), 2)
        self.assertEqual(updated.count("spectrumos.restore=latest"), 1)

    def test_menu_is_idempotent_and_disappears_without_points(self):
        updated = self.module.render_menu(CONFIG, POINTS)
        self.assertEqual(self.module.render_menu(updated, POINTS), updated)
        self.assertEqual(self.module.render_menu(updated, []), CONFIG)

    def test_kernel_sync_keeps_the_submenu_together(self):
        updated = self.module.render_menu(CONFIG, POINTS)
        with tempfile.TemporaryDirectory() as temporary:
            boot = Path(temporary)
            (boot / "EFI/Linux").mkdir(parents=True)
            for name in ("arch-linux-zen", "arch-linux-lts", "spectrumos-rescue"):
                (boot / f"EFI/Linux/{name}.efi").touch()
            synced = load("limine-kernel-sync").synchronize(updated, boot)
        self.assertIn("/Igor Linux (linux-lts)", synced)
        self.assertTrue(synced.endswith(updated[updated.index(self.module.MENU_TITLE):]))

    def test_identifier_matches_what_limine_reports_for_nested_entries(self):
        # Valor real leído de LoaderEntries con Limine 12.12.
        self.assertEqual(self.module.entry_identifier("2026-12-27 07:00:00 before update"),
                         "Igor-Linux-restore-points.2026-12-27-07-00-00-before-update")

    def test_package_changes_describe_going_back(self):
        self.assertEqual(self.module.package_changes(["a 1", "gone 1", "same 1"], ["a 2", "extra 1", "same 1"]),
                         ["a 2 -> 1", "extra 1 (will be removed)", "gone 1 (will return)"])

    def test_one_shot_needs_a_limine_that_supports_it(self):
        def variables(info, features):
            values = {"LoaderInfo": info.encode("utf-16-le"), "LoaderFeatures": features.to_bytes(8, "little")}
            return mock.patch.object(self.module, "loader_variable", side_effect=lambda name: values[name])
        with variables("Limine 12.12.0\0", 0x200F):
            self.assertTrue(self.module.one_shot_supported())
        with variables("Limine 9.0.0\0", 0x7):
            self.assertFalse(self.module.one_shot_supported())
        with variables("systemd-boot 263\0", 0x200F):
            self.assertFalse(self.module.one_shot_supported())

    def go_back(self, answer, **patches):
        snapshot = load("snapshot")
        defaults = dict(sync=mock.Mock(return_value=POINTS), bootable=lambda: True, separate_home=lambda: True,
                        one_shot_supported=lambda: True, request_boot=mock.Mock())
        defaults.update(patches)
        with mock.patch.multiple(self.module, **defaults), \
             mock.patch.multiple(snapshot, with_top_level=mock.Mock(), validate_boot_ownership=mock.Mock(),
                                 root_mount=lambda: {"source": "x"}, device_for=lambda _p: "y", run=lambda _c: "a 2"), \
             mock.patch.object(self.module.Path, "exists", return_value=False), \
             mock.patch("builtins.input", return_value=answer), mock.patch("builtins.print"), \
             mock.patch.object(self.module.subprocess, "run") as run:
            self.module.go_back(snapshot, POINTS[0]["id"])
        return defaults["request_boot"], run

    def test_go_back_restarts_only_after_confirmation(self):
        request, run = self.go_back("y")
        self.assertTrue(request.call_args.args[0].startswith("Igor-Linux-restore-points."))
        run.assert_called_once_with(["systemctl", "reboot"], check=True)
        for answer in ("", "n", "maybe"):
            request, run = self.go_back(answer)
            request.assert_not_called()
            run.assert_not_called()

    def test_go_back_refuses_unsafe_situations(self):
        for patches in ({"separate_home": lambda: False}, {"bootable": lambda: False}, {"sync": mock.Mock(return_value=[])}):
            with self.subTest(patches=list(patches)), self.assertRaises(self.module.RestoreError):
                self.go_back("y", **patches)
        request, run = self.go_back("y", one_shot_supported=lambda: False)
        request.assert_not_called()
        run.assert_not_called()

    def test_failed_firmware_request_is_cleared_before_restarting(self):
        with mock.patch.object(self.module, "loader_variable", return_value=b""), \
             mock.patch.object(self.module.subprocess, "run") as run, self.assertRaises(self.module.RestoreError):
            self.module.request_boot("entry")
        self.assertEqual(run.call_args.args[0], ["bootctl", "set-oneshot", ""])

    def test_sync_publishes_the_list_for_the_desktop(self):
        with tempfile.TemporaryDirectory() as temporary:
            base = Path(temporary)
            (base / "boot/EFI/BOOT").mkdir(parents=True)
            config = base / "boot/EFI/BOOT/limine.conf"
            config.write_text(CONFIG)
            with mock.patch.multiple(self.module, INDEX=base / "run/points.json", BOOT=base / "boot",
                                     usable_points=lambda _m: POINTS, bootable=lambda: True):
                self.module.sync(load("snapshot"))
            index = json.loads((base / "run/points.json").read_text())
            self.assertTrue(index["bootable"])
            self.assertEqual([point["id"] for point in index["points"]], [point["id"] for point in POINTS])
            self.assertIn(self.module.MENU_TITLE, config.read_text())

    def test_service_and_packaging_ship_the_tool(self):
        # El archivo fuente no trae las recetas; en la compilación limpia están en /startdir.
        recipe = ROOT / "packages/spectrum-base/PKGBUILD"
        package = (recipe if recipe.is_file() else Path("/startdir/PKGBUILD")).read_text()
        installer = (ROOT / "install.sh").read_text()
        for name in ("restore-points", "igor-restore-points.service"):
            self.assertIn(name, package)
            self.assertIn(name, installer)
        self.assertIn("enable igor-restore-points.service", package)


if __name__ == "__main__":
    unittest.main()
