"""Check exact Plaza replay, or compare motion over 30 paired seeds."""
import argparse
import math
import os
from pathlib import Path
import re
from statistics import mean, stdev
import subprocess

ROOT = Path(__file__).resolve().parents[1]
FRAMES = 2400
SEEDS = (1, 2, 3)


def readings(output, stances=False, viewer=False, figures=24):
    lines = output.splitlines()
    steps = [int(line.split()[1]) for line in lines if line.startswith("hash ")]
    if steps != list(range(1, FRAMES + 1)):
        raise ValueError("expected one ordered state hash per fixed step")
    if viewer:
        if any(line.startswith(("plaza scorecard ", "plaza meters ", "  person ",
                                "plaza thrown up ", "stance ")) for line in lines):
            raise ValueError("viewer emitted a score report")
        sections = [line for line in lines if line.startswith(
            ("profile plaza measures:", "profile plaza: its measures ", "profile plaza: its report "))]
        if not sections or any(not line.endswith(" calls=0") for line in sections):
            raise ValueError("viewer still collecting scores")
        return [line for line in lines if line.startswith("hash ")], profile(lines, "fixed update")
    for prefix in ("plaza scorecard ", "plaza meters ", "plaza thrown up "):
        if sum(line.startswith(prefix) for line in lines) != 8:
            raise ValueError(f"missing or repeated {prefix.strip()} readings")
    people = [int(line.split()[1]) for line in lines if line.startswith("  person ")]
    if people != list(range(figures)) * 8:
        raise ValueError("expected one reading per walker in each report")
    if sum(bool(re.match(rf"plaza [0-9]+ s: {figures} walkers;", line)) for line in lines) != 8:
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
    return results, profile(lines, "its measures ")


def profile(lines, section):
    costs = [float(line.split("mean=")[1].split()[0]) for line in lines
             if line.startswith("profile plaza: " + section)]
    if len(costs) != 1 or not math.isfinite(costs[0]) or costs[0] <= 0:
        raise ValueError("expected a positive profiler mean")
    return costs[0]


def run(path, seed, stances=False, viewer=False, figures=24):
    env = {k: v for k, v in os.environ.items() if not k.startswith("AE3D_")}
    # The motion run is hidden. Request immediate presentation to
    # avoid measuring a monitor refresh wait on Vulkan. The separate
    # plaza_budget.py comparison checks the actual mode on both runs.
    env.update(AE3D_PRESENT="immediate", AE3D_FRAMES=str(FRAMES), AE3D_TICK="60", AE3D_FIGURES=str(figures),
               AE3D_HIDDEN="1", AE3D_SEED=str(seed), AE3D_HASH="1",
               AE3D_PROFILE="1", AE3D_EACH="1", AE3D_WIDTH="640", AE3D_HEIGHT="360")
    if viewer:
        env["AE3D_SCORE"] = "0"
    if stances:
        env["AE3D_STANCES"] = "1"
    out = subprocess.run([path], cwd=ROOT, env=env, check=True, text=True,
                         stdout=subprocess.PIPE, timeout=600)
    return readings(out.stdout, stances, viewer, figures)


# Each report is cumulative. Compare the last one from each seed, never
# the sum of its eight samples. Lower is better for these defect measures.
METRICS = {
    "backward knees (s)": "knees backwards",
    "splay (s)": "legs splayed",
    "overlap (s)": "figures inside each other",
    "ground penetration (s)": "sunk in the ground",
    "car penetration (s)": "in the car",
    "head spin (s)": "heads spinning",
    "walk-through (s)": "bodies walked through",
    "skating (cm/walker-s)": "toes skating",
    "walking flickers": "legs flickering",
    "worst slide (mm)": "a toe skating",
    "worst penetration (mm)": "a sole",
    "worst flicker (rad)": "a leg flickering",
}
PAIRS = 30


def score(lines):
    scorecard, meters = (next(line for line in reversed(lines) if line.startswith(prefix))
                         for prefix in ("plaza scorecard ", "plaza meters "))
    if scorecard.split()[2] != meters.split()[2]:
        raise ValueError("scorecard and motion readings end at different times")
    result = {}
    for name, label in METRICS.items():
        values = re.findall(r"\b" + re.escape(label) + r" (\S+)", scorecard + " " + meters)
        if len(values) != 1:
            raise ValueError(f"expected one reading for {name}")
        value = float(values[0])
        if not math.isfinite(value) or value < 0:
            raise ValueError(f"invalid {name} reading")
        result[name] = value
    return result


def summarize(pairs):
    if len(pairs) != PAIRS:
        raise ValueError("expected all 30 paired seeds")
    yield "Per-seed means and paired changes (after minus before). SD is across seeds."
    yield f"{'Measure':26} {'Before':>10} {'After':>10} {'Change':>10} {'SD':>10} {'Better/same/worse':>18}"
    for name in METRICS:
        before, after = zip(*((a[name], b[name]) for a, b in pairs))
        delta = [b - a for a, b in zip(before, after)]
        counts = f"{sum(d < 0 for d in delta)}/{delta.count(0)}/{sum(d > 0 for d in delta)}"
        yield (f"{name:26} {mean(before):10.5g} {mean(after):10.5g} "
               f"{mean(delta):+10.5g} {stdev(delta):10.5g} {counts:>18}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("--figures", type=int, default=24, help="walkers in both builds (default 24)")
    parser.add_argument("--stances", action="store_true",
                        help="compare every logged stance, including sole clearance")
    parser.add_argument("--scorecard", action="store_true",
                        help="compare motion changes across seeds 1 to 30 instead of requiring exact replay")
    parser.add_argument("--viewer", action="store_true",
                        help="also verify every tick with AE3D_SCORE=0 on the second build")
    args = parser.parse_args()
    if args.figures < 1:
        parser.error("--figures must be positive")
    if args.viewer and args.scorecard:
        parser.error("--viewer needs the exact replay check")
    if args.scorecard and args.stances:
        parser.error("--stances is an exact replay check")
    builds = [args.before.resolve(strict=True), args.after.resolve(strict=True)]
    times = [[], []]
    pairs = []
    for seed in (range(1, PAIRS + 1) if args.scorecard else SEEDS):
        samples = {}
        for index in ((0, 1) if seed % 2 else (1, 0)):
            samples[index], cost = run(builds[index], seed, args.stances, figures=args.figures)
            times[index].append(cost)
        if args.scorecard:
            pairs.append((score(samples[0]), score(samples[1])))
            print(f"seed {seed}/{PAIRS} recorded", flush=True)
            continue
        for a, b in zip(samples[0], samples[1], strict=True):
            if a != b:
                raise ValueError(f"seed {seed} changed\n{a}\n{b}")
        if args.viewer:
            hashes, fixed = run(builds[1], seed, viewer=True, figures=args.figures)
            if hashes != [line for line in samples[1] if line.startswith("hash ")]:
                raise ValueError(f"seed {seed} changed state with scoring off")
            print(f"seed {seed} viewer matched, fixed update {fixed:.4f} ms", flush=True)
        print(f"seed {seed} matched, measures {times[0][-1]:.4f} -> {times[1][-1]:.4f} ms", flush=True)
    if args.scorecard:
        print("\n".join(summarize(pairs)))
        return
    print(f"three-seed mean {mean(times[0]):.4f} -> {mean(times[1]):.4f} ms")


if __name__ == "__main__":
    main()
