"""Compare the same Night Line rail with only the reflection setting changed."""
import argparse
import math
import os
from pathlib import Path
from statistics import median
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MODES = ("off", "ssr", "auto")
METRICS = ("fps", "gpu_shadow_ms", "gpu_scene_ms", "gpu_post_ms", "cpu_ms", "update_ms")


def read_run(log, mode, width, height, frames):
    def row(prefix):
        matches = [line for line in log.splitlines() if line.startswith(prefix)]
        if len(matches) != 1:
            raise ValueError(f"expected one {prefix} row, got {len(matches)}")
        return dict(field.split("=", 1) for field in matches[0].split() if "=" in field)

    costs = row("perf backend=")
    paths = row("perf reflections ")
    measured = frames - 10
    expected = dict(backend="vulkan", present="immediate", width=str(width),
                    height=str(height), frames=str(measured))
    enabled = dict(ray_query="true", ray_enabled_frames=str(measured if mode == "auto" else 0),
                   ssr_enabled_frames=str(measured if mode == "ssr" else 0))
    for data, required in ((costs, expected), (paths, enabled)):
        for key, value in required.items():
            if data.get(key) != value:
                raise ValueError(f"{mode} expected {key}={value}, got {data.get(key)}")
    values = [float(costs[key]) for key in METRICS]
    if not all(math.isfinite(v) and v >= 0 for v in values) or min(values[0], values[2]) == 0:
        raise ValueError(f"invalid frame rate or GPU measurements {values}")
    return values


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    parser.add_argument("--frames", type=int, default=1210)
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--width", type=int, default=1600)
    args = parser.parse_args()
    if args.frames <= 10 or args.runs < 1 or args.width < 16 or args.width % 16:
        parser.error("use at least 11 frames, one run and a positive multiple of 16 for width")
    width, height = args.width, args.width * 9 // 16
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("AE3D_")}
    env.update(AE3D_API="vulkan", AE3D_HIDDEN="1", AE3D_CINEMATIC="1", AE3D_TICK="60",
               AE3D_PERF="1", AE3D_PRESENT="immediate", AE3D_FRAMES=str(args.frames),
               AE3D_WIDTH=str(width), AE3D_HEIGHT=str(height))
    samples = {mode: [] for mode in MODES}
    print("run mode", *METRICS)
    for run in range(args.runs):
        # Each path gets each position once in three repetitions.
        i = run % len(MODES)
        for mode in MODES[i:] + MODES[:i]:
            env["AE3D_NIGHT_REFLECTIONS"] = mode
            data = subprocess.run([str(args.binary.resolve())], cwd=ROOT, env=env,
                                  stdout=subprocess.PIPE, text=True, check=True)
            values = read_run(data.stdout, mode, width, height, args.frames)
            samples[mode].append(values)
            print(run + 1, mode, *values, flush=True)
    for mode, rows in samples.items():
        print("median", mode, *(median(column) for column in zip(*rows)))


if __name__ == "__main__":
    main()
