# Testing and verification

How the engine is held to what it claims: a suite a subject, each a
program that prints its own verdict; benchmarks with no window; a critique
that judges a scene by number; a frame budget that fails on one extra
triangle; and a way of looking at a scene that does not trust one still.

## Local ray-query gate

Set `AE3D_VK_VALIDATION=1` to request the Khronos validation layer on
AE3D's Vulkan instance. A missing layer fails instance creation. The
validation scripts check the loader log for the layer's actual insertion.
Leave the variable unset for ordinary rendering.

Set `AE3D_MEMORY_FILL=1` to have each buffer and image laid over bytes of
0xCD, where the processor can reach its memory (all of it on a software
device, the streams and staging on a card). A piece of a block has what was
there before it, not zeros, and this finds what reads before it writes.

With a Khronos validation layer installed, set `AE3D_VALIDATE_SYNC=1`
to include the GPU-sorted crowd in `zombie_city`. The gate checks that
ray shadows and the device sort ran. The full scene log is in
`build/ray-gate/zombie_city.log`. Standalone `scripts/validate.sh` runs
save one log per scene in `build/validation` by default.

Run `bash scripts/test_ray_gpu.sh` on a workstation with a ray-query Vulkan
device, an OpenGL context and a window. It builds each suite once and keeps
the logs under `build/ray-gate`. The GI and ray shadow suites require ray
queries. Environment lighting, scene controls, picking, crowd picking,
quality, backend parity, anisotropy, local reflections, Vulkan stage
timings, world text, overlays, FXAA, camera playback, cluster culling,
the depth prepass and HDR also run with `AE3D_NO_RAYS=1`. A skipped
check fails this gate. The HDR test requires both backends, including
a bloom sample outside the emitting surface.

Use `AE3D_GPU_BUILD_JOBS=4 bash scripts/test_ray_gpu.sh` to compile up to
four suites concurrently. The default is one. Choose between one and eight
to suit available memory. Rendering stays in order, with one executable
using the GPU at a time. A failed build stops the run before its executable
can start, even if an older binary exists. The exit handler waits for any
outstanding compilers.

FXAA, camera playback and the depth comparison hold indirect light at
`GI_SKY`. This keeps the probe update schedule from changing the result
between two views of the same scene. The separate GI suite moves a red
lamp across a sealed room and reads indirect light at the far wall after
the lamp leaves. The reflection suite tracks the same 400 points on a
mirror as the reflected wall leaves the camera's field of view.

The parity suite compares normal maps and material bindings with trilinear
filtering on both backends. The anisotropy suite measures detail retained
at 16x versus 1x and compares the two backends. Local reflections run at
the default 128, at 64 and 256, and at an unsupported 512 to verify the
fallback. Each run checks the dimensions of all six capture faces.

## Time spent waiting for macOS

Run `python3 scripts/mac_queue.py RUN_ID` with an authenticated GitHub CLI.
Supply multiple numeric run IDs to compare branches or retries. The report
uses job creation, start and finish times. Wait includes workflow concurrency
and runner allocation. A job without a runner or steps has no execution
time, even if GitHub filled in a start timestamp. The report only calls out
a failure to acquire a hosted runner when the check annotation confirms it.
A failed-only retry can reuse successful jobs from an earlier attempt.

Add `--summary` to compare the Mac jobs' elapsed time with a replay in
which each job starts at creation and runs for its observed duration.
This estimates the queue delay on the last Mac finish. Summing the waits
would double count overlap. Only successful attempts are summarised and
reused jobs are excluded. The estimate covers the Mac jobs alone. It
cannot predict how long the entire workflow would take on other runners.

## Vulkan validation assignments

Use `AE3D_CI_TIER=suites AE3D_CI_SHARD=1/6 bash ci.sh --list-validation`
to see which tests run again under the Khronos layer on the second Linux
worker. Each rerun follows its executable. The workload test compares
the combined assignments with an unsharded run and checks that each
worker builds everything on its validation list.

## Memory a suite does not own

On Linux, two suites that pass are read again in part under valgrind: a
start, a walk and a stop on a kerb (`test_feet_edges`, `AE3D_EDGES_ONLY=30`)
and a figure's state laid into a second engine (`test_knockdowns`,
`AE3D_KNOCK_BATCH=3`). A read or write outside a block, or in one already
freed, fails the suite and is printed with its stack. The log gives each
one's seconds. `memory_env` in `ci.sh` names the parts; add one where a
system hands pointers over by hand. Without valgrind it says so and passes.

