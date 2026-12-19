"""Exercise Meridian through its loopback channel on a local graphics device."""
import argparse
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time


def exercise(sock, settings):
    with sock.makefile("rb") as replies:
        def call(op, **args):
            packet = json.dumps(dict(id=1, op=op, **args))
            sock.sendall((packet + "\n").encode())
            result = json.loads(replies.readline())
            if not result["ok"]:
                raise RuntimeError(result)
            return result.get("result")

        def key(code):
            for down in (True, False):
                call("frame.step", count=1, input=dict(key=code, down=down))

        def changed(code):
            call("frame.capture")
            call("frame.hold")
            key(code)
            call("frame.capture")
            return call("frame.diff", tolerance=6)["fraction"]

        call("frame.step", count=12)
        start = call("camera.get")
        call("frame.step", count=12)
        if start == call("camera.get"):
            raise RuntimeError("opening the panel stopped tracking")
        key(ord("P"))
        held = call("camera.get")
        call("frame.step", count=12)
        if held != call("camera.get"):
            raise RuntimeError("pause did not hold the camera")

        grade = changed(ord("G"))
        timings = changed(292)  # F3
        print(f"Changed pixels with the camera held, grade {grade:.2%}, timings {timings:.2%}")
        if grade < 0.01 or timings < 0.005:
            raise RuntimeError("a live shortcut had no visible effect")

        # Start at Quality. Traverse the scrolling panel with the keyboard.
        names = ("ray_reflections", "ssr", "fog", "reflection_lamps",
                 "gi_interval", "exposure", "bloom_strength")
        for row in range(1, 25):
            key(264)  # Down
            if row == 12:
                for _ in range(13):
                    key(262)  # Startup to 144 FPS in the ordered choices
            if row >= 17:
                key(262)  # Right
        key(256)  # Escape
        call("frame.step", count=2)
        saved = json.loads(settings.read_bytes())["settings"]
        for name in names:
            if saved["video." + name] != 1:
                raise RuntimeError(f"{name} did not persist")
        if saved["video.fps"] != 5 or saved["video.pacing"] != 1:
            raise RuntimeError("144 FPS or refresh pacing did not persist")
        print("All seven lighting options, 144 FPS and refresh pacing persisted")
        call("quit")


def check(executable):
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        port = folder / "port"
        env = dict(os.environ, AE3D_SETTINGS_DIR=tmp, AE3D_AGENT="auto",
                   AE3D_AGENT_PORT_FILE=str(port), AE3D_TICK="60", AE3D_FRAMES="",
                   AE3D_OPTIONS_OPEN="1", AE3D_CINEMATIC="1", AE3D_HIDDEN="1",
                   AE3D_FRAME_TRACE="0", AE3D_WIDTH="1280", AE3D_HEIGHT="720",
                   AE3D_LOOK="0", AE3D_TAA="0")
        proc = subprocess.Popen([str(executable.resolve())], env=env)
        try:
            deadline = time.monotonic() + 60
            while not (port.exists() and port.stat().st_size):
                if proc.poll() is not None or time.monotonic() > deadline:
                    raise RuntimeError("Meridian did not open its loopback channel")
                time.sleep(0.05)
            with socket.create_connection(("127.0.0.1", int(port.read_text())), timeout=30) as sock:
                exercise(sock, folder / "settings.json")
            if proc.wait(timeout=30):
                raise RuntimeError("Meridian failed during shutdown")
        finally:
            if proc.poll() is None:
                proc.kill()
                proc.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    check(parser.parse_args().executable)
