"""Exercise Meridian through its loopback channel on a local graphics device."""
import argparse
import json
import os
import statistics
from pathlib import Path
import socket
import subprocess
import tempfile
import time


def benchmark_curves(call, key):
    """Measure the same held view in alternating order, after GPU queries settle."""
    samples = [[], []]
    active = 0
    for block in range(10):
        for mode in (block % 2, 1 - block % 2):
            if active != mode:
                key(ord("T"))
                active = mode
            call("frame.step", count=12)
            for _ in range(25):
                call("frame.step", count=3)
                stats = call("frame.stats")
                if not stats.get("stages_ms", {}).get("composite", 0) > 0:
                    raise RuntimeError("curve benchmark requires Vulkan GPU timestamps")
                samples[mode].append(stats)
    print(f"{stats['device']} at {stats['width']}x{stats['height']}, GPU milliseconds")
    for curve, rows in zip(("ACES", "PBR Neutral"), samples):
        for name, values in (
            ("composite", [r["stages_ms"]["composite"] for r in rows]),
            ("post", [r["post_ms"] for r in rows]),
        ):
            median = statistics.median(values)
            p95 = statistics.quantiles(values, n=20, method="inclusive")[18]
            print(f"{curve} {name} ({len(rows)} samples) median {median:.6f}, p95 {p95:.6f}")
    if active:
        key(ord("T"))


def exercise(sock, settings, benchmark=False, tour=False):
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

        if tour:
            def expect_sun(expected):
                sun = call("light.list")["lights"][0]
                if abs(sun["intensity"] - expected) > 1e-5:
                    raise RuntimeError(f"tour expected sunlight {expected}, got {sun}")

            def advance():
                for _ in range(6):
                    call("frame.step", count=30)

            call("frame.step", count=12)
            expect_sun(4.5)
            key(ord("P"))
            advance()
            expect_sun(4.5)
            key(ord("P"))
            for power in (3.8, 1.6, 0.5, 4.5):
                advance()
                expect_sun(power)
            key(ord("L"))
            advance()
            expect_sun(3.8)
            print("Lighting tour paused, cycled all four rigs and held the manual choice")
            call("quit")
            return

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

        # Hide the panel before comparing materials. The label alone
        # cannot satisfy the image check and the view remains paused.
        key(256)  # Escape
        call("frame.step", count=4)
        if held != call("camera.get"):
            raise RuntimeError("closing the menu moved the paused view")
        models = call("scene.tree")["models"]
        index, = [model["index"] for model in models if model["name"] == "Trefoil"]

        def surface(expected, metal, coat):
            model = call("model.get", index=index)
            if (abs(model["roughness"] - expected) > 1e-6 or
                    model["metallic"] != metal or model["clearcoat"] != coat):
                raise RuntimeError(f"unexpected surface {model}")

        surface(0.19, 1, 0)
        finishes = []
        for preset in ((0.07, 1, 0), (0.24, 1, 0), (0.32, 0, 1), (0.19, 1, 0)):
            finishes.append(changed(ord("M")))
            surface(*preset)
        roughness = []
        for value in (0.04, 0.12, 0.28, 0.50, 0.85, 0.19):
            roughness.append(changed(ord("N")))
            surface(value, 1, 0)
        if held != call("camera.get"):
            raise RuntimeError("the camera moved during material comparisons")
        # Adjacent polished settings may sample the same probe mip.
        # Verify every value above and visible contrast over the whole range.
        print(f"Smallest finish change {min(finishes):.2%}, largest roughness change {max(roughness):.2%}")
        if min(finishes) < 0.005 or max(roughness) < 0.01:
            raise RuntimeError("material controls did not change the held view")
        tone = changed(ord("T"))
        restored = changed(ord("T"))
        print(f"Changed pixels switching curves {tone:.2%}, switching back {restored:.2%}")
        if min(tone, restored) < 0.02:
            raise RuntimeError("tone mapping did not change the held scene in both directions")
        if benchmark:
            benchmark_curves(call, key)
            if held != call("camera.get"):
                raise RuntimeError("the camera moved during the benchmark")
        # Relight a held view without touching the material or camera.
        def lights():
            return call("light.list")["lights"]

        def measure_light(name):
            sample = call("frame.histogram")
            bins = sample["luma"]
            pixels = sample["width"] * sample["height"]
            if pixels <= 0 or len(bins) != 256 or sum(bins) != pixels or min(bins) < 0:
                raise RuntimeError("incomplete frame histogram")
            if not (0 <= sample["white"] <= sample["max_channel"] <= pixels and
                    0 <= sample["black"] <= bins[0] and sample["white"] <= bins[255]):
                raise RuntimeError("invalid display endpoint counts")
            total = 0
            levels = []
            for level, count in enumerate(bins):
                total += count
                while len(levels) < 3 and total * 100 >= pixels * (5, 50, 95)[len(levels)]:
                    levels.append(level)
            print(f"{name} luma p05/50/95 {levels}, black {sample['black']/pixels:.2%}, "
                  f"white {sample['white']/pixels:.2%}, any channel at max {sample['max_channel']/pixels:.2%}")
            if levels[-1] == levels[0]:
                raise RuntimeError(f"{name} has no contrast across the central 90% of the histogram")

        initial = lights()
        if len(initial) != 4:
            raise RuntimeError("unexpected Meridian light count")
        differences = []
        for label, expected in (("Skylight", 3.8), ("Blue hour", 1.6), ("Stage", 0.5), ("Amber", 4.5)):
            differences.append(changed(ord("L")))
            call("frame.step", count=6)
            measure_light(label)
            if abs(lights()[0]["intensity"] - expected) > 1e-5:
                raise RuntimeError("lighting shortcut did not change the key")
        if min(differences) < 0.02 or lights() != initial:
            raise RuntimeError("lighting cycle did not visibly change and restore the scene")
        print(f"Smallest change between lighting rigs {min(differences):.2%}")
        key(ord("B"))
        call("frame.step", count=45)
        key(ord("B"))
        stopped = lights()
        call("frame.step", count=12)
        if (initial[:-1] != stopped[:-1] or stopped != lights() or
                any(initial[-1][k] == stopped[-1][k] for k in ("position", "color")) or
                held != call("camera.get")):
            raise RuntimeError("beacon isolation changed the camera or other lights")
        print("Beacon moved, changed colour and stopped on a held camera")
        key(291)  # F2
        grade = changed(ord("G"))
        timings = changed(292)  # F3
        print(f"Changed pixels with the camera held, grade {grade:.2%}, timings {timings:.2%}")
        if grade < 0.01 or timings < 0.005:
            raise RuntimeError("a live shortcut had no visible effect")

        # Start at Quality. Traverse the scrolling panel with the keyboard.
        names = ("ray_reflections", "ssr", "fog", "reflection_lamps",
                 "gi_interval", "exposure", "bloom_strength")
        for row in range(1, 29):
            key(264)  # Down
            if row == 12:
                for _ in range(13):
                    key(262)  # Startup to 144 FPS in the ordered choices
            if row >= 17:
                key(262)  # Right
            if row == 25:
                key(262)  # ACES to PBR Neutral
            if row == 28:
                for _ in range(3):
                    key(262)  # Fixed to Spot
                call("frame.step", count=30)
        key(256)  # Escape
        call("frame.step", count=2)
        saved = json.loads(settings.read_bytes())["settings"]
        for name in names:
            if saved["video." + name] != 1:
                raise RuntimeError(f"{name} did not persist")
        if saved["video.fps"] != 5 or saved["video.pacing"] != 1:
            raise RuntimeError("144 FPS or refresh pacing did not persist")
        if saved["video.tone_mapper"] != 2:
            raise RuntimeError("PBR Neutral did not persist")
        if (saved["video.bloom_threshold"], saved["video.fxaa"], saved["video.metering"]) != (1, 1, 4):
            raise RuntimeError("bloom threshold, FXAA or spot exposure did not persist")
        print("Bloom threshold, FXAA, spot exposure, PBR Neutral, all seven lighting options, 144 FPS and refresh pacing persisted")
        call("quit")


