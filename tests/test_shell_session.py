import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ShellSessionTests(unittest.TestCase):
    def run_session(self, ready_after):
        with tempfile.TemporaryDirectory() as temporary:
            base = Path(temporary)
            tools = {
                "qs": "exit 0",
                "systemctl": "exit 0",
                "sleep": "exec /usr/bin/sleep 0.002",
                "busctl": f'echo x >> "{base}/checks"\n'
                          f'(( $(wc -l < "{base}/checks") > {ready_after} )) || exit 1\n'
                          f'echo "PID=$(cat "{base}/pid")"\ntouch "{base}/ready"',
                "shell": f'echo $$ > "{base}/pid"\n'
                         f'for _ in {{1..2000}}; do [[ -e "{base}/ready" ]] && exit 0; /usr/bin/sleep 0.01; done\nexit 3',
            }
            for name, body in tools.items():
                (base / name).write_text("#!/usr/bin/env bash\n" + body + "\n")
                (base / name).chmod(0o755)
            (base / "shell.qml").touch()
            session = (ROOT / "scripts/spectrum-shell-session").read_text()
            session = session.replace("/usr/share/spectrumos/spectrum-shell/shell.qml", str(base / "shell.qml"))
            session = session.replace("/usr/lib/spectrumos/spectrum-shell &", f'"{base}/shell" &')
            return subprocess.run(["bash", "-c", session], capture_output=True, text=True, timeout=60,
                                  env={**os.environ, "PATH": f"{base}:{os.environ['PATH']}"})

    def test_slow_computer_gets_time_to_load_the_shell(self):
        # 200 revisiones son unos 50 segundos reales.
        result = self.run_session(200)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_shell_that_never_takes_notifications_is_stopped(self):
        result = self.run_session(100000)
        self.assertEqual(result.returncode, 1)
        self.assertIn("did not acquire desktop notifications", result.stderr)


if __name__ == "__main__":
    unittest.main()
