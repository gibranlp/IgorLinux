import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="igor-system-widgets-") as temporary:
    folder = Path(temporary)
    (folder / "runtime").mkdir(mode=0o700)
    shutil.copytree(root / "configs/spectrum-shell", folder / "ui")
    (folder / "shell.qml").write_text(
        (root / "tests/qml/SystemWidgetsTests.qml").read_text().replace("../../configs/spectrum-shell", "ui"))
    # Sin Wayland no hay ventanas de capa; la prueba usa una ventana normal con la misma geometría.
    panel = folder / "ui/WelcomePanel.qml"
    source = panel.read_text().replace("PanelWindow {", "FloatingWindow {", 1)
    panel.write_text(re.sub(r"(?m)^    (WlrLayershell\.|exclusionMode:|anchors \{ top: true|mask:|ShellFocus ).*\n", "", source))
    adapter = folder / "health-adapter"
    adapter.write_text('''#!/bin/sh
echo "$1 $2" >> "$(dirname "$0")/calls"
[ "$1" != report ] || { echo '{"ok":true,"text":"REPORT"}'; exit 0; }
echo '{"ok":true,"items":[{"id":"services","status":"problem","title":"Some services stopped","detail":"","details":["x.service"],"action":"restart-services"},
{"id":"disk","status":"ok","title":"Storage has enough space","detail":"104 GB free","details":[],"action":"clean-packages"},
{"id":"shell-qt","status":"warn","title":"Qt","detail":"","details":[],"action":"updates"},
{"id":"packages","status":"warn","title":"Changed files","detail":"","details":[],"action":""}],
"restore":{"available":true,"bootable":true,"points":[{"id":"20261228T024744Z-pre-upgrade","created":"2026-12-28T02:47:45+00:00","changes":4,"update":true},
{"id":"20261225T234709Z-pre-upgrade","created":"2026-12-25T23:47:09+00:00","changes":0,"update":true}]},
"lastRestore":{"status":"failed","time":"2026-12-28T02:47:45Z"}}'
''')
    adapter.chmod(0o755)
    risk = folder / "update-risk"
    risk.write_text('''#!/bin/sh
echo '{"ok":true,"pending":2,"error":"","risks":[{"id":"quickshell-qt","level":"caution","title":"Shell","detail":"Wait","link":""},{"id":"kernel","level":"info","title":"Restart","detail":"Kernel","link":""}]}'
''')
    risk.chmod(0o755)
    environment = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                       XDG_RUNTIME_DIR=str(folder / "runtime"), IGOR_FIXTURE=str(folder))
    environment.pop("DISPLAY", None)
    environment.pop("WAYLAND_DISPLAY", None)
    try:
        result = subprocess.run(["qs", "--path", str(folder / "shell.qml"), "--no-color"], env=environment,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=20)
    except subprocess.TimeoutExpired as error:
        # Si la prueba no carga, qs no termina solo; su salida explica por qué.
        print((error.stdout or b"").decode())
        raise SystemExit(1)
    print(result.stdout)
    if result.returncode or not re.search(r"System widgets UI: \d+ passed 0 failed", result.stdout):
        raise SystemExit(1)
