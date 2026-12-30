# Performance

What a frame costs, measured by the engine itself and said in numbers that
mean the same on every machine: the device's own timestamps around each
stage of the frame, and the CPU's time in building and submitting it.

## Measuring

Set `AE3D_PERF=1` to print average frame costs at shutdown. The engine
skips ten frames by default to let uploads and pipeline builds finish.
Set `AE3D_PERF_FROM=0` to include the first frame. For a shared measurement
window, set `AE3D_PERF_FROM` and `AE3D_PROFILE_FROM` to the same number of
warm-up frames. A run that ends during warm-up emits no frame average.

```
perf backend=vulkan frames=110 fps=86 gpu_shadow_ms=0.03 gpu_scene_ms=7.25 gpu_post_ms=0.01 cpu_ms=0.14 draws=6 width=1280 height=800
perf stages camdepth=0.03 sky=6.68 opaque=0.20 occlusion=0.06 transparent=0.28 sorts=0.00 rays=0.00 maps=0.03 lamps=0.00 lighting=0.00 grass=0.00 fog=0.00 screen_pass=0.00 composite=0.01 post_rest=0.00 ssr=0.00
```

Vulkan also reports `perf descriptors` per measured frame. Use it to
distinguish frequent binding from changes to the resources being bound.

| Counter | What it measures |
| --- | --- |
| `scene_binds` | Commands binding the scene sets with a dynamic uniform offset |
| `lookups` | Requests for a draw descriptor set |
| `probes` | Cache cells examined while resolving those requests |
| `writes` | Draw sets populated on a cache miss, including recycled sets |
| `uniform_bytes` | Payload copied into the uniform ring, including newly uploaded skin palettes and excluding alignment gaps |

A stable scene can bind thousands of sets and write none after warmup.
When `probes` is close to `lookups`, most requests resolve in the first
cell. A collision falls back to comparing the full texture tuple in the
frame slot. Each lookup checks the ring generation before reusing a set.

Use `frame.stats` on a held frame to find which pass accounts for a budget
change. Vulkan reports a `submissions` object with `shadow` (cascades and
lamp maps), `depth` (camera replay), `opaque`, `grass` and `other`. Each
contains `draw_calls`, `program_binds` and `material_binds`. Add all five
for each bind total. For the draw total omit `depth`, whose geometry is
already counted in the colour pass. Add its draws back to count replay
work. The counters describe the commands tracked by the renderer.

`AE3D_PERF=1` prints the corresponding averages as `perf submissions`
lines. A material switch counts a change in resources. A scene bind
also happens when only the uniform offset changes.

On Vulkan the frame is split by twenty timestamps -- the start, the
crowds' sorts done, the grass placed, the rays' structure built, the cascades, the end of
the shadow work; lighting setup, the camera depth, the opaque draws, the grass's blades,
the sky, the occlusion, the transparent draws; the volumetric fog's start
and end, the screen pass's, the composite's, and the post chain's end -- so
the second line says which stage a frame's cost is in: the scene's six,
the shadow work's four (the sorts, the rays' structure with the skinned
figures posed into it, and maps for the cascades and lamps for their faces),
and the newer passes' own (#1275):

- `clouds` measures the cloud march and temporal reprojection. The sky composite stays in `sky`.
- `lighting` covers sky capture, screen occlusion and dynamic probe updates before scene draws.
- `lamps` covers static face updates, atlas copies and moving casters. The `maps` stage now measures the cascades alone.

- `grass`: the grass fields the device places, placed (a compute pass
  before the shadows) and their blades drawn (after the other opaque
  draws, between stamps of their own).
- `fog`: the volumetric fog over the scene's light.
- `screen_pass`: a program's pass in the scene's light
  (`engine.set_screen_pass`).
