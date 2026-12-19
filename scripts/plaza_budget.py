"""Pair Plaza's hidden Vulkan presentation modes on identical simulation steps."""
import argparse
from collections import defaultdict
import os
from pathlib import Path
import re
from statistics import median
import subprocess

from bench_plaza import ROOT, FRAMES, readings

WARMUP = 60
MEASURED = FRAMES - WARMUP
MODES = ("fifo", "immediate")


def parse(output, expected_mode, figures, lod=False):
    hashes, _ = readings(output, viewer=True, figures=figures)
    headers = re.findall(r"^profile present=(\S+) width=(\d+) height=(\d+)$", output, re.M)
    if headers != [(expected_mode, "1280", "720")]:
        raise ValueError(f"requested {expected_mode} at 1280x720, observed {headers}")
    if output.splitlines().count(f"profile frames={MEASURED} (from frame {WARMUP + 1})") != 1:
        raise ValueError("incomplete capture")
    calls = re.findall(r"^profile character: fixed update: [^\n]+ calls=(\S+)$", output, re.M)
    if len(calls) != 1 or float(calls[0]) != figures:
        raise ValueError(f"expected {figures} character updates per frame, observed {calls}")
    rates = [line for line in output.splitlines() if line.startswith("plaza pose rates ")]
    if len(rates) != int(lod):
        raise ValueError("unexpected animation LOD mode")
    if lod:
        match = re.fullmatch(r"plaza pose rates full=(\d+) half=(\d+) quarter=(\d+) protected=(\d+)", rates[0])
        if not match:
            raise ValueError("invalid animation LOD counts")
        full, half, quarter, protected = map(int, match.groups())
        if full + half + quarter != figures * FRAMES or protected > full:
            raise ValueError("inconsistent animation LOD counts")
    rows = {}
    for line in output.splitlines():
        if not line.startswith("budget "):
            continue
        match = re.fullmatch(r"budget (.+): limit_ns=(\d+) frames=(\d+) missed=(\d+) excess_ns=(\d+)", line)
        if not match:
            raise ValueError(f"invalid budget row {line}")
        name = match[1]
        limit, active, missed, excess = map(int, match.groups()[1:])
        if (name in rows or not limit or not missed <= active <= MEASURED
                or excess < missed or (not missed and excess)):
            raise ValueError(f"inconsistent budget row {line}")
        rows[name] = limit, active, missed, excess
    for name in ("frame: loop", "frame: simulation", "frame: drawing", "vulkan: fence wait"):
        if name not in rows or rows[name][1] != MEASURED:
            raise ValueError(f"incomplete timer {name}")
    timings = re.findall(r"^percentiles samples=(\d+) p50_ns=(\d+) p95_ns=(\d+) p99_ns=(\d+)$", output, re.M)
    if len(timings) != 1 or output.count("peak watch=frame: loop frame=") != 1:
        raise ValueError("expected frame loop percentiles")
    count, p50, p95, p99 = map(int, timings[0])
    if count != MEASURED or not 0 < p50 <= p95 <= p99:
        raise ValueError("invalid frame loop distribution")
    return hashes, rows, (p50, p95, p99)


def run(exe, mode, figures, seed, lod=False):
    env = {k: v for k, v in os.environ.items() if not k.startswith("AE3D_")}
    env.update(AE3D_API="vulkan", AE3D_PRESENT=mode, AE3D_HIDDEN="1",
               AE3D_TICK="60", AE3D_PLAZA="1", AE3D_PLAZA_LOD=str(int(lod)), AE3D_FIGURES=str(figures), AE3D_SEED=str(seed),
               AE3D_WIDTH="1280", AE3D_HEIGHT="720", AE3D_FRAMES=str(FRAMES), AE3D_HASH="1",
               AE3D_SCORE="0", AE3D_PLAZA_BUDGETS="1", AE3D_PROFILE="1",
               AE3D_PROFILE_FROM=str(WARMUP), AE3D_PROFILE_PEAK="frame: loop")
    out = subprocess.run([exe], cwd=ROOT, env=env, stdout=subprocess.PIPE, text=True, check=True)
    return parse(out.stdout, mode, figures, lod)


def compare(exe, figures, seed, pairs, lod=False):
    times = defaultdict(list)
    totals = defaultdict(lambda: [0, 0, 0])
    baseline = limits = None
    for pair in range(pairs):
        for mode in (MODES if pair % 2 == 0 else MODES[::-1]):
            hashes, rows, percentiles = run(exe, mode, figures, seed, lod)
            current = {key: row[0] for key, row in rows.items()}
            if baseline is None:
                baseline, limits = hashes, current
            if hashes != baseline:
                raise ValueError(f"simulation changed in {mode} pair {pair + 1}")
            if current != limits:
                raise ValueError("section names or budgets changed")
            times[mode].append(percentiles)
            for section, row in rows.items():
                counts = totals[mode, section]
                for i, value in enumerate(row[1:]):
                    counts[i] += value
        print(f"pair {pair + 1} matched all {FRAMES} steps", flush=True)
    for mode in MODES:
        ms = [median(col) / 1e6 for col in zip(*times[mode])]
        print(f"{mode} median run p50 {ms[0]:.3f}  p95 {ms[1]:.3f}  p99 {ms[2]:.3f} ms")
        for section, limit in limits.items():
            active, missed, excess = totals[mode, section]
            print(f"  {section}  {limit/1e6:.3f} ms  missed {missed}/{active}  excess {excess/1e6:.3f} ms")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("--figures", type=int, default=24)
    parser.add_argument("--seed", type=int, default=3)
    parser.add_argument("--pairs", type=int, default=3)
    parser.add_argument("--lod", action="store_true", help="use screen-size animation rates in both modes")
    args = parser.parse_args()
    if args.pairs < 1 or args.figures < 1:
        parser.error("figures and pairs must be positive")
    compare(args.exe.resolve(strict=True), args.figures, args.seed, args.pairs, args.lod)
