from importlib.machinery import SourceFileLoader
from pathlib import Path
import importlib.util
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


INSTALLED = """timeout: 5
interface_branding: Igor Linux

/Igor Linux
    protocol: linux
    path: boot():/vmlinuz-linux-zen
    module_path: boot():/initramfs-linux-zen.img
    cmdline: root=UUID=abc rw quiet splash

/Igor Linux fallback
    protocol: linux
    path: boot():/vmlinuz-linux-zen
    module_path: boot():/initramfs-linux-zen-fallback.img
    cmdline: root=UUID=abc rw

/Windows
    protocol: efi
    path: guid(1234):/EFI/Microsoft/Boot/bootmgfw.efi
"""


class KernelSyncTests(unittest.TestCase):
    def setUp(self):
        self.module = load("limine-kernel-sync")
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.boot = Path(temporary.name)
        for name in ("vmlinuz-linux-zen", "initramfs-linux-zen.img"):
            (self.boot / name).touch()

    def lts(self):
        for name in ("vmlinuz-linux-lts", "initramfs-linux-lts.img"):
            (self.boot / name).touch()

    def test_lts_is_added_after_the_main_entry_and_dead_fallback_removed(self):
        self.lts()
        updated = self.module.synchronize(INSTALLED, self.boot)
        titles = [line for line in updated.splitlines() if line.startswith("/")]
        self.assertEqual(titles, ["/Igor Linux", "/Igor Linux (linux-lts)", "/Windows"])
        self.assertIn("    path: boot():/vmlinuz-linux-lts\n    module_path: boot():/initramfs-linux-lts.img\n"
                      "    cmdline: root=UUID=abc rw quiet splash\n", updated)
        self.assertIn("bootmgfw.efi", updated)
        self.assertEqual(self.module.synchronize(updated, self.boot), updated)

    def test_removing_lts_removes_its_entry_only(self):
        self.lts()
        updated = self.module.synchronize(INSTALLED, self.boot)
        for name in ("vmlinuz-linux-lts", "initramfs-linux-lts.img"):
            (self.boot / name).unlink()
        titles = [line for line in self.module.synchronize(updated, self.boot).splitlines() if line.startswith("/")]
        self.assertEqual(titles, ["/Igor Linux", "/Windows"])

    def test_without_lts_a_dead_fallback_uses_the_working_image(self):
        updated = self.module.synchronize(INSTALLED, self.boot)
        self.assertIn("/Igor Linux fallback", updated)
        self.assertNotIn("zen-fallback.img", updated)
        self.assertEqual(updated.count("module_path: boot():/initramfs-linux-zen.img"), 2)

    def test_real_fallback_image_is_kept(self):
        (self.boot / "initramfs-linux-zen-fallback.img").touch()
        self.assertEqual(self.module.synchronize(INSTALLED, self.boot), INSTALLED)

    def test_uki_systems_get_a_uki_entry_and_existing_ones_do_not_change(self):
        folder = self.boot / "EFI/Linux"
        folder.mkdir(parents=True)
        for name in ("arch-linux-zen.efi", "arch-linux-lts.efi"):
            (folder / name).touch()
        config = ("/Igor Linux (linux-zen)\n    protocol: efi\n    path: boot():/EFI/Linux/arch-linux-zen.efi\n"
                  "    cmdline: root=PARTUUID=abc rw\n")
        updated = self.module.synchronize(config, self.boot)
        self.assertIn("    path: boot():/EFI/Linux/arch-linux-lts.efi\n    cmdline: root=PARTUUID=abc rw", updated)
        self.assertEqual(self.module.synchronize(updated, self.boot), updated)

    def test_unknown_configuration_is_untouched(self):
        self.lts()
        config = "/Something else\n    protocol: efi\n    path: boot():/other.efi\n"
        self.assertEqual(self.module.synchronize(config, self.boot), config)


class DeployTests(unittest.TestCase):
    def setUp(self):
        self.module = load("limine-deploy")
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.boot, self.limine = Path(temporary.name) / "boot", Path(temporary.name) / "limine"
        (self.boot / "EFI/BOOT").mkdir(parents=True)
        self.limine.mkdir()
        for name in ("BOOTX64.EFI", "BOOTIA32.EFI", "limine-bios.sys"):
            (self.limine / name).write_bytes(b"limine: new " + name.encode())

    def deploy(self):
        with mock.patch("sys.argv", ["limine-deploy", "--boot-root", str(self.boot), "--limine", str(self.limine)]):
            return self.module.main()

    def test_updates_limine_but_never_another_boot_manager(self):
        ours, other = self.boot / "EFI/BOOT/BOOTX64.EFI", self.boot / "EFI/BOOT/BOOTIA32.EFI"
        ours.write_bytes(b"limine: old")
        other.write_bytes(b"systemd-boot")
        self.assertEqual(self.deploy(), 0)
        self.assertEqual(ours.read_bytes(), b"limine: new BOOTX64.EFI")
        self.assertEqual(other.read_bytes(), b"systemd-boot")
        self.assertFalse((self.boot / "EFI/SpectrumOS").exists())

    def test_bios_stages_move_together(self):
        stage = self.boot / "limine-bios.sys"
        stage.write_bytes(b"limine: old")
        with mock.patch.object(self.module, "bios_target", return_value=("/dev/vda", "1")), \
             mock.patch.object(self.module.subprocess, "run", side_effect=OSError("no")):
            self.assertEqual(self.deploy(), 1)
        self.assertEqual(stage.read_bytes(), b"limine: old")
        with mock.patch.object(self.module, "bios_target", return_value=("/dev/vda", "1")), \
             mock.patch.object(self.module.subprocess, "run") as run:
            self.assertEqual(self.deploy(), 0)
        run.assert_called_once_with(["limine", "bios-install", "/dev/vda", "1"], check=True)
        self.assertEqual(stage.read_bytes(), b"limine: new limine-bios.sys")


if __name__ == "__main__":
    unittest.main()
