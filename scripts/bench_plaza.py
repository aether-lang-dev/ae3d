"""Compare two plaza builds over 7,200 ticks, including each walker's reports."""
import argparse
import math
import os
from pathlib import Path
import re
from statistics import mean
import subprocess

ROOT = Path(__file__).resolve().parents[1]
FRAMES = 2400
SEEDS = (1, 2, 3)


def readings(output, stances=False):
    lines = output.splitlines()
    steps = [int(line.split()[1]) for line in lines if line.startswith("hash ")]
    if steps != list(range(1, FRAMES + 1)):
        raise ValueError("expected one ordered state hash per fixed step")
    for prefix, expected in (("plaza scorecard ", 8), ("plaza meters ", 8),
                             ("plaza thrown up ", 8), ("  person ", 8 * 24)):
        if sum(line.startswith(prefix) for line in lines) != expected:
            raise ValueError(f"missing or repeated {prefix.strip()} readings")
    if sum(bool(re.match(r"plaza [0-9]+ s: 24 walkers", line)) for line in lines) != 8:
        raise ValueError("expected eight reports for the full crowd")
    if stances and not any(line.startswith("stance ") for line in lines):
        raise ValueError("missing per-stance readings")
    results = []
    for line in lines:
        if line.startswith(("hash ", "plaza ", "  person ", "stance ")):
            # Only these wall times may differ. Keep the simulated times.
            line = re.sub(r"frame [0-9.e+-]+ ms on average, [0-9.e+-]+ at most", "frame time", line)
            line = re.sub(r"the bodies put on in [0-9.e+-]+ ms", "body time", line)
            results.append(line)
    costs = [float(line.split("mean=")[1].split()[0]) for line in lines
             if line.startswith("profile plaza: its measures ")]
    if len(costs) != 1 or not math.isfinite(costs[0]) or costs[0] <= 0:
        raise ValueError("expected a positive profiler mean")
    return results, costs[0]


def run(path, seed, stances=False):
    env = {k: v for k, v in os.environ.items() if not k.startswith("AE3D_")}
    env.update(AE3D_FRAMES=str(FRAMES), AE3D_TICK="60", AE3D_FIGURES="24",
               AE3D_HIDDEN="1", AE3D_SEED=str(seed), AE3D_HASH="1",
               AE3D_PROFILE="1", AE3D_EACH="1", AE3D_WIDTH="640", AE3D_HEIGHT="360")
    if stances:
        env["AE3D_STANCES"] = "1"
    out = subprocess.run([path], cwd=ROOT, env=env, check=True, text=True,
                         stdout=subprocess.PIPE, timeout=600)
    return readings(out.stdout, stances)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--stances", action="store_true",
                        help="compare every logged stance, including sole clearance")
    args = parser.parse_args()
    builds = [args.before.resolve(strict=True), args.after.resolve(strict=True)]
    times = [[], []]
    for seed in SEEDS:
        samples = {}
        for index in ((0, 1) if seed % 2 else (1, 0)):
            samples[index], cost = run(builds[index], seed, args.stances)
            times[index].append(cost)
        for a, b in zip(samples[0], samples[1], strict=True):
            if a != b:
                raise ValueError(f"seed {seed} changed\n{a}\n{b}")
        print(f"seed {seed} matched, measures {times[0][-1]:.4f} -> {times[1][-1]:.4f} ms", flush=True)
    print(f"three-seed mean {mean(times[0]):.4f} -> {mean(times[1]):.4f} ms")


if __name__ == "__main__":
    main()