def check(executable, benchmark=False, tour=False):
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        port = folder / "port"
        env = dict(os.environ, AE3D_SETTINGS_DIR=tmp, AE3D_AGENT="auto",
                   AE3D_AGENT_PORT_FILE=str(port), AE3D_TICK="60", AE3D_FRAMES="",
                   AE3D_LIGHT_TOUR="1" if tour else "0",
                   AE3D_OPTIONS_OPEN="0" if tour else "1", AE3D_CINEMATIC="1", AE3D_HIDDEN="1",
                   AE3D_FRAME_TRACE="0", AE3D_WIDTH="1280", AE3D_HEIGHT="720",
                   AE3D_LIGHT_RIG="0", AE3D_FINISH="0", AE3D_INK="0", AE3D_LOOK="0", AE3D_TAA="0")
        if benchmark:
            env.update(AE3D_WIDTH="1920", AE3D_HEIGHT="1080", AE3D_EYE="0")
        proc = subprocess.Popen([str(executable.resolve())], env=env)
        try:
            deadline = time.monotonic() + 60
            while not (port.exists() and port.stat().st_size):
                if proc.poll() is not None or time.monotonic() > deadline:
                    raise RuntimeError("Meridian did not open its loopback channel")
                time.sleep(0.05)
            with socket.create_connection(("127.0.0.1", int(port.read_text())), timeout=30) as sock:
                exercise(sock, folder / "settings.json", benchmark, tour)
            if proc.wait(timeout=30):
                raise RuntimeError("Meridian failed during shutdown")
        finally:
            if proc.poll() is None:
                proc.kill()
                proc.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("--benchmark", action="store_true",
                        help="also compare GPU times for both curves at 1080p on Vulkan")
    parser.add_argument("--tour", action="store_true",
                        help="also check automatic lighting, pause and manual takeover")
    args = parser.parse_args()
    check(args.executable, args.benchmark)
    if args.tour:
        check(args.executable, tour=True)
