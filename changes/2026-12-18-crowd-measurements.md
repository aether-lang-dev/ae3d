### Comparing Plaza motion

Build `tools/plaza_showcase.ae` from both revisions. From the repository root, run
`python3 scripts/bench_plaza.py path/to/before path/to/after --scorecard`.
The tool alternates build order across seeds 1 through 30. Each run uses
24 walkers for 2,400 fixed steps at 60 Hz. It checks the sequence of state
hashes and report counts before reading the last cumulative report.

Each row gives the two means and the mean and sample standard deviation
of the 30 paired differences. A negative change means a smaller defect.
The last column counts seeds that improved, tied or regressed. A worst
slide is the maximum within one run, averaged across seeds. Review the
spread and counts alongside the mean, especially when collisions change
which walkers meet. The report makes no automatic pass or fail decision
about a motion change.

For optimizations that must preserve motion exactly, omit `--scorecard`.
The three-seed replay still checks every hash and report. Add `--stances`
to compare individual stances as well.

### Advancing a crowd's animation

`ecs.advance_phase(world, phase, cycles)` advances the first component of
each live slot, wrapping at a full cycle. For a two-second loop, pass
`dt / 2.0`. Negative increments play backwards. Dead slots and other
components stay untouched. A missing or short column returns false before
any slot is changed. A shared-library caller makes one call for the crowd.
