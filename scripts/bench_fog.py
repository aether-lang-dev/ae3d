"""Measure Vulkan fog GPU time on the same Meridian rail, rotating grid order."""
import argparse
import math
import os
from pathlib import Path
from statistics import median
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LEVELS = ("Standard", "Economy", "Fine")


def measure(log, frames):
    def fields(prefix):
        rows = [line for line in log.splitlines() if line.startswith(prefix)]
        if len(rows) != 1:
            raise ValueError(f"expected one {prefix} line, got {len(rows)}")
        return dict(item.split("=", 1) for item in rows[0].split() if "=" in item)

    run = fields("perf backend=")
    expected = dict(backend="vulkan", width="1920", height="1080", frames=str(frames - 10))
    if any(run.get(key) != value for key, value in expected.items()):
        raise ValueError(f"unexpected measurement {run}")
    cost = float(fields("perf stages ")["fog"])
    if not math.isfinite(cost) or cost <= 0:
        raise ValueError("no fog timestamps")
    return cost


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=6)
    parser.add_argument("--frames", type=int, default=240)
    args = parser.parse_args()
    if args.runs < 1 or args.frames <= 10:
        parser.error("need at least one run and more than ten warm-up frames")
    exe = ROOT / "build" / ("atrium.exe" if os.name == "nt" else "atrium")
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("AE3D_")}
    env.update(AE3D_API="vulkan", AE3D_HIDDEN="1", AE3D_WIDTH="1920", AE3D_HEIGHT="1080",
               AE3D_PERF="1", AE3D_TICK="60", AE3D_CINEMATIC="1", AE3D_FRAMES=str(args.frames))
    samples = [[] for _ in LEVELS]
    with tempfile.TemporaryDirectory() as config:
        env["AE3D_SETTINGS_DIR"] = config
        for iteration in range(args.runs):
            for offset in range(len(LEVELS)):
                level = (iteration + offset) % len(LEVELS)
                env["AE3D_VFOG_GRID"] = str(level)
                result = subprocess.run([exe], env=env, cwd=ROOT, check=True,
                                        stdout=subprocess.PIPE, text=True, timeout=180)
                samples[level].append(measure(result.stdout, args.frames))
    for name, values in zip(LEVELS, samples):
        print(f"{name:8s} median {median(values):.5f} ms   range {min(values):.5f} to {max(values):.5f}")


if __name__ == "__main__":
    main()
