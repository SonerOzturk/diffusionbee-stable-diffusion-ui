"""Generate a small image with the packaged Intel backend on macOS."""

import json
import os
from pathlib import Path
import queue
import subprocess
import sys
import tempfile
import threading

core = Path(sys.argv[1]).resolve() / "Contents/Resources/core"
model = Path(sys.argv[2]).resolve()

with tempfile.TemporaryDirectory() as profile:
    env = {**os.environ, "HOME": profile, "PYTHONNOUSERSITE": "1"}
    command = [
        core / "python/bin/python3", "-X", "utf8", "-B", "-u",
        core / "backends/stable_diffusion/diffusionbee_backend.py",
    ]
    with subprocess.Popen(
        command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        env=env, encoding="utf-8", errors="replace",
    ) as process:
        lines = queue.Queue()

        def read_output():
            for line in process.stdout:
                lines.put(line.rstrip())
            lines.put(None)

        threading.Thread(target=read_output, daemon=True).start()
        requested = False
        try:
            while (line := lines.get(timeout=240)) is not None:
                print(line, flush=True)
                if line == "sdbk inrd" and not requested:
                    request = {
                        "prompt": "a red apple on a wooden table",
                        "model_tdict_path": str(model),
                        "img_width": 512, "img_height": 512,
                        "num_steps": 2, "seed": 2026, "num_imgs": 1,
                    }
                    process.stdin.write("b2py t2im " + json.dumps(request) + "\n")
                    process.stdin.flush()
                    requested = True
                elif line.startswith("sdbk errr "):
                    raise RuntimeError(line)
                elif line.startswith("sdbk nwim "):
                    result = json.loads(line[len("sdbk nwim "):])
                    with Path(result["generated_img_path"]).open("rb") as image:
                        header = image.read(24)
                    if header[:8] != b"\x89PNG\r\n\x1a\n" or header[16:24] != b"\0\0\x02\0" * 2:
                        raise RuntimeError("Expected a 512 × 512 PNG.")
                    break
            else:
                raise RuntimeError("The backend exited before generating an image.")
        finally:
            process.terminate()