## Build and benchmark costs

The CI build report groups source builds by the reason they skipped the
shared library. `dependency` covers suites importing physics or contrib
directly. `script` covers dynamically loaded code. `optimised` preserves
whole-program timing requirements. `library-fallback` identifies individual
consumers that failed to build against it, each named with the compiler's
first error. Past ten of them (`AE3D_CI_FALLBACK_MOST`) the leg fails: the
library is broken for its consumers, and building every suite from source
would only run into the time limit.
`library-unavailable` means the library itself failed to build.
`standalone` includes builds outside the library pool. These are totals
across workers, so they can exceed elapsed time. Benchmark execution has
its own slowest-three report.

On the headless macOS workers the test runner scans for completed builds
in queue order. A later suite can run while an earlier target compiles.
One foreground process runs tests. Suites that time their work or require
an optimized build wait for the pool to drain. A missing build status
still fails its suite when the workers finish.

Aether 0.993 left tuple results out of compiled packages
([Aether #4100](https://github.com/aether-lang-dev/aether/issues/4100)),
fixed in 0.1005. `ikrig.sole_points(feet, rig, worlds, side)` gives a
ground-space heel, pad and toe in one value; the `ikrig.feet_soles` tuple
gives the same three in source builds and, from Aether 0.1005 on, in
compiled packages.

## Night Line reflection costs

Run on a Vulkan device with ray queries, GPU timestamps and immediate
presentation. Build the release executable once. Run from the repository
root with the window size supported by your desktop.

```bash
./build.sh examples/night_line.ae
python3 scripts/bench_night.py build/night_line --width 1600 --runs 3
```

The script runs the same 60 Hz camera rail with local reflections off,
screen-space reflections forced, and automatic ray selection. It keeps ray
queries available for lighting in every mode. Each run discards the first
ten frames and measures the next 1,200 by default. The order rotates to
spread warm-up costs across modes. The final rows give column medians.

To measure the probe budget with ray reflections held on, run

```sh
python3 scripts/bench_night.py build/night_line --width 1920 --runs 4 --gi-intervals 1 4 8 16
```

The default simulation rate is 60 Hz. For a 20-second sample of the
moving train at 30 Hz, add `--tick 30 --frames 610`.

The benchmark checks the interval reported by Vulkan and requires an
active grid. The ray count describes the final grid at its steady update
rate. Frame timings average the measured frames.

The benchmark rejects clipped window sizes, FIFO fallback, missing GPU
timing, a different frame count or unexpected reflection settings.
`AE3D_PERF=1` reports enabled frames for each reflection path. These
counters measure settings. They do not count individual ray hits.

## Sky coverage comparison

Build `examples/smooth_terrain.ae` once. With the camera fixed, switch
cloud coverage between 38 and 0 at each of the two views. Use the same
frame count and time step on each backend.

```bash
for api in vulkan opengl; do
    for aim in 850 -450; do
        for clouds in 38 0; do
            echo "$api aim=$aim clouds=$clouds"
            AE3D_API=$api AE3D_AIMY=$aim AE3D_CLOUDS=$clouds \
            AE3D_TICK=60 AE3D_FRAMES=200 AE3D_PERF=1 \
            AE3D_WIDTH=1280 AE3D_HEIGHT=720 ./build/smooth_terrain
        done
    done
done
```

Compare `sky` in the Vulkan stage report. The higher aim exposes more sky.
OpenGL reports the whole scene, including terrain and water. A difference
between views cannot isolate the cost of the sky on that backend.

For exact picking comparisons, keep the sky lighting fixed over the
reference, picked and following frames. The probes refine their lighting
each frame even for a stationary camera. The GI suite separately checks
that they respond to an environment rotation on the next frame and retain
their history after a failed map load.

## The suites

`tests/` is one program a suite, built and run like any example
(`./build.sh tests/test_physics.ae && ./build/test_physics`). Each prints
a line per check and ends with `<name>: all checks passed` or a list of
what failed, and exits accordingly. There are seventy-odd; the rule for a
new one is that it says what it measured and what it wanted, in numbers:

```
  ok   the crate fell onto the slab and rests on it
  ok   the sprung ragdoll is still standing after four seconds (1.593)
  ok   the car drove forward on its wheel joints (-31.2)
physics: all checks passed (240 fixed steps)
```

`ci.sh` prints a failing suite's FAIL lines and its last lines, and a
passing one's name alone. A line a suite begins with `ci: ` is printed
under its name either way: the measure a check is held to and its bound,
so a log says how near the bound a check passed and by how much it
failed (`test_backend_parity` prints every frame comparison so, #1101).

Most suites are headless: the math, the loaders, the ECS, the horde, the
flow field, the pose bank, the physics, the scene files, the undo history,
the input, the agent protocol. The rendering suites
(`test_shadows`, `test_ray_shadows`, `test_ssr`, `test_taa`, `test_fog`,
`test_impostor`, `test_skinned_render`, ...) draw through the offscreen
target and read the pixels back: on Vulkan, which gates, and on OpenGL
where a suite still checks it, which only reports
([below](#opengl-does-not-gate)). `test_backend_parity` draws one scene
through Vulkan and OpenGL and holds them to 0.7% of channels differing. A suite that needs a device skips
itself with a message where there is none, and says so rather than
passing.

### Vulkan gates; OpenGL reports (#1129)

ae3d is Vulkan only for now, with DirectX and Metal next; OpenGL gets no
work and gates nothing. `AE3D_BACKENDS` keeps a run to one backend --
`vulkan` or `opengl`, both when unset (`platform.backend_on`): the
offscreen OpenGL context, the Vulkan device and every suite that starts
an engine on OpenGL ask it, and a suite runs whatever its other backend
checks. `ci.sh` runs a suite that touches OpenGL twice under
`AE3D_CI_GL=report` (the default): on Vulkan alone, which gates, and on
OpenGL, whose failures are printed as `gl` lines and counted apart in
the summary, never failing the run. `AE3D_CI_GL=gate` holds OpenGL to the
gate as before.

- `test_backend_parity` holds the two renderers to each other, so its
  reported run (and its run under the validation layer) takes both.
- The editor's round trip through a scene file gates on Vulkan; its
  OpenGL runs and the driver's report.
- The leak check runs on Vulkan.
- These suites check OpenGL alone and only report until they are moved to
  Vulkan with OpenGL's removal: test_batch, test_blackhole,
  test_crowd_ecs, test_crowd_render_scale, test_depth_clear,
  test_engine_shadows, test_gltf_crowd, test_hierarchy, test_host_framebuffer,
  test_instance_colours, test_instance_positions, test_lights,
  test_model_mesh, test_offscreen, test_readback_buffers, test_render,
  test_shading_knobs,
  test_shadow_batches, test_weather.

Every suite that spreads work over the job pool runs at one thread and at
the machine's count, and the answer has to be the same.

## OpenGL does not gate

ae3d is Vulkan only for now, with DirectX and Metal next, and OpenGL gets
no work (#1129). Nothing of OpenGL is deleted: it still builds (the
`-lopengl32` link stays), and every OpenGL check still runs and prints in
`ci.sh`. A failure only OpenGL had is printed as
`FAIL  <name> (opengl, not gating)`, listed again at the end under
`opengl (not gating)`, and given as a warning in a runner's summary, but it
does not fail the run. `AE3D_CI_GL=gate` makes every one of them fail the
run as before; the default is `AE3D_CI_GL=report`. What counts as OpenGL's:

- **A suite marked `// ci: opengl`**, a line of its own like
  `// ci: optimised`: one that draws or runs on OpenGL alone, whatever it
  fails on. These are `test_batch`, `test_blackhole`, `test_crowd_ecs`,
  `test_crowd_render_scale`, `test_depth_clear`, `test_engine_shadows`,
  `test_gltf_crowd`, `test_hierarchy`, `test_host_framebuffer`, `test_instance_colours`,
  `test_instance_positions`, `test_lights`, `test_model_mesh`,
  `test_offscreen`, `test_readback_buffers`, `test_render`,
  `test_shading_knobs`, `test_shadow_batches` and `test_weather`: each
  makes an OpenGL renderer or an engine on `platform.API_GL`, and none a
  Vulkan one.
- **A check named `gl: ...`** in any other suite, on its FAIL line: one that
  reads an OpenGL frame or number, alone or beside Vulkan's.
  `test_backend_parity` names every such check so (`check_gl`, and
  `check_on` for a case run on each backend in turn): every compare between
  the two backends, and every check of OpenGL's own frame. A suite whose
  FAIL lines are all `gl: ` checks has failed on OpenGL alone, in the suites
  and under the validation layer, where any validation error still fails
  it; one with a single other FAIL line, or that crashed or hung, which
  names no check, fails the run whichever backend it was on. Its checks on
  Vulkan alone (that the lamp reaches the Vulkan frame, that each effect
  changes it, the shadow target a resize leaves) gate as before.
- **A run made on OpenGL**, which `ci.sh` makes inside `on_backend opengl`:
  the editor's bounded runs and its driver's drive on OpenGL, and in the
  showcase scenes the demo rig measured, critiqued and costed on OpenGL and
  every scene parity view. The editor's roundtrip, a check of the scene
  file rather than of a renderer, runs on Vulkan as well as on OpenGL, so
  that it still gates.

A suite that draws on both backends but is not a parity suite gates as it
did, OpenGL's checks with it, until it names them `gl: `.

## Benchmarks

`benchmarks/` measures per-frame cost with no window and no driver, so
the cost and the allocation behaviour are the engine's own:
`bench_frame` (the heaviest scenes' per-frame work), `bench_scene`,
`bench_shadow`, `bench_readback`, `bench_black_hole`. `AE3D_PERF=1` on any
program prints the device's timestamps around each stage of the frame and
the CPU's time in building it ([performance.md](performance.md));
`scripts/perf.sh` takes the best of three hidden runs of each scene and
prints the table that page keeps.

`scripts/validate.sh [scene ...]` rebuilds each example and runs it on
Vulkan under the Khronos validation layer, printing its error count and the
distinct VUIDs of any that has one, and exits non-zero if any had one.
Every example runs clean, so a new error is the change that made it. The
hosted runners' software Vulkan traces no rays and has none of the
DLSS, meter or crowd paths a GPU takes, so this runs on a GPU before a
renderer change is pushed -- and once more on Mesa's lavapipe
(`VK_DRIVER_FILES=<its lvp_icd json> scripts/validate.sh`, `AE3D_VALIDATE_FRAMES=8`
since it is slow), which takes the paths a device without ray queries
takes and has the smaller limits many real devices have. `AE3D_VALIDATE_SYNC=1`
adds the layer's synchronization validation, and every example is clean
under it too: a hazard is ordering a GPU forgives today and a driver that
overlaps more will not.

The examples draw to a window and read nothing back, so the readback's
ordering is held by `ci.sh` instead. It runs the suites that copy frames out
(`test_fog`, `test_overlay`, `test_backend_parity`) under the layer, with
synchronization validation on, wherever the layer is installed. A validation
error fails that suite. A run the loader did not insert the layer into is
reported as a skip, not a pass (#458).

A number in a document is quoted with its pair from the same run on the
same machine, because two runs on a shared GPU differ by more than most
optimisations gain.

## The critique and the budget

A program that renders can be checked for not crashing and for the number
of draws it issued. Neither says what it drew. Two programs run on every
build over the agent channel ([agent.md](agent.md)) against the measuring
rig `tools/zombie_street.ae` -- one block, one zombie:

- **`tools/critique_scene.ae`** asks whether the scene is any good, with the
  standards a real art review applies and the number each of them is:
  texel density (no surface softer than a texel every four millimetres),
  a normal map on every surface big enough to stand next to, the figure's
  triangle count, the street lit in pools rather than flooded flat, no
  foot through the road, a planted foot staying planted, the strike
  reaching past the walk, the head following the body. Each constant
  carries the reason for its value beside it. A check that turns a setting
  off to measure what it does puts back what the scene had, every part of
  it (`frame.stats` reports the reflection's road height and strength for
  that), and each judges its own effect alone: the figure's shadow is read
  with the wet road's reflection off, since the reflection lays the
  figure's mirror image over the same cells and is judged by checks of its
  own.
- **`tools/ae3d_bench.ae`** records what a frame costs -- draws, triangles,
  program and material binds, GPU pass times -- in
  `resources/zombie_street.<backend>.budget.json`, and a build that draws
  one more triangle than the record fails until the record is deliberately
  re-taken with `--record`.

Both run on both backends in `ci.sh`, and both exit 3 rather than 1 where
the frame cannot be read back (software Vulkan on a headless runner has no
swapchain), which is a skip and not a judgement.

## The scenes on both renderers

`test_backend_parity` holds the renderers to each other on test scenes of a
few models. Nothing held them to each other on the scenes a person looks at,
which is how `zombie_city` came to draw garbage on OpenGL at 3397101 (the
scenes pack's merge) with every suite passing (#494).
`tools/scene_parity.ae` does, in `ci.sh`, for `zombie_city` from each of its
views 0 to 6, `zombie_street` and `street_drive`:

- Each scene runs on OpenGL and on Vulkan at a fixed tick and holds at the
  same frame (`AE3D_TICK=60 AE3D_HOLD=90`, 640 by 360), so the horde, the
  car and the clouds stand in the same place on both.
- On a shared runner (`CI` set) both renderers are software rasterisers
  (llvmpipe and lavapipe on Linux) and the job has minutes left, so the
  same check is made lighter: 320 by 180, held at frame 12, the city's
  horde a hundred strong with a 12 m near band (still all three tiers;
  400 drawn whole to 600 m were 19 s a frame on llvmpipe), and four of its
  seven views -- 0 (the street and the horde), 2 (the near band up close),
  4 (the wet road at a grazing angle) and 5 (the sky and the skyline). A
  view took 53 to 68 s there on a 24-thread machine; the step prints its
  total.
- What the two do not both do is off, by name: the ray-traced shadows and
  occlusion (`AE3D_RAYS=0`), the eye's adaptation (`AE3D_EYE=0`, it meters
  each renderer's own frame), the temporal pass (`AE3D_TAA=0`, it folds in
  however many frames the hold drew) and the screen-space reflections (the
  tool turns them off through `render.set`; Vulkan's alone until #491).
- The frame is read as a 32 by 18 grid (`frame.grid`), then again with
  every model hidden and with each region's models alone
  (`scene.isolate matching=[...]`): the sky, the facades, the road, the
  figures, and the rest -- whatever a model draws that no region names --
  so nothing drawn goes unjudged. Each region's mean difference between the
  renderers is held to 2 of 255: the worst measured and half again, never
  under 2. The worst were, on an RTX 4070 Ti (nine views, three runs, the
  same to the tenth), sky 0.2, facades 0.7, road 0.8, figures 1.2, the rest
  0.5; on Mesa 26's llvmpipe and lavapipe (nine views, the runner's
  settings, two runs), sky 0.6, facades 0.8, road 1.1, figures 0.7, the rest
  0.4, and road 1.3 with the horde a hundred strong as the runner has it. The verdict names both devices. What is left under 2 -- the
  occlusion's grain and the wet road's far streaks, a unit apart -- is
  #503.
- A hole fails the view: a cell where one renderer draws a model and the
  other, differing there by more than 12, shows its own sky or the clear
  colour. The first three are printed with what each renderer shows.

At 3397101 every `zombie_city` view fails -- its facades and road 17 to 55
apart, its figures 10 to 31, 16 to 197 of the 576 cells holes -- and
`zombie_street` and `street_drive`, which it drew right, pass. The check
has found these real differences:
- the lamp's haze in the fogged air was Vulkan's alone, and `zombie_street`
  drew a fifth brighter there (mean red 92 against 74);
- Vulkan turned every normal map inside out: the tangent frame is solved
  from the screen's derivatives, the solve dropped the sign of its
  determinant, and the screen's y runs up on OpenGL and down on Vulkan.
  The wet road's ripples turned the other way, 2.2 and 5.3 apart on the
  street's road and figures on a GPU and 6.4 and 14.7 on a runner's Mesa;
  now 0.0 and 0.1 (`test_backend_parity`'s bricks under a raking light:
  33,506 channels apart before, 852 now);
- a crowd sorted on the device is one model whose bounds are one figure's
  at the origin, and a lamp's face asked by those drew the crowd only where
  it held the origin: in the city a lamp's pool in the horde was lit on
  Vulkan with no figure's shadow in it (view 3's road 3.3 apart, now 0.8;
  `test_ray_shadows` holds a figure 212 m out under a lamp of its own);
- a merged draw -- models sharing a mesh and a material, drawn as one
  instanced call after every model drawn on its own -- kept what the draw
  before it left: on Vulkan the normal map (`street_drive`'s figures 2.9
  apart on the runner's Mesa, worst cell 45.4; the city's view 5 road 2.0),
  and on both renderers the pose of a skinned model or a crowd drawn before
  it, which on Vulkan collapsed the city's benches wherever a horde was in
  view. `test_backend_parity` draws brick tiles merged after a plain slab
  and after a skinned one, and against themselves drawn one by one.

## Looking at a scene

One still hides most of what goes wrong in a scene: a figure that
teleports, one that vanishes on a zoom, a seam that shows from a grazing
angle, a shadow that slides with the camera. So a scene is verified from a
sweep, and by number:

- `AE3D_CAMERA_WANDER=n` flies the camera at random through any scene for
  `n` frames and measures every move against the drawn triangles
  themselves: the nearest it came to anything, to what and where, and the
  frames it ended inside a solid or under the ground.
- The edge of the world, counted: `zombie_city` with `AE3D_SKY=0` draws
  nothing where nothing is -- black, which no surface is in a frame drawn
  as normals (`AE3D_CAPTURE=2`) -- and logs the row the horizon crosses;
  `tools/probe_image.ae frame.png --key 0 0 0 ROW` counts the black pixels
  from that row down, which is none where the world has no edge in view.
  `AE3D_HORDE_ONLY=1` draws the horde alone, and the same count is the
  share of the frame it takes.
- `AE3D_VIEW=n`, `AE3D_CAMX/Y/Z` and `AE3D_AIMX/Y/Z` place the camera by
  number in the scenes that take them; `scripts/contact_sheet.sh <scene>
  out.png` renders the default view, a low grazing view and a view toward
  the sun on both backends and lays the six out as one picture
  (`tools/montage.ae`).
- A detail is judged at full size with `tools/crop.ae`, and in numbers with
  `tools/probe_image.ae`: the mean colour and greyness of each band of a
  frame, and what moved between two. A thumbnail is not evidence; a
  sampled pixel with its four channels is.
- The scenes log what they decided (`zombie_city[diag]`, `AE3D_DIAG=1` in
  the street): the tiers and their triangle counts, every light, each
  material's texture and the GPU id it resolved to, and a periodic check
  that no figure ever moved further than it can walk. A clean position
  check can still miss animation-driven "teleporting", which is why the
  audit runs every frame over the pool.
- `tools/ae3d_view.ae` prints a frame the channel answered with as
  characters, one cell a mean, so a run on a machine without a screen can
  still be looked at; `tools/measure_scene.ae` asks the engine what each
  model is made of, where it landed on screen, what colour it arrived at,
  and whether the picture is stable under a movement too small to change
  what is in it.

## Compile time and macOS caches

The macOS leak jobs assign each test by a stable hash of its path. Both
determinism programs stay on the first job. Run
`bash scripts/test_ci_workloads.sh` to check the complete partition and
verify that adding an earlier test leaves later assignments unchanged.

Use `// ci: engine-optimised` for a test whose cost is in the engine and
which can link the optimized engine library. The ordinary test harness
compiles at `-O0`. The fallback source build still optimizes the engine.
Use `// ci: optimised` when the harness itself must be optimized or the
test measures a time budget. Direct physics imports and scripts retain
their standalone builds.

## Leaks and platforms

On macOS `ci.sh` runs the headless programs under `leaks --atExit` and
fails on a lost allocation whose stack is the engine's; a system retain
cycle from a GPU context is reported apart (`AE3D_SKIP_LEAKS=1` skips it).
On the hosted Macs that is a suite's only run: it passes on its own line,
"all checks passed", with a whole heap report after it, and one without
either is run again by itself and judged by that. Suites that draw through
OpenGL keep a run of their own. So do those that read a clock, which wait for
it until the builds and the scans are over and nothing else runs (`one_run`
and `run_clocked_suites` in `scripts/leak_workers.sh`; `AE3D_CI_ONE_RUN=0`
for two runs of each, the clocked ones in their turn). The three runners (Linux with GTK 4
and a software Vulkan, macOS with MoltenVK, Windows under MSYS2 UCRT64)
build every C file alone with warnings as errors, because every
Windows-only assumption in the tree survived exactly as long as there was
no Windows runner.

## Writing a test

A test states what it wanted and what it got, in the unit the reader
thinks in (metres, frames, milliseconds, channels), on the line it fails.
It drives the engine for a bounded number of frames or steps, never "until
it settles". It reads the engine's own numbers -- transforms, counters,
pixels through the offscreen target or the channel -- rather than a file
written by another tool. And where it measures time it prints the pair:
what it took and what the previous implementation took, in the same run.