- `composite`: the tone curve, the colour grade (#1251) and FXAA. The grade
  is a lookup inside the composite's pixel shader, not a pass, so its cost
  is the composite's with it against without.
- `ssr` measures the two downsample passes and the reflection draw.
  In Street Life set `AE3D_WET=1`, `AE3D_WALK_CAMERA=1.6` and
  `AE3D_TICK=30` to compare the same moving view with `AE3D_PERF=1`.
- `post_rest` covers the temporal pass or
  DLSS, the upscaler, depth of field, the bloom, the hooks (the overlay,
  the readback).

Vulkan reports the last complete frame, including offscreen views submitted
before its main draw. Each refreshed reflection face is one such view.
The timestamp queries retire in submission order when their fences are
ready. While a group is incomplete the previous complete frame stays
visible. The profiler records each submission separately, so two refreshed
faces and a main draw give three calls per GPU stage per frame.

These leaves add up to the frame (the shadow work, the scene and post),
since the stamps between them telescope: `test_vk_stages` holds a frame's
leaves to its whole within a microsecond. The same split is in the
editor's stats bar and in the agent channel's `frame.stats`.

What each scene stage holds:

- `camdepth`: nothing now. The depth is resolved after the opaque draws,
  so the stage stays, at zero, for a reader that names it.
- `opaque`: the opaque draws, the grass's blades apart.
- `sky`: the sky, drawn after them.
- `occlusion`: the depth resolved for the occlusion, the reflection and the
  water.
- `transparent`: the transparent draws (water, particles, glass) and the
  world's text.

A third line, `perf transparent_cover`, names what the transparent pass
shades, the largest five first:

```
perf transparent_cover mist=1.9(80) water=0.6(1) unnamed=0.2(3)
```

Each entry is a model name, the screens its bounds cover a frame (summed
over the models of that name), and its draws a frame. A blended surface is
lit once per layer at every pixel it covers, so this pass's cost goes with
that area, not with draws: about 1.75 ms per screen-covering layer at
640x360 with 4x MSAA on an M1 Pro (`test_vk_stages`' transparent scene).
The estimate is the model's bounds as the camera sees them, capped at a
screen (`engine.transparent_share`). It is an upper bound: a field of
sparse soft cards reads as the whole volume it fills, though its cards
cover a part of it. A model off the view, and an instanced one drawing
nothing (an emitter with no live particle), count for none. A particle emitter is named "particles" unless the
game names it (`core.model_set_name(particles.emitter_model(em), ...)`).

Until 2026-11-23 two stamps were written beside the next ones, so the
opaque draws read as `camdepth` and the transparent ones as `occlusion`
(`test_vk_stages` holds the split now).

On a device layered over Metal (MoltenVK: `vkdevice.portable()`), a stamp
lands only at a render pass's edge: Apple's GPUs sample their counters
where a pass begins or ends, not between draws. The marks inside the scene
pass are written at its next edge there. So `opaque` is the opaque draws
and the sky together, and when nothing splits the pass (no occlusion,
reflection or water to resolve the depth for) it is the whole scene pass,
transparent draws included. Before, a stamp written between draws came
back as the frame's end, and `opaque` carried everything after it. `update_ms`
is the behaviours' own time -- the fixed updates, the updates, the clips
advancing: the simulation -- which is where a frame goes once the device
is done with it: half a million zombies are 8 ms of device and 25 of
simulation.

### How much fragment work does the main camera submit?

On Vulkan, enable pipeline statistics for a diagnostic run.

```sh
AE3D_API=vulkan AE3D_PERF=1 AE3D_FRAGMENTS=1 AE3D_FRAMES=200 \
  AE3D_WIDTH=1280 AE3D_HEIGHT=720 ./build/smooth_terrain
```

The `perf fragments` line reports mean fragment shader invocations per
completed sample for the opaque colour pass, the sky, and the blended draws
(particles, glass, water). The opaque count excludes the depth prepass, grass
and blended draws, and none counts secondary cameras.
A device without pipeline statistics reports `samples=0 unavailable`.
The queries work with GPU timestamps disabled and reuse the existing
frame fence, so the last submissions can still be in flight.

Compare the counts at the same render resolution, camera and MSAA setting.
For example, if opaque invocations stay steady while the opaque stage gets
slower, investigate shader cost and memory traffic. A fragment invocation
is not a visible pixel. Depth rejection, sample shading and the GPU's
execution granularity can all affect the count. See the
[Vulkan pipeline statistics definition](https://docs.vulkan.org/spec/latest/chapters/queries.html#queries-pipestats).
The counters are off by default. Leave them off for final frame timings.

## Night Line reflection costs

The [Night Line benchmark](testing.md#night-line-reflection-costs) repeats
one camera rail and changes only the requested reflection path. The table
shows median frame rates from three runs per mode on an RTX 4070 Ti with
Windows, Vulkan, immediate presentation and 4x MSAA. Each release run
measured 1,200 frames after ten warm-up frames. Ray queries remained
available for the rest of the lighting in every run.

| Render size | Reflections off | Screen space | Ray queries |
| --- | ---: | ---: | ---: |
| 960 x 540 | 599.1 FPS | 574.9 FPS | 586.5 FPS |
| 1280 x 720 | 490.5 FPS | 463.7 FPS | 472.5 FPS |
| 1600 x 900 | 392.3 FPS | 368.4 FPS | 374.5 FPS |

At 1600 x 900, median GPU scene times were 1.30 ms with local reflections
off, 1.30 ms with screen-space reflections and 1.41 ms with ray queries.
The corresponding post-processing times were 0.19, 0.32 and 0.19 ms.
The two reflection paths add work at different stages. Compare both
stages and the end-to-end rate.

These measurements include the instanced station lettering. The sweep
ran after the build and test jobs finished on this machine. Repeat it on
your target GPU before choosing a reflection path.

## Frame capture

`AE3D_SNAPSHOT` and `AE3D_SNAPSHOT_BURST` write lossless RGBA images on
OpenGL and Vulkan. Captures use the [PNG Sub filter](https://www.w3.org/TR/png-3/#filter-types)
and level 3 compression. The first pixel in each row stays intact, then
each channel stores its difference from the previous pixel modulo 256.
The ordinary asset and save-slot encoders keep their previous settings.

Capture includes readback, compression and file writes. Disable it for
frame-rate measurements. To time the encoder separately, compare
`png.write` and `png.write_frame` on the same top-down RGBA buffers and
check every decoded channel, including alpha.

## Measuring lamp ray budgets

Run `./build.sh tools/measure_lamp_rays.ae && ./build/measure_lamp_rays`
on a Vulkan device with ray queries. The tool keeps ten overlapping lamps
lit at 2560 by 1440. It disables lamp maps and uses steady sky illumination
so a lamp that falls outside the budget still lights the scene but casts no
shadow. Each round rotates the order, warms up for 30 frames per setting,
then records 600 frames. The report combines three rounds per setting.

On a Windows RTX 4070 Ti, driver 621.47, 4x MSAA, Aether 0.986.0 and
GCC -O2, the stationary sphere and plane gave these GPU timestamps in ms.

| Lamp ray limit | Opaque median | GPU median | GPU p95 | GPU p99 |
|---|---:|---:|---:|---:|
| Unrestricted | 2.545 | 3.269 | 3.745 | 3.865 |
| 4 | 1.918 | 2.637 | 3.107 | 3.230 |
| 2 | 1.731 | 2.448 | 2.915 | 3.056 |
| 0 | 1.552 | 2.263 | 2.703 | 2.867 |

The GPU total sums shadow, scene and post. It excludes CPU submission
and presentation. In a game, check the shadow transitions along a camera
path and measure again with the intended mapped shadow budget.

## A frame's cost by system

`AE3D_PROFILE=1` says, when the engine shuts down, where the frame's CPU
time went system by system, as UE's stat groups and Unity's profiler
markers split it (`ae3d.profiler`, #1182): each section's mean a frame,
its worst frame and which frame that was, and how many times a frame it
ran, past the first `AE3D_PROFILE_FROM` frames (60):

```
profile frames=2340 (from frame 61)
profile frame: simulation: mean=9.03425 worst=215.941 at=1501 calls=1
profile character: steering: mean=2.87741 worst=4.5698 at=1916 calls=21.5038
profile physics: world step: mean=0.979817 worst=2.2398 at=1652 calls=1
```

(`tools/plaza_showcase.ae`, seed 3, 2,400 frames, 24 figures and a car
striking them, 2026-11-30 on an i7-13700K under other builds: the frame's
worst there is the tool's own report every 5 s, which it times as
`plaza: its report every 5 s`, and `plaza: the frame's simulation less its
measures and report` is the scene's own, 5.7 ms mean and 12.0 at worst.)

On Vulkan the frame's recording is split the same way, a phase a line:
`cpu: uploads` (what was edited sent), `lamps` (which cast, their clusters),
`models` (the levels, the morphs), `crowds`, `rays` (the instances, the poses,
the build), `shadows`, `light`, `gather` (the models the camera sees found, and
those that merge merged), `streams` (the merged draws' instances written),
`depth`, `opaque`, `transparent` and `post` (the screen's passes, the submission
and the present, which waits where the screen does). A view's are `cpu view:
<phase>`, as the device's stages are `gpu: <stage>` and `gpu view: <stage>`.
A view that costs the window's `uploads` and `rays` over again is one drawn
by `engine.view_render` where `engine.view_render_deferred` would do
(docs/rendering.md, "Views").

### Which systems missed their frame budgets?

Build `tools/plaza_showcase.ae`, then compare presentation modes on
the same vehicle strike.

```sh
./build.sh tools/plaza_showcase.ae
python3 scripts/plaza_budget.py ./build/plaza_showcase --pairs 3 --figures 24
```

Each pair runs the hidden Vulkan scene at 1280 by 720 for 2,400 fixed
steps. Pair order alternates. The report requires the requested mode,
resolution and matching state hashes at every step. A device that falls
back to FIFO cannot supply an immediate comparison. Percentiles are
the median of the per-run percentiles after 60 warmup frames.

Pass `--lod` to enable screen-size animation rates in both runs, or set
`AE3D_PLAZA_LOD=1` in a single tour. The example estimates a standing
walker's height on screen. Below 20% of the picture height it samples
the graph every second step, below 10% every fourth step. It restores
detail at 12% and 24% to avoid switching back and forth. The car's
approach, knockdowns and recovery request full rate. Each walker
finishes its current interpolation interval before switching.

For independent characters, `animator.set_independent_lod(a, true)`
lets the caller predict and restore their root transforms around a
batch of worker jobs. Only enable it when no other graph reads those
temporary transforms and no behaviour moves the object before its
animation turn. Parented characters keep the serial path at reduced
rates. Leave the option off for shared rigs.

Characters moved by their takes' root motion, such as people on their
way onto a slot, sitting down or getting up, are evaluated on the
workers too, in three parts: their graphs on the workers, their roots'
moves one after another on the calling thread, as a capsule goes through
the physics world, then feet, look and hands on the workers. The poses
are the same to the bit as on one thread (`tests/test_crew_pool.ae`,
which prints what a step costs with `AE3D_CREW=<people>`). One under a
parent keeps the serial path.

The final pose report counts requested rates in walker-steps, including
warmup. Protected steps are a subset of full rate. Movement and physics
still run every step, but the poses they see can change. Keep the camera
and LOD setting fixed for replay comparisons. The default remains full
rate, independent of the camera.

To inspect one run, set `AE3D_PROFILE=1` and `AE3D_PLAZA_BUDGETS=1`.
The sample thresholds allocate 10 ms to simulation and 6.67 ms to
drawing within a 60 Hz frame. The finer thresholds are diagnostic
targets for a 24-person run. Parent sections include their children,
and workers can run in parallel. Read each row separately.

`profiler.set_budget(id, ns)` tracks synchronous CPU work including
time blocked in API calls. At the end of each measured frame the
profiler sums the section's calls, counting one active frame if the
section ran. `budget_frames`, `missed_frames` and `excess_ns` expose
the denominator, number strictly over budget and accumulated overrun.
A different limit starts fresh for that section. Zero disables it.
`reset()` clears statistics and preserves limits. Delayed GPU timestamps
are reported separately.

### What happened on the slowest simulation frame?

Use a synchronous CPU section as the trigger. This example skips the first
60 frames and counts simulation frames that took more than 10 ms.

```sh
AE3D_PROFILE=1 AE3D_PROFILE_FROM=60 AE3D_PROFILE_PEAK='frame: simulation' \
  AE3D_PROFILE_BUDGET_US=10000 AE3D_PLAZA=1 AE3D_SCORE=0 AE3D_SEED=3 \
  AE3D_FIGURES=24 AE3D_TICK=60 AE3D_FRAMES=2400 ./build/plaza_showcase
```

The `peak watch=` line gives the frame number, budget in nanoseconds and
number of frames over budget. Each `peak` row gives the time in nanoseconds
and call count for that same frame. The first frame wins ties. A frame
number of zero means the watched section never ran during measurement.
Omit the budget to capture the peak without counting overruns.

Compare these rows with each section's independent `worst` in the regular
report. Nested sections and concurrent jobs overlap, so adding them can
double count time. GPU results arrive later and appear only if they match
the selected frame and have arrived before the report.

In code, call `profiler.watch_peak(id, budget_ns)` before measuring. Read
`peak_frame()`, `peak_ns(id)`, `peak_calls(id)` and `over_budget()` from
the profiler. Resetting the measurements keeps the watch and clears the
snapshot. Use `watch_peak(-1, 0)` to disable it.

### Was it timed on a slow core?

On a processor with fast and slow cores, Windows 11 moves a program whose
window is hidden or covered to the slow ones after a while with no keyboard or
mouse input. A frame timed there says nothing of the machine's speed. The
engine asks Windows for its full speed as it starts (`ae3d.power`, #1699);
`AE3D_POWER=system` leaves the choice to Windows. A program that starts no
engine calls `power.full_speed(true)` itself.

On such a processor the report says how many of the measured frames ended with
the main thread on a slow core, and `profiler.slow_frames()` reads it:

```
profile slow core: frames=0 of 1200
```

### What do the slowest frames have in common?

A 1 percent low is many frames, and each section's own `worst` falls in a
different one. `AE3D_PROFILE_WORST=n` keeps the `n` slowest frames whole
(up to 256), by the section `AE3D_PROFILE_PEAK` names or by the whole loop
where it names none, and says them slowest first (#1695):

```sh
AE3D_PROFILE=1 AE3D_PROFILE_WORST=20 ./build/plaza_showcase
```

Each frame begins with a `slow <rank> frame=<number>` line. Its sections
follow, those furthest over their own mean first, each with its time in
that frame, its mean, the difference and its calls. A section is named where
it took 50 microseconds or more, or where most frames do not run it at all.

Four sections time what most frames do not do, so a slow frame says whether
it was one of these: `vulkan: pipelines made`, `vulkan: memory made`,
`vulkan: ray structures made` and `vulkan: device waits` (the whole device
waited on, as when a target is resized).

In code, `profiler.keep_slowest(count)` keeps them, `slowest()` says how
many are kept, and `slowest_frame(rank)`, `slowest_ns(rank, id)` and
`slowest_calls(rank, id)` read them, rank 0 the slowest.

### Replaying Plaza

To measure how its people move over many layouts, run it with no window and no
GPU, each layout by its seed. It prints the same meters, and every step is the
same to the bit as with a window:

```sh
AE3D_NOWIN=1 AE3D_SEED=32 AE3D_TICK=60 AE3D_FRAMES=1200 ./build/plaza_showcase
```

96 layouts of 20 seconds take about 3 min 40 s on a desktop, four at a time.

To watch the Plaza street scene, run `AE3D_PLAZA=1 ./build/plaza_showcase`.
Press **F2** to move down to the kerb and follow the car as it crosses
the square. Press it again to return to the wide view. **F3** sweeps the
sun through the afternoon and holds it on the next press. **F1** toggles
foot targets and motion markers. To start at the kerb with changing light,
run

```sh
AE3D_PLAZA=1 AE3D_CURBSIDE=1 AE3D_SUN_SWEEP=1 ./build/plaza_showcase
```

The sweep spans 2.85 hours on either side of `AE3D_HOUR` (default 15.3).
The simulation uses a separate fixed view to place and remove the car.
`AE3D_WATCH` still takes priority over the street camera.

An interactive street tour skips the motion scorecard by default. Hidden
runs, frame limits, the lab scene and explicit score diagnostics such as
`AE3D_PROFILE=1` or `AE3D_STANCES=1` keep full readings. Set
`AE3D_SCORE=1` to collect every step or `AE3D_SCORE=0` to time the viewer
without collecting scores. Hashes, camera movement and foot markers still
work with scoring disabled.

Run `python3 scripts/bench_plaza.py before after --viewer --stances` with
two release executables. Add `--figures 100` to replay a larger crowd on
both builds. For seeds 1 through 3 it checks the full reports,
stances and state hashes, then replays the second executable with scoring
off and compares every hash again. The viewer time covers Plaza's fixed
update callback only. Use `profile frame: simulation` for the whole simulation.

The `animator: batch elapsed` span measures wall time on the calling thread
from dispatch through completion, including the join. The detailed graph,
foot placement and pose spans sum work across workers and may exceed elapsed
time. Do not add those spans to the batch total.

### Presentation and frame timing

The Meridian graphics panel and the options example save **Vulkan present**
as `video.present`. Default follows `AE3D_PRESENT` or FIFO. Choose a mode
to change it live. The frame cap remains independent.

In Meridian, press **F3** or start with `AE3D_FRAME_TRACE=1` for a graph
of the last 96 intervals between host updates. The newest is on the
right. The white line marks the configured cap's frame budget, or a
60 fps reference when uncapped. Amber bars exceed the budget. Bars stop
at twice the budget and the peak readout keeps the full value. A fixed
simulation tick does not change the clock used by the graph.

The GPU strip below it shows how the most recent completed Vulkan sample
splits between shadow, scene and post-processing. It can lag the host
graph. `engine.gpu_timing(e)` reads the same snapshot without waiting for
the GPU. Its `shadow_ms`, `scene_ms`, `post_ms` and `total_ms` fields are
zero before startup, when timestamps are unavailable and on OpenGL.
A zero total hides the strip. The host and GPU can work concurrently,
so adding their timings does not give frame latency.

The three rows below the strip rank the most expensive individual passes
in that sample. Each bar shows the pass's share of total GPU time. A
`lamps` row measures shadow faces, while `maps` measures cascades. Both
are already included in the shadow total.

To inspect every pass, iterate from zero to `engine.gpu_stage_count() - 1`.
Use `engine.gpu_stage_name(i)` for the profiler label and
`engine.gpu_stage_ms(e, i)` for the completed device time. These indices
exclude the three parent totals. An invalid index returns an empty name
and zero milliseconds. Match stages by name across engine versions.

| [Vulkan mode](https://docs.vulkan.org/refpages/latest/refpages/source/VkPresentModeKHR.html) | Display behaviour |
|---|---|
| FIFO | Queue frames in order for refresh. Always supported. |
| Mailbox | Replace a pending frame with a newer one before refresh. Frames can be dropped. |
| Immediate | Allow an update between refreshes. Tearing is possible. |

Use `engine.set_present(e, mode)` with 0, 1 or 2 respectively.
`engine.requested_present(e)` keeps that preference.
`engine.active_present(e)` reports what the Vulkan surface accepted,
or -1 before startup and on OpenGL. A live change takes effect when the
swapchain is rebuilt. If an option is unavailable, the display stays on
FIFO and the engine uses FIFO pacing. The Meridian readout shows the
active mode.

For a frame budget across simulation, rendering and the frame cap, use
`AE3D_PROFILE_PEAK="frame: loop"`. It times the host loop from the start
of the cap wait through event processing and performance accounting.
This is CPU elapsed time. Actual display latency requires a separate
measurement. Redrawing a held agent frame does not advance the profile.

The `percentiles` line gives nearest-rank p50, p95 and p99 in nanoseconds
for the latest 4,096 measured frames containing the watched section.
Multiple calls in one frame are summed first. `profiler.watch_samples()`
reports the window size and `profiler.percentile_ns(95)` reads the 95th
percentile. The peak and over-budget count span the whole watch. A new
watch or profiler reset clears the window.

### Finding a slow Vulkan frame

Set `AE3D_PROFILE=1`, `AE3D_PROFILE_PEAK="frame: drawing"` and
`AE3D_PROFILE_BUDGET_US=16667` to see the CPU spans on the slowest
draw and the number of draws over a 60 Hz budget. Compare the values
under `peak` for that same frame. Section maxima can come from different
frames.

| Host section | Interval |
|---|---|
| `vulkan: fence wait` | Waiting for a frame slot or for a read of a submitted frame. Once a frame of the window's, however many views are drawn before it, up to two: a view waits for what the window's frame would have |
| `vulkan: acquire` | Obtaining a swapchain image |
| `vulkan: record` | From resetting the command buffer through finishing its recording |
| `vulkan: submit` | Submitting commands to the graphics queue |
| `vulkan: present` | Time inside the [presentation call](https://docs.vulkan.org/refpages/latest/refpages/source/vkQueuePresentKHR.html), which can block |

Offscreen draws have no acquire or present. Multiple views can submit
more than once in one frame. These spans do not cover every CPU operation
and may nest. GPU timestamps describe device work that can overlap CPU
work, so adding them to the host times would double-count elapsed time.

The engine times each behaviour's phases by name (`character: fixed
update`, `physics: pose`), the frame's simulation and its drawing (the
backend's frame, the device's wait in it), and its systems mark their
own parts: the physics step and the ragdolls driven and read back, the
characters' steering, mover and get-up planning by stage, and the
animator's graph, feet and look calculations. Each animation worker
records the CPU time and call count for each section. The calling thread
combines those totals after the workers finish. The sum across workers
can exceed the elapsed time for the batch. Read the enclosing Animator
update for elapsed time and the individual sections for where the work
went. Nested sections contribute to both their own and their parent's
totals.

On Vulkan the device's stages are sections too, one line each beside the
CPU's (#1275): `profile gpu: <stage>: mean=... worst=... at=... calls=1`
for each stage AE3D_PERF names, from the frame's timestamps. The device
finishes a frame a frame or two after the CPU recorded it; its stages are
counted at the frame it was recorded in, so `at=` is the same frame
number as the CPU sections', and a worst frame is told apart as the CPU's
or the device's. Where the device keeps no time (`timestamps_usable`), or
the profiler is off, nothing is added and nothing is read.

```
profile gpu: fog: mean=0.226198 worst=0.268584 at=4 calls=1
```

(`test_vk_stages`' fogged ground, 12 frames at 640x360 on an M1 Pro.)

A system adds its own with `profiler.section(name)` once, then
`t = profiler.now()` and `t = profiler.add(id, t)` round what it times.
Off, `now` and `add` cost a branch on a global and read no clock.

`scripts/perf.sh [scene ...]` runs each scene hidden on Vulkan for
`AE3D_PERF_FRAMES` frames (240) `AE3D_PERF_RUNS` times (3) and keeps the
run with the highest frame rate: on a machine where anything else is using
the GPU, the other runs measured that too. The script rejects failed runs,
a fallback renderer or a frame count different from
`AE3D_PERF_FRAMES - AE3D_PERF_FROM`. It prints the table below.

## Where the frames are (2026-09-18, RTX 4070 Ti, 1280x800, 4x MSAA, Vulkan)

| scene | fps | gpu ms | sky | opaque | occlusion | transparent | shadow | post | cpu ms | draws |
|---|---|---|---|---|---|---|---|---|---|---|
| spinning_cube | 144 | 0.02 | 0.00 | 0.01 | 0.01 | 0.00 | 0.01 | 0.00 | 0.11 | 2 |
| models | 144 | 0.11 | 0.00 | 0.09 | 0.01 | 0.00 | 0.03 | 0.00 | 0.10 | 8 |
| lights | 144 | 0.07 | 0.00 | 0.04 | 0.01 | 0.00 | 0.02 | 0.01 | 0.11 | 9 |
| caustics | 144 | 0.86 | 0.01 | 0.31 | 0.06 | 0.47 | 0.04 | 0.00 | 0.16 | 275 |
| sand | 74 | 6.26 | 0.63 | 2.79 | 0.09 | 0.02 | 0.07 | 0.00 | 3.43 | 15 |
| smooth_terrain | 139 | 2.98 | 2.22 | 0.34 | 0.12 | 0.23 | 0.05 | 0.02 | 0.09 | 6 |
| voxel_world | 144 | 1.44 | 0.89 | 0.24 | 0.08 | 0.16 | 0.12 | 0.00 | 0.09 | 6 |
| zombie_city | 137 | 3.23 | 0.02 | 2.75 | 0.08 | 0.02 | 0.08 | 0.01 | 0.75 | 1192 |
| zombie_street | 144 | 0.33 | 0.01 | 0.28 | 0.01 | 0.00 | 0.07 | 0.23 | 0.20 | 338 |

Before the clouds were baked into textures (the previous entry, the same
day), the sky stage of `smooth_terrain` was 6.68 ms and the scene ran at
86 fps; `voxel_world` 5.67 ms at 87; `sand` 5.73 ms at 63.

Hidden windows are not presented, so the rate is the engine's and not the
display's; the machine was also running a game on the same GPU, which is
why the best of the runs is kept and why the numbers are a floor for a
quiet machine rather than a ceiling.

What the table says: the scenes under a sky are bounded by the hidden
window's 144 Hz clock now, not by the clouds. The sky stage -- the sky
itself and the clouds marched over it, a fetch a sample from the baked
weather and shape textures -- is a millisecond and a half to two in
`smooth_terrain` and under one in `voxel_world`, where it was five to
seven. The sand's opaque stage is a million grains at eight triangles each
and its CPU time is the simulation; the city's shadow pass is its buildings
and its crowd into the shadow map. Those two are where the frame is now.

The crowd's depth-only passes were its cost. At `AE3D_CROWD=2000` the
shadow pass and the camera-depth prepass were 10 ms each and the opaque
draws 13, because the near tier's 26,636-triangle figure went through all
three; a shadow reads a figure's silhouette, not its face, so the near
tier now casts from the far tier's 168-triangle stand-in
(`model_set_depth_proxy`): 2,000 figures 30 to 68 fps, 20,000 at
`AE3D_NEAR=28` 54 to 91, and the 400 of the default scene lose their 2.2
ms shadow pass. On OpenGL, where a vertex array binds a mesh to its
instance stream, the model keeps a second array over the proxy's mesh and
its own stream, made the first time the shadow pass needs it.

The camera-depth prepass itself is gone on Vulkan. It drew every visible
triangle a second time so the occlusion, the reflection and the water had
a depth to read, and it could only be given the proxy -- whose silhouette,
a few pixels out from the mesh's, put the figure behind into the occlusion
of the figure in front. The depth those read is the frame's own now,
resolved after the opaque draws (the nearest of the samples a pixel, in a
full-screen pass between the two halves the scene pass is drawn in), the
way OpenGL has blitted its depth all along: 20,000 at `AE3D_NEAR=28` 100
to 120 fps, 1,193 draws to 419, the `camdepth` stage 4.8 ms to nothing. A
change to the engine that adds a depth-only draw is a change the stage
table shows.

Past the far tier the horde is pictures. `model_set_impostor` draws a
crowd model's instances as upright quads showing, from an atlas
`tools/bake_impostor` made of the figure, the cell for the angle the
camera sees the figure from and the frame of its walk -- two triangles a
figure, lit by the scene's lights through the figure's baked albedo and
normals, so the mesh and the picture beside it match under the same lamp.
`zombie_city` swaps at `AE3D_IMPOSTOR` metres (80). With the near band
small (`AE3D_NEAR=3`, props off, separation every fourth frame), so the
figures are the cost and not the road's density:

| crowd | pictures | fps | scene ms | shadow ms |
|---|---|---|---|---|
| 100,000 | off | 95 | 6.2 | 3.9 |
| 100,000 | past 80 m | 138 | 2.1 | 0.6 |
| 500,000 | off | 21 | 28.8 | 19.1 |
| 500,000 | past 80 m | 35 | 8.0 | 2.7 |

A wood is the same case without the walk: `tools/bake_far` bakes a tree, a
rock or any still model from every side and `ae3d.impostor` draws the copies
past the distance where the picture's error is a pixel as sheets of 72
triangles, 6.3 MB a kind
([rendering.md](rendering.md#impostors-of-still-models)).
`benchmarks/bench_far_scenery` prints what a wood along a road costs with
them, without them and with nothing past there.

(The crowd's table was measured before the job pool below; with it, half a million are 79 fps.)

At half a million the device draws its frame in 11 ms. What was left
was the simulation: 25 ms of one thread stepping half a million figures
(`update_ms`, and `zombie_city[perf] sim` names the passes -- the
heading 2.1, the shove 2.3, the step 8.6, the sort 4.3, the matrices and
the upload 10.0). Every one of those passes is the same few lines on every
figure with nothing shared but the arrays, so they run over the engine's
job pool now (`ae3d.jobs`, aephysics's scheduler: a worker for every
hardware thread but the main one, `jobs.parallel_for` handing runs of a
few thousand figures to the workers and the caller alike; `AE3D_JOBS=n`
sets the thread count, 1 is the main thread alone) and the sort goes into its three tiers in one
pass instead of a pass and a pass over the far tier's output. On a
24-thread machine:

| crowd | threads | fps | update ms | heading | shove | step | sort | upload |
|---|---|---|---|---|---|---|---|---|
| 500,000 | 1 | 36 | 24.4 | 2.2 | 2.3 | 8.8 | 4.5 | 6.9 |
| 500,000 | 4 | 69 | 12.0 | 0.6 | 1.7 | 2.2 | 3.2 | 4.4 |
| 500,000 | 24 | 79 | 8.0 | 0.4 | 1.7 | 1.0 | 2.8 | 2.3 |

What did not scale was what is bound by memory rather than arithmetic:
the sort and the upload wrote each figure's eight doubles, its sixty-four
bytes of matrix and its eighty bytes of instance stream every frame, a
hundred-odd megabytes. (The "sort" column above also counted the
teleport audit, a scan of every figure against its last position; on its
own the sort was 1.5 ms, and the audit is native over the pool now, 0.4.)

So on Vulkan the sort is the device's (`crowd.device_crowd_new`; see
docs/rendering.md, "The crowd sorted on the device"): the CPU converts the
figures' state to thirty-two bytes each into a buffer in the device's
memory, and a compute pass picks the tiers, builds the matrices, packs the
streams and counts the draws, which are indirect. Same machine, same
scene (`AE3D_CROWD=500000 AE3D_NEAR=3 AE3D_NOPROPS=1 AE3D_SEPN=4`):

| crowd | sort | fps | update ms | cpu ms | sort + upload ms | gpu shadow ms | gpu scene ms |
|---|---|---|---|---|---|---|---|
| 500,000 | CPU, 24 threads | 75 | 7.4 | 3.3 | 1.6 + 2.5 | 3.4 | 9.2 |
| 500,000 | device | 78 | 3.4 | 2.6 | 0 + 0 | 2.9 | 9.9 |

The device row was 90 fps when first measured, and that number was wrong:
the sort held one index count per tier, the last part bound, so the near
body drew with its clothes' count -- 11,184 of its 79,908 indices, a
seventh of the figure. Each part has its own indirect command now (the
counts copied from the sort's), the body draws whole, and the row is
re-measured; the CPU sort always drew each part with its own count.

The state buffer's memory matters: read by the sort from system memory
over the bus, sixteen megabytes a frame cost the device 1.7 ms -- more
than the sort -- and the frame rate fell below the CPU sort's. In the
device's own host-visible memory (the BAR; the engine falls back to
system memory where there is none) the sort is under 0.2 ms and the
frame is the draw's. What is left on the CPU at half a million is the
simulation itself -- the shove 1.7 ms, the step 0.8, the heading 0.3 --
and the conversion, about a millisecond; the shove's grid is still built
on one thread.

### The crowd in the rays

The rows above are the map path. Since the city's lamps (commit
efda433) `zombie_city` runs with the rays on where the device traces, and
the same scene measured 12 fps with 84 ms of device time (#401): the
crowd's figures within the shadow distance -- 48 m, which on a street of
half a million is 39,000 of them -- were instances in every frame's
structure and surfaces every shadow, lamp and occlusion ray was tested
against, and every pixel of the quarter of a million impostors past them
traced its rays too, each under the others. Two things now:

- the rays take a crowd's nearest figures up to a budget
  (`engine.set_ray_budget`, 2048 unless set): the reach follows the
  crowd's density frame by frame -- 5.5 m at half a million, the whole
  48 m at twenty thousand -- instead of a fixed distance that takes 40
  figures one day and 40,000 the next;
- a pixel past the shadow distance is not traced at all (`rayReach`), as
  the shadow map covers nothing past it either.

Same scene (`AE3D_NEAR=3 AE3D_NOPROPS=1 AE3D_SEPN=4`, 1280x720, the
4070 Ti):

| crowd | rays | fps before | fps | gpu scene ms before | gpu scene ms |
|---|---|---|---|---|---|
| 500,000 | on | 12 | 35 | 83.9 | 28.4 |
| 100,000 | on | 70 | 103 | 14.0 | 9.4 |
| 20,000 | on | 143 | 144 | 4.0 | 3.6 |
| 500,000 | off | 61 | 61 | 13.4 | 13.5 |

What the rays still cost at half a million is the tracing itself: inside
48 m the street is figures from kerb to kerb, and every pixel there takes
its sun ray, its lamps' and four occlusion rays. `AE3D_RAYS=0` is the map
path's 61 fps; the device time of that path grew from the 9.9 ms above to
13.4 ms with the city's lamps and wet road.

The table found a stall as well: `lights` spent 6.9 ms of CPU a frame, at
nine draws, because a batched model that moves had its instance buffer
freed and re-uploaded every frame, and freeing a buffer the device may
still be reading waits for the whole device. The batch writes its ring
now, like a model's own stream, and the scene's CPU time is a tenth of a
millisecond. A number in the CPU column that is not near zero is that
kind of thing: the engine's CPU work in a frame is small, so what shows
up there is a wait.

Models are put in their merged draws by a table keyed on their mesh (#1648):
a model's material is compared only with the draws of its own mesh, not with
every draw made so far. The camera's gather, each view's, the shadows' and the
lamps' all use it. 2,880 cubes in 720 groups, with shadows, 192 by 144: a frame's
render call takes 1.36 ms against 2.65 ms by the walk (RTX 4070 Ti,
i7-13700K, the median of 300 frames in three rounds), the same 960 draws and
the same picture.

Copies that differ only in how much they glow share a draw too, on Vulkan
(#1727). Each copy's light (`core.model_set_emissive`) goes with its matrix,
so brake discs at their own temperatures or a street's windows are one draw,
and a glow that changes every frame costs a write of the group's stream. 24
discs, each at its own strength: 9 draws a frame, the same as 24 alike, and
32 before. An emissive map is still shared by the group.

Each camera keeps its own merged draws (#1653). A mirror or a second view
sees other members of a group than the window does, and with one set of
draws every group's stream was written again for each camera, each frame.
The depth prepass sets only what depth reads: a solid surface's material and
maps are left to the lit pass, and merged still copies in a row share one
uniform block. 2,880 spheres in 720 groups with a 1246 by 270 view looking
another way: the prepass records in 0.72 to 0.76 ms for the window (0.84 to
0.89) and 0.64 to 0.67 ms for the view (0.75 to 0.78), RTX 4070 Ti,
i7-13700K, the first two of three rounds. Other work ran on the machine in
the third, which was slower for both.

A copy that moves keeps its own motion in a merged draw (#1764). When a member
has moved since the last frame, every member's last matrix goes with the draw,
so the temporal pass follows each one; a group that stands still sends nothing
more.

What the renderer outgrows does not stop it. The rays' records, their structure
and its scratch go behind the frames in flight when a larger one takes their
place (#1765), and mesh uploads share a 16 MB staging chunk kept from batch to
batch (#1766). `vkdevice.idle_waits()` counts the waits for the whole device and
`vkmesh.chunks_made()` the staging chunks: neither should rise in play.

### Meshes a program writes every frame

A cloth, a softened solid or a lake moves its vertices
(`core.mesh_set_position`) and keeps its triangles. On Vulkan each edit made
the whole mesh anew: three to five allocations, the indices sent again, a
structure for the rays built from nothing, and as many buffers waiting to be
freed (#2018). The first edit still does, on the mesh's own buffers, since many
models may share the ones it had and most edits are made once. From the second
on, the vertices go over the ones the mesh has:

- one staged copy, no memory taken, no index sent. The staging goes round up to
  three 16 MB chunks, the second and third made only when a mesh is written
  faster than the device reads the first;
- the copy waits on the device for the frames before it to have read the
  vertices. The upload batch ends in a barrier over everything, which the
  next frame waits at whatever was uploaded, so this adds no wait of its own:
  the mesh has one vertex buffer and not one a frame in flight, and stays at
  the address the rays' records name;
- the structure for the rays is **updated** in place, and built from nothing
  every seventeenth change, each mesh at its own turn, as the skinned figures'
  are: an update keeps the tree of the shape it was built in, which loosens as
  the shape leaves it.

What may be updated is the Vulkan specification's to say ("Acceleration
Structure Update Rules" in its chapter on acceleration structures). The
structure has to be built with `ALLOW_UPDATE` (VUID 03667 of
`vkCmdBuildAccelerationStructuresKHR`), so the second edit makes another one
than the upload did. After that only positions may differ: the same number of
triangles (03769) between the same indices (03768), in the same formats. A
position whose x is not a number makes a triangle inactive, and an update may
not take one out or bring one back (03663, 03664): both are built from nothing.
Source and destination may be one structure (03668), which is what in place is.

A mesh **made anew** every frame, a liquid's surface or a sheet that tears
(`geometry.mesh_clear`, then vertices and triangles pushed), has another size
each time (#2021). While it fits the room its buffers have, its vertices, its
second stream and its triangles go over what is there. Where it does not, it is
uploaded with room for twice what it had, so a surface that grows asks for
memory a handful of times in its life, and one that shrinks never. Its structure
is built from nothing in the place it has, which the specification allows for
any build of no more vertices and triangles than the sizes were asked for
(`vkGetAccelerationStructureBuildSizesKHR`). It may be empty for a while, or
from the start: it was drawn no more after that.

Several models may draw **one mesh** (`core.model_share_mesh`), and an edit of
it is all of theirs: written once, drawn by each (#2024). A renderer asks by
the number a mesh has (`geometry.mesh_version`, another after any change),
which every model keeps of what it took. On OpenGL each of the models still
sends it to buffers of its own.

On Vulkan such models are **one draw** wherever models on a mesh that nobody
writes would be: in the scene, its depth and every shadow pass (#2031). Their
vertices' places of last frame go once with the draw and each member's own
matrix beside them, so each has its own motion vector. Two models that were
given separate meshes, edited in one frame to the same vertices, share a buffer
and stay two draws in that frame: they did not come from the same places.

A structure for the rays is brought up to date only in a frame that **traces**
(#2030). Behind a menu, or with the rays switched off, the vertices are written
and their structure waits. The first frame that traces again records one update
that takes in all of it, or a build from nothing where 17 changes or more had
gathered.

A morph and a skeleton's figure go the old way, whole. `vkmesh.writes()`,
`vkrays.mesh_refits()` and `vkrays.mesh_builds()` count, `vkhost.placements()`
counts every buffer and image made, and `tests/test_written_mesh` holds them
and the picture.

### Device memory comes in blocks

Asking a Vulkan driver for memory is slow, and a device allows only so many
allocations at once (`maxMemoryAllocationCount`, 4096 on many). Each buffer
and image had one of its own, so 50 meshes that came into view in one frame
were over a hundred calls (#2198). Now `ae3d.vkmemory` asks for blocks, 64 MB of
the device's own memory or 32 MB of what the processor writes, and
`ae3d.ranges` finds each buffer and image a place inside one.

- **What lies together.** One memory type a block, and buffers and images in
  blocks apart, so `bufferImageGranularity` never comes into it. On a device
  that traces rays a block of buffers is one device addresses can be had in.
- **What has an allocation of its own.** What the driver asks it for
  (`VkMemoryDedicatedRequirements`), what is over half a block, and an image
  whose memory is named to another library, as DLSS's are. A heap of 1 GB or
  less gets blocks an eighth of its size.
- **When the memory is full** a block is tried at a half, a quarter and an
  eighth, then the piece alone, then the next kind of memory that will do.
  Before giving up, all that is ready to go is freed, the empty blocks with it.
- **Mapped once.** A block the processor writes is mapped whole the first time
  and stays so.
- **Given back.** A block empty for 10 s goes back to the driver, one a frame.

`vkhost.allocations()` counts what the driver was asked for since the start,
`vkhost.allocations_held()` what is held now, `vkhost.placements()` every buffer
and image made, `vkhost.pieces()` those alive, and `vkhost.held_bytes()` and
`vkhost.used_bytes()` say how much of what is held is in use.
`tests/test_device_memory` holds all of it, the arithmetic with no device.

### Still things cost a frame nothing to record

Paddock's circuit is mostly things that never move: about 3,900 decals
(the racing line's rubber, marbles, posters, stones, cracks) and
instanced armco posts, tyre walls, trees and crowds. Each frame the
renderer wrote all of them again. `decals.pack` wrote every decal's record
and found its pictures by name, a walk of the set's pictures comparing
strings (#1641). `build_ray_scene` wrote every instance's record for the
rays' top level structure, moved or not (#1642). Now:

- a decal's record is written when it is added, moved down by a removal,
  or changed by one of its setters, and its picture layers are found
  once;
- each frame slot of the rays' instance buffer keeps what its last frame
  wrote. A model's records are written again only when the key of its
  call differs: where they start, how many, the structure, mask and
  record, the model, and the frame its copies were last sent in
  (`instances_changed`). This is how UE5's GPU scene writes only the
  primitives marked dirty. A change not yet sent always writes.
  `add_one` stopped allocating a matrix per model per frame.

Paddock's repros (on #1641 and #1642, `repro/decal_pack_every_frame.ae` and
`repro/ray_instances_every_frame.ae`), the frame's recording on the CPU (`profile vulkan: record`,
mean over frames 100 to 400), RTX 4070 Ti, 1280x720:

| scene | before ms | after ms |
|---|---|---|
| empty | 0.29 to 0.35 | 0.34 to 0.36 |
| 4,000 still decals, 1 picture | 0.97 | 0.92 |
| 4,000 still decals, 60 pictures | 5.80 | 0.98 |
| 40,000 still instances, shadows by ray | 1.23 | 0.34 |
| 40,000 still instances, shadows by map | 1.00 | 0.35 |

What remains for the decals is the cells' lists (`lightgrid.build_records`).
They follow the camera and are built every frame, like the lamps'.

### Streams that grow, and buffers let go of

Two waits of the same kind were left. Both drained the whole device with
`vkDeviceWaitIdle`:

- **A ring outgrown.** An instance stream's ring of per-frame buffers was
  remade exactly the size asked at every new most. An emitter one particle
  fuller each frame remade it every frame.
- **A mesh freed.** `mesh_free` waited for the device before destroying the
  buffers, because the frames in flight might be drawing them.

Now a ring at least doubles when it grows. Whatever a ring outgrew, and the
buffers of a freed mesh, are retired (`ae3d.vkmesh`): each is stamped with
the number of frames begun, and destroyed once `FRAMES` more have begun.
A frame's start waits for the fence of the frame `FRAMES` before it, so by
then no frame can be reading the buffer. A mesh's ray-tracing
structure, and a traced figure's, go the same way.

`benchmarks/bench_streams.ae`, M1 Pro, Vulkan, 640x360 offscreen: 200
streams each one instance fuller a frame up to 120 (a ground mist of small
emitters).

| | before | after |
|---|---|---|
| growing, ms a frame | 20.3â€“20.6 | 3.10â€“3.13 |
| moving, not growing, ms a frame | 4.84â€“5.06 | 4.82â€“4.86 |

`test_vk_rings` holds it:
- a stream creeping from 1 to 256 instances remakes its ring 9 times, where
  it remade it 255;
- every frame draws its newest instance;
- what was retired is gone frames later, from a ring and from a stream
  let go of.

What is let go of together is not freed together (#1778). When each buffer
and ray structure had a device allocation of its own, freeing one took a
driver 0.11 to 0.2 ms (RTX 4070 Ti, Windows). Most now give back a piece of a
block ([below](#device-memory-comes-in-blocks)), and what is large still has
its own. A frame gives 1 ms to it
(`vkhost.FREE_NS`), the oldest first, and always frees at least four, or a
64th of those waiting. An allocation that finds the memory full frees all
that is ready and is tried again. The worst frame after so many meshes were
let go of at once:

| | all in one frame | a frame's share |
|---|---|---|
| 67 meshes and a 2048 picture, ms | 23.6 to 41.5 | 1.4 to 1.6 |
| 200 meshes and a 2048 picture, ms | 79.2 to 92.0 | 3.9 to 6.4 |

The table was measured before memory came in blocks.

A mesh that will be drawn again is better kept: `engine.mesh_keep`.

Textures go the same way (#1761): a texture let go, and the picture a HUD's
page or glyph atlas replaces, wait for the frames in flight and the upload
batch (`vkhost.image_retire`), not for the device. The HUD has a descriptor
set for each frame slot, so naming a new picture waits for nothing either.
In Paddock (2560x1440, 24 cars) the frame in which the followed driver
changes went from a median of 92 and 104 ms to 47 and 55 ms, two runs of 9
changes each way. `vkdevice.idle_waits()` counts the waits still made; a
frame's own targets, the sky's tables and a canvas still make one on a
resize or a rebuild. `test_texture_release` and `test_overlay` hold it.

### A model given another mesh

A program that keeps its own levels of detail gives a model another mesh with
`core.model_share_mesh`. On Vulkan that is a change of handles (#1767): the
model keeps its place, its materials and its textures, and nothing is sent for
a mesh the device already holds.

A mesh leaves the device with the last model that draws it. Hold the levels
nothing draws yet, so that the change uploads nothing:

```aether
held = engine.mesh_keep(e, core.model_mesh(level))   // once, as the level is loaded
...
core.model_share_mesh(part, level)                   // the change: no upload, no wait
...
engine.mesh_free(e, held)                            // before the mesh is destroyed
```

`engine.mesh_keep` may be called before `engine.run`: the mesh is sent as the
renderer comes up. A handle is 0 only when nothing is held.

It costs the mesh's memory and that of its structure for the rays. An instanced
model, a morphed one and one with levels of its own
(`core.model_add_instance_lod`) are still taken out and added again.
`test_mesh_swap` holds it.

## Loading: the OBJ parse cache

A text parse of an OBJ is fast for text (#396); not doing it again is faster (#411). After a parse, `ae3d.loader` keeps what it made -- the vertices and indices as they will be drawn, each group's index range and material name, the model's material name and the mtllib lines -- in a file of its own under `build/cache/meshes/`, headed by the source's absolute path, size and modification time. The next load of an unchanged source reads that file, copies the geometry in one go, and parses only the MTLs (they are small), binding their materials by name as the parse would have.

- **Where.** `AE3D_MESH_CACHE` names the directory; without it the cache is `build/cache/meshes` when the program runs where there is a `build/` directory, and off otherwise. `AE3D_MESH_CACHE=off` turns it off.
- **When it is written.** Not during the load: the files are queued, and handed to one worker (`std.worker`) when a scene has loaded and at the end of every frame (`loader.cache_flush()`). A few hundred small files written beside the parse cost it half again its time on Windows.
- **What is never cached.** A skinned or baked load (its weights and occlusion are written per position, which only a parse can place), and a source modified within the two seconds before its parse began: modification times are to the second, so a write in that second could otherwise be read stale.
- **What decides a hit.** The path, size and time in the file against the source's now. The directory is listed once, so a source without a cache file costs no disk probe (a missed probe is 40 Âµs on Windows).

The street's 305 OBJs (`resources/blender/zombie_street`, 7.6 MB of text), loaded one after another, on Windows:

| | ms |
|---|---|
| text parse, cache off | 115-125 |
| first load, cache written after | 121 |
| from the cache | 47 (stat 10, read 15, MTLs 17) |

The meshes read from the cache are the parse to the byte: vertices, indices, groups and materials (`tests/test_obj_cache.ae`, and the street compared the same way).
