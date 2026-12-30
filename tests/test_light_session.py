import importlib.machinery
import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import unittest.mock

ROOT = Path(__file__).resolve().parents[1]
loader = importlib.machinery.SourceFileLoader('session_profile', str(ROOT / 'scripts/spectrum-session-profile'))
spec = importlib.util.spec_from_loader(loader.name, loader)
PROFILE = importlib.util.module_from_spec(spec)
loader.exec_module(PROFILE)


class LightSessionTests(unittest.TestCase):
    def test_light_only_turns_off_effects_and_file_indexing(self):
        with tempfile.TemporaryDirectory() as temporary:
            home = Path(temporary)
            PROFILE.seed(home, 'light')
            config = home / '.config'
            files = {str(path.relative_to(config)) for path in config.rglob('*') if path.is_file()}
            self.assertEqual(files, {'spectrumos/session-profile', 'spectrumos/hyprland-controls.state', 'spectrumos/hyprland-lean.lua',
                                     'autostart/baloo_file.desktop', 'autostart/localsearch-3.desktop'})
            self.assertEqual((config / 'spectrumos/session-profile').read_text(), 'light\n')
            self.assertNotIn('animations', (config / 'spectrumos/hyprland-lean.lua').read_text())
            self.assertIn('Hidden=true', (config / 'autostart/baloo_file.desktop').read_text())

    def test_old_lean_files_are_removed_but_personal_changes_stay(self):
        for selected in ('light', 'full'):
            with self.subTest(selected=selected), tempfile.TemporaryDirectory() as temporary:
                config = Path(temporary) / '.config'
                for name, text in PROFILE.OLD_FILES.items():
                    (config / name).parent.mkdir(parents=True, exist_ok=True)
                    (config / name).write_text(text)
                custom = config / 'autostart/blueman.desktop'
                custom.write_text('[Desktop Entry]\nHidden=true\nName=Personal\n')
                PROFILE.seed(Path(temporary), selected)
                self.assertTrue(custom.exists())
                self.assertFalse((config / 'autostart/spectrum-kdeconnect-indicator.desktop').exists())
                self.assertFalse((config / 'systemd/user/spectrum-shell.service.d/50-spectrum-lean.conf').exists())
                self.assertEqual((config / 'spectrumos/hyprland-lean.lua').exists(), selected == 'light')
                PROFILE.seed(Path(temporary), 'full')
                self.assertFalse((config / 'autostart/baloo_file.desktop').exists())

    def test_previous_lean_installations_read_as_light(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / 'spectrumos/session-profile'
            path.parent.mkdir()
            path.write_text('lean\n')
            with unittest.mock.patch.dict(os.environ, {'XDG_CONFIG_HOME': temporary}):
                self.assertEqual(PROFILE.profile(), 'light')

    def test_bootstrap_and_live_installer_keep_core_apps_across_hardware_profiles(self):
        source = (ROOT / 'installer/spectrum-installer-backend').read_text()
        function = source.split('collect_packages() {', 1)[1].split('\ninstall_spectrum_repository()', 1)[0]
        for cpu in ('amd', 'intel'):
            for gpu in ('amd', 'intel', 'nvidia', 'nvidia-intel', 'nvidia-amd', 'vm'):
                for form in ('laptop', 'desktop'):
                    with self.subTest(cpu=cpu, gpu=gpu, form=form):
                        result = subprocess.run(['bash', '-c', 'set -euo pipefail\ncollect_packages() {' + function + '\ncollect_packages'],
                            env={**os.environ, 'project_root': str(ROOT), 'cpu_profile': cpu, 'gpu_profile': gpu, 'form_factor': form},
                            capture_output=True, text=True, check=True)
                        packages = set(result.stdout.splitlines())
                        self.assertTrue({'hyprland', 'pipewire', 'wireplumber', 'networkmanager', 'evolution', 'kdeconnect', 'gnome-keyring', 'quickshell', 'blueman', 'cups'} <= packages)
                        self.assertNotIn('ukvm', packages)
                        self.assertNotIn('igor-xdg-desktop-portal-hyprland', packages)

    def test_failed_package_selection_aborts_before_install_actions(self):
        source = (ROOT / 'installer/spectrum-installer-backend').read_text()
        function = source.split('install_system() {', 1)[1].split('\nif (($# == 0))', 1)[0]
        script = 'set -euo pipefail\nlight=true\nmode=plan\ncpu_profile=amd\ngpu_profile=vm\nform_factor=desktop\ncollect_packages(){ return 1; }\ndie(){ echo "$*"; exit 1; }\nrun(){ echo UNEXPECTED_INSTALL_ACTION; exit 99; }\ninstall_system() {' + function + '\ninstall_system'
        result = subprocess.run(['bash', '-c', script], capture_output=True, text=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn('Package selection failed', result.stdout)
        self.assertNotIn('UNEXPECTED_INSTALL_ACTION', result.stdout)

    def test_iso_compression_jobs_are_bounded_without_building_an_image(self):
        command = ['bash', '-c', 'declare -A file_permissions; source "$1"; printf "%s\\n" "${airootfs_image_tool_options[@]}" "${bootstrap_tarball_compression[@]}"', 'bash', str(ROOT / 'iso/spectrumos/profiledef.sh')]
        result = subprocess.run(command, env={**os.environ, 'SPECTRUM_ISO_JOBS': '2'}, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('-processors\n2\n', result.stdout)
        self.assertIn('-mem\n512M\n', result.stdout)
        self.assertIn('-T2', result.stdout)
        self.assertNotIn('--long', result.stdout)
        invalid = subprocess.run(command, env={**os.environ, 'SPECTRUM_ISO_JOBS': '0'}, capture_output=True, text=True)
        self.assertEqual(invalid.returncode, 2)


if __name__ == '__main__':
    unittest.main()
