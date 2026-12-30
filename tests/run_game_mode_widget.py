import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="igor-game-mode-ui-") as temporary:
    folder = Path(temporary)
    (folder / "runtime").mkdir(mode=0o700)
    shutil.copytree(root / "configs/spectrum-shell", folder / "ui")
    (folder / "shell.qml").write_text(
        (root / "tests/qml/GameModeTests.qml").read_text().replace("../../configs/spectrum-shell", "ui"))
    adapter = folder / "gaming-adapter"
    adapter.write_text('''#!/bin/sh
echo '{"ok":true,"game":"Test Game","fullscreen":true,"ready":true,"benchmark":null,"monitors":[{"name":"DP-1","adaptiveSync":true}],
"results":[{"game":"game","time":1766900000,"average":66.5,"low_1":50.1,"low_01":40.2,"change":6.5,"display":true},
{"game":"game","time":1766800000,"average":60.0,"low_1":45.0,"low_01":39.0,"change":null}],
"tools":[{"name":"Steam","installed":true},{"name":"MangoHud","installed":true},{"name":"Lutris","installed":false}]}'
''')
    adapter.chmod(0o755)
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
    if result.returncode or not re.search(r"Game Mode UI: \d+ passed 0 failed", result.stdout):
        raise SystemExit(1)
