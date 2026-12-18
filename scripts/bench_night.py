"""Compare reflection paths or GI sweep intervals on the same Night Line rail."""
import argparse
import math
import os
from pathlib import Path
from statistics import median
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MODES = ("off", "ssr", "auto")
METRICS = ("fps", "gpu_shadow_ms", "gpu_scene_ms", "gpu_post_ms", "cpu_ms", "update_ms")


def read_run(log, mode, width, height, frames, interval=None, shadows=False):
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
    if interval is not None:
        gi = row("perf gi ")
        if gi.get("interval") != str(interval):
            raise ValueError(f"expected GI interval {interval}, got {gi.get('interval')}")
        rays = int(gi["rays_per_frame"])
        if rays <= 0 or int(gi["probes_on"]) <= 0:
            raise ValueError("the probe grid is inactive")
        values.append(rays)
    if shadows:
        atlas = row("perf lamp_atlas ")
        faces = [float(atlas[key]) for key in ATLAS]
        if not all(math.isfinite(v) and v >= 0 for v in faces) or faces[0] == 0:
            raise ValueError(f"expected active mapped lamps, got {faces}")
        values.extend(faces)
    return values


ATLAS = ("lamps", "static_faces", "copied_faces", "moving_faces")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    parser.add_argument("--frames", type=int, default=1210)
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--width", type=int, default=1600)
    parser.add_argument("--tick", type=int, default=60, help="fixed simulation steps per second")
    parser.add_argument("--gi-intervals", nargs="+", type=int, metavar="FRAMES",
                        help="sweep probe intervals with automatic reflections")
    parser.add_argument("--lamp-shadows", action="store_true", help="enable and measure the platform shadow maps")
    args = parser.parse_args()
    intervals = args.gi_intervals
    if intervals and (len(set(intervals)) != len(intervals) or any(i < 1 or i > 16 for i in intervals)):
        parser.error("choose distinct probe intervals between 1 and 16")
    if args.tick < 1:
        parser.error("choose a positive simulation rate")
    if args.frames <= 10 or args.runs < 1 or args.width < 16 or args.width % 16:
        parser.error("use at least 11 frames, one run and a positive multiple of 16 for width")
    width, height = args.width, args.width * 9 // 16
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("AE3D_")}
    env.update(AE3D_API="vulkan", AE3D_HIDDEN="1", AE3D_CINEMATIC="1", AE3D_TICK=str(args.tick),
               AE3D_PERF="1", AE3D_PRESENT="immediate", AE3D_FRAMES=str(args.frames),
               AE3D_WIDTH=str(width), AE3D_HEIGHT=str(height))
    if args.lamp_shadows:
        env["AE3D_NIGHT_SHADOWS"] = "1"
    cases = intervals or MODES
    samples = {case: [] for case in cases}
    metrics = METRICS + (("rays_per_frame",) if intervals else ()) + (ATLAS if args.lamp_shadows else ())
    print("run", "interval" if intervals else "mode", *metrics)
    for run in range(args.runs):
        # Rotate the first case to distribute warm-up costs.
        i = run % len(cases)
        for case in cases[i:] + cases[:i]:
            mode = "auto" if intervals else case
            interval = case if intervals else None
            if intervals:
                env["AE3D_GI_INTERVAL"] = str(interval)
            env["AE3D_NIGHT_REFLECTIONS"] = mode
            data = subprocess.run([str(args.binary.resolve())], cwd=ROOT, env=env,
                                  stdout=subprocess.PIPE, text=True, check=True)
            values = read_run(data.stdout, mode, width, height, args.frames, interval, args.lamp_shadows)
            samples[case].append(values)
            print(run + 1, case, *values, flush=True)
    for case, rows in samples.items():
        print("median", case, *(median(column) for column in zip(*rows)))


if __name__ == "__main__":
    main()
