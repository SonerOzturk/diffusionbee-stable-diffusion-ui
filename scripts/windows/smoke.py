"""Check that the bundled backend emits its normal ready messages."""

import os
from pathlib import Path
import queue
import subprocess
import tempfile
import threading

core = Path("electron_app/dist_electron/win-unpacked/resources/core").resolve()
lines = queue.Queue()

with tempfile.TemporaryDirectory() as user_profile:
    env = {**os.environ, "USERPROFILE": user_profile, "CUDA_VISIBLE_DEVICES": "-1"}
    command = [
        core / "python/python.exe",
        "-X", "utf8", "-u",
        core / "backends/stable_diffusion/diffusionbee_backend.py",
    ]
    with subprocess.Popen(
        command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        env=env, encoding="utf-8", errors="replace",
    ) as process:
        def read_output():
            for line in process.stdout:
                lines.put(line.rstrip())
            lines.put(None)

        threading.Thread(target=read_output, daemon=True).start()
        loaded = False
        try:
            while (line := lines.get(timeout=90)) is not None:
                print(line, flush=True)
                if line == "sdbk mdld":
                    loaded = True
                elif loaded and line == "sdbk inrd":
                    break
            else:
                raise RuntimeError("The backend exited before it was ready.")
        finally:
            process.terminate()
