# Building

The toolchain, the dependencies on each platform, the build scripts, the
continuous integration gate, and the environment variables every program
honours.

## Requirements

- The [Aether toolchain](https://github.com/aether-lang-dev/aether): `ae`
  and `aetherc` on `PATH`, 0.743 or later. `std.observe` and `struct T
  @observable` (0.727, aether-lang-dev/aether#2220) are how a script's own
  stores on a component reach the inspector, a save and the network
  ([components](components.md)). In 0.743 `T[]` became a slice, a pointer
  with its length (aether-lang-dev/aether#1286). The engine and aephysics
  are written to it, and generated code and scripts call the runtime's
  bounds checks. On Windows, 0.743 itself needs
  aether-lang-dev/aether#2305 (the checks spell the source path with
  unescaped backslashes).
- A C compiler (`cc`, `gcc` or `clang`), for the C under `native/` and for
  the C Aether generates. On Windows the build also makes
  `build/aether_runtime.dll` from the toolchain's `libaether.a` (the whole
  archive, with the optional libraries it calls into, such as zstd), which
  every program and every script links, so a script and the program that
  loads it share one runtime ([components](components.md#scripts)).
- GLFW 3.3 or later as a shared library (the one every package manager
  ships: the window layer calls it from Aether and the renderers from C,
  and a static copy in each would be two libraries with two states), zlib,
  `pkg-config`, and the Vulkan headers. The Vulkan loader is opened at run
  time; a Vulkan driver is optional (the engine falls back to OpenGL when
  `AE3D_API=opengl`, and the tests run on either).
- No Python: the build, the gate and every tool are Aether. `tools/blender/`
  is Python because it runs inside Blender.

```bash
brew install glfw molten-vk vulkan-loader                        # macOS
sudo apt install libglfw3-dev libvulkan-dev mesa-vulkan-drivers  # Debian/Ubuntu
pacman -S mingw-w64-ucrt-x86_64-{gcc,glfw,zlib,pkgconf,vulkan-headers,vulkan-loader}  # Windows, MSYS2 UCRT64
```

On Windows the build runs in an MSYS2 **UCRT64** shell. The Aether
toolchain links the Universal C runtime, and a UCRT `libaether.a` does not
link against an msvcrt gcc; the failure looks like the engine's
(`__imp__get_timezone`, `__imp__strtof_l`) and is not. A checkout outside
MSYS2 names its GLFW by hand:

```bash
GLFW_CFLAGS="-I/c/msys64/ucrt64/include" GLFW_LIBS="-L/c/msys64/ucrt64/lib -lglfw3" ./build.sh examples/spinning_cube.ae
```

On Linux a window presents through X11 or Wayland, whichever GLFW chose
when it started (#1246): GLFW 3.4 is built for both and takes Wayland in a
Wayland session; GLFW 3.3 is built for one, Debian's `libglfw3` for X11 and
`libglfw3-wayland` for Wayland, and either works. The engine finds GLFW's
X11 or Wayland functions when it runs (`native/platform/glfw_native.c`)
rather than linking them, so one build runs on both. Some GPUs present only
through Wayland: ChromeOS's Venus, in Crostini, fails to make a swapchain
over X11.

### The device

Of the devices the Vulkan loader lists, the engine draws on the best one
that can draw and present to the window (#1247): a discrete GPU, then an
integrated one, then a virtual one (a guest's view of the host's GPU), then
a CPU rasterizer (lavapipe, llvmpipe, SwiftShader), whatever order the
loader lists them in. `AE3D_VK_DEVICE` takes one by its index in the list or
a piece of its name, any case (`AE3D_VK_DEVICE=llvmpipe` runs on lavapipe
beside a GPU). If it names no device that can draw and present, the program
stops and lists what there is; it never takes another device in its place,
nor falls back to OpenGL. A swapchain or a present that fails names the
device, its kind and the window system with the VkResult.

Where the only device that can present to the window is a CPU rasterizer
and a GPU beside it cannot -- RADV or ANV under an X server without DRI3,
which Mesa reports as `vulkan: No DRI3 support detected - required for
presentation` -- the engine does not take lavapipe (every frame on the
CPU, a whole core and seconds a frame, with nothing said): Vulkan is
refused, naming the GPU, and `ae3d.engine` draws through OpenGL in a new
window, as it does wherever Vulkan will not start for a window
(`ae3d: Vulkan would not draw to the window (...); drawing through
OpenGL`). `AE3D_VK_DEVICE=llvmpipe` takes the CPU device all the same, and
`AE3D_API=vulkan` holds the run to Vulkan: then a Vulkan that will not
start ends it, saying why.

Once running, a window whose frames cannot be shown any more -- its
surface or device lost, or two seconds of frames in a row that could not be
begun or presented (a swapchain that will not be made at the window's
size, an acquire or present failing; a minimised window is not counted) --
ends the run with `ae3d: the Vulkan frames cannot be shown any more
(...); the run ends` (`vulkan.frames_lost()`), where it used to go on
asking for frames that never came, at a whole core, for ever.

A frame whose fence does not come in 30 s ends the run the same way. The card
may then never finish, and nothing it reads can be freed: if it has still not
finished 2 s after `engine.free` begins, the process ends there with exit code
1 and says so, where it used to stay for ever behind a frozen window (#2072).
Save what must be saved between `engine.run` and `engine.free`.

## Building a program

With the toolchain alone, from the repository root:

```bash
git submodule update --init                 # deps/aephysics, the physics engine; deps/ae2d, 2D scenes
ae run examples/spinning_cube.ae            # build (cached) and run
ae build examples/physics.ae -o build/physics
```

`aether.toml` declares aephysics as a dependency patched to its submodule
(which exports its root, so `aephysics.*` needs no `--lib`) and compiles
everything with `-ffp-contract=off`, as `build.sh` does. The rest comes from
the modules a program imports: `ae3d.core` names the crash handler
(`@source`), `ae3d.vkdevice` the DLSS stub and, on macOS, the Metal layer,
and `ae3d.platform` links GLFW and the system's windowing and GL libraries
for the platform it is built on (`@link` in a `when target.os` arm; MSYS2
calls GLFW `glfw3`). A library search path the machine needs, Homebrew's
`/opt/homebrew/lib` and its include directory, goes in `LIBRARY_PATH` and
`CPATH`. The examples' shared code is imported by its path from the root
(`import examples.lib.blackhole`).

### ae3d as a dependency

A game in a repository of its own, with ae3d checked out as a submodule (say
at `ext/ae3d`), names it in its own `aether.toml`:

```toml
[dependencies]
"github.com/aether-lang-dev/ae3d" = "0.1.0"
"github.com/aether-lang-dev/aephysics" = "0.1.0"

[patch]
"github.com/aether-lang-dev/ae3d" = "ext/ae3d"
"github.com/aether-lang-dev/aephysics" = "ext/ae3d/deps/aephysics"

[build]
cflags = "-ffp-contract=off"
```

ae3d exports `src/ae3d` (`[package] modules`), so `import ae3d.core` resolves
with no `--lib`. A game that imports `ae3d.scene2d` or `ae3d.aevg` names ae2d the same way
(`"github.com/aether-lang-dev/ae2d" = "0.1.0"`, patched to
`ext/ae3d/deps/ae2d`); one that does not needs nothing of it. Two lines restate what ae3d's own manifest says, because a
dependency's manifest does not reach its consumer: the aephysics dependency
and its patch (aether-lang-dev/aether#2335), and `-ffp-contract=off`, which
keeps the networked horde and aephysics bit-exact across peers (#441). The
engine finds the files it ships with (its HUD font) with
`core.resource_path`: from the working directory, under `AE3D_ROOT`, beside
the executable or one directory above it. A game run from its own root sets
`AE3D_ROOT=ext/ae3d`, or ships `resources/` beside its executable.

`build.sh` builds the same programs another way, which a program that loads
scripts needs: the engine's C as one shared library that the program and
every script link, and the DLSS shim against the Streamline SDK. It leaves
out of the program the `@source` files that library carries, so a program
has one crash handler and the real DLSS, not the stub.

```bash
./build.sh examples/spinning_cube.ae        # -> build/spinning_cube
./build.sh examples/zombie_city.ae city     # -> build/city
./build.sh --natives                        # the engine's C library only
```

`build.sh` compiles the C under `native/` into `build/obj/` (only what
changed, every file under `-Wall -Wextra`), links it as the engine library,
says so if `src/ae3d/shaders` is newer than the generated Vulkan shaders,
compiles the program with `aetherc` to `build/<name>.c` and links the
result. `--natives` builds the library and stops, for a script (a shared
library loaded by `ae3d.script`) that links the same engine its host does.
Module resolution is relative to the repository root, so the script always
runs from there whatever directory it was called from.

The variables the script reads, each with a default that finds the usual
install: `CC`, `CFLAGS`, `GLFW_CFLAGS`/`GLFW_LIBS`,
`VULKAN_SDK` (for the headers when `pkg-config` does not know Vulkan), and
`AE3D_STREAMLINE_ROOT` for DLSS (below), and `AE3D_CC_LAUNCHER`, a program run in front of every compile (`ccache` on the runners: a program whose generated C has not changed since the last run is not compiled again).

## The editor

The editor's chrome is [aether-ui](https://github.com/aether-lang-dev/aether-ui),
in its own repository. Point `AETHER_UI_ROOT` at a checkout or leave a
sibling `../aether-ui`:

```bash
git clone https://github.com/aether-lang-dev/aether-ui.git ../aether-ui
./editor/build_editor.sh && ./build/ae3d_editor
```

Linux needs GTK 4 and epoxy; macOS uses AppKit; Windows the Win32 backend.
`AETHER_UI_REF` in `.github/workflows/ci.yml` pins the toolkit commit CI
builds the editor against, and each bump carries a line saying why.

## The shaders

`src/ae3d/shaders/module.ae` holds the GLSL, written once for OpenGL.
`tools/generate_shaders.ae` derives the Vulkan versions -- the GLSL in
`src/ae3d/vkspirv/glsl`, the SPIR-V in `src/ae3d/vkspirv` and the uniform
block's offsets in `src/ae3d/vkscene` --
asks `glslangValidator` (the Vulkan SDK, on `PATH`) for its own std140
offsets and stops on the first disagreement:

```bash
./build.sh tools/generate_shaders.ae && ./build/generate_shaders
./build/generate_shaders --check            # is the committed output current? (no SDK needed)
```

`build.sh` says when the source is newer than the output, and `ci.sh`
runs the check and fails when it is stale.

## DLSS

DLSS goes through NVIDIA Streamline on Vulkan. With
`AE3D_STREAMLINE_ROOT` pointing at the SDK, `scripts/native.sh` compiles
`native/dlss/streamline.cpp` in place of the stub, and at run time
`AE3D_STREAMLINE` names the directory the runtime's DLLs are in (or they
sit beside the program). `AE3D_DLSS=n` picks the mode.

A program made with `ae build` takes DLSS from a library of its own (#1646).
Build it once, on Windows with the SDK:

```
AE3D_STREAMLINE_ROOT=<the SDK> sh scripts/dlss_shim.sh <output directory>
```

Put `ae3d_dlss.dll` beside the program, or in `AE3D_STREAMLINE`, with
Streamline's runtime (`sl.interposer.dll`, `sl.common.dll`, `sl.dlss.dll`,
`nvngx_dlss.dll`). Without it `engine.set_dlss` returns 0 and says why.
`engine.dlss_available(e)` says whether to offer the modes, before
`engine.run` too. The denoiser (`engine.set_denoiser`,
[rendering.md](rendering.md#the-denoiser)) wants `sl.dlss_d.dll` and
`nvngx_dlssd.dll` there as well; without them DLSS runs and the denoiser is
refused in words. Low latency (`engine.set_low_latency`) wants `sl.reflex.dll`,
`sl.pcl.dll` and `NvLowLatencyVk.dll`, and frame generation
(`engine.set_frame_generation`) those with `sl.dlss_g.dll` and
`nvngx_dlssg.dll`. Each of the three is loaded for a program that asks for it
before `engine.run` and for no other.

A game whose menu switches one of them on later names it before the start:

```
engine.prepare(e, engine.PART_UPSCALER | engine.PART_DENOISER | engine.PART_LOW_LATENCY)
```

`PART_FRAME_GENERATION` is the fourth. Its part of the runtime is loaded and
nothing is switched on; asked again, the parts add up. An upscaler and a denoiser
want a frame without multisampling as well (`engine.set_msaa(e, 0)`). A program
that asks for the runtime itself (`vulkan.request_dlss`) may name the parts
before that or after: everything named by the time Vulkan starts is loaded with
it. An `ae3d_dlss.dll` of an older engine is refused the same way: build it
again.

Run `tests/test_dlss.ae` with a Vulkan swapchain to check brightness in
both display curves against their native references. The surface-less
test (`AE3D_DLSS_TEST_OFFSCREEN=1`) exercises fallback only, and
`AE3D_DLSS_TEST_LATENCY=1` tests low latency, in a process of its own. The last
line names what was skipped. On Windows with the signed
[Streamline 2.14.16 runtime](https://github.com/NVIDIA-RTX/Streamline/releases/tag/v2.14.16),
device creation can report three unsupported Vulkan hooks for
`CmdBindPipeline`, `CmdBindDescriptorSets` and `BeginCommandBuffer`.
These also reproduce on a standalone Vulkan device before drawing.
The [common plugin](https://github.com/NVIDIA-RTX/Streamline/blob/v2.14.16/source/plugins/sl.common/common.json)
requests hooks absent from the [plugin manager's Vulkan map](https://github.com/NVIDIA-RTX/Streamline/blob/v2.14.16/source/core/sl.plugin-manager/pluginManager.cpp#L1587).
Check mode retention and output after evaluation. A successful startup
alone does not verify reconstruction.

## The gate: `ci.sh`

`./ci.sh` is the whole gate, run on the machine a change is written on
before its pull request is merged:

1. the C under `native/` compiled file by file with warnings as errors;
2. every module type-checked alone, every example's library likewise;
3. the generated Vulkan shaders and the agent's documentation checked
   against their sources;
4. every test suite built and run, every benchmark built and run;
5. every example run hidden for a bounded number of frames
   (`AE3D_CI_EXAMPLE_FRAMES`, 10), at a quarter of the width and height on
   a runner without a GPU;
6. the demo rig (`tools/zombie_street.ae`) critiqued on both backends and
   held to its recorded frame cost;
7. the editor built, its names checked, and driven through its test
   driver on each backend;
8. the headless programs checked for leaks.

CI uses the release in [`.github/aether-version`](../.github/aether-version).
Run `bash scripts/aether_version.sh` to print it. Update that file when
bumping the compiler and record the reason in the workflow's release
history. Merging a new version warms the toolchain and compile caches on
`main`. Workflow-only edits still run the full PR matrix. To refresh the
default branch caches manually, run the CI workflow on `main`.

For a diagnostic branch, choose `windows` or `linux` under **Run workflow**
to run only that platform. For example, `gh workflow run ci.yml --ref
diag/my-test -f platform=windows` starts one Windows job. The Linux option
runs all six suite shards, the examples and the editor. Both options leave
the Mac queues free and omit the cross-platform comparison. The default
`all` runs the full matrix and compares the three determinism trails, as
every code PR does.

[GitHub scopes caches](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching#restrictions-for-accessing-a-cache)
created by a pull request to its merge ref. They help a rerun of that PR.
Once a same-repository PR merges into `main`, the
[cache release workflow](../.github/workflows/release-merged-cache.yml)
removes entries for that exact ref to leave room for shared builds. It
skips forks and unmerged PRs. Use `gh cache list --ref refs/heads/main`
to inspect shared caches and `gh cache list --ref refs/pull/NUMBER/merge`
to inspect a PR's entries.

The suites link the engine as one library, `libae3d`, that `ci.sh` builds
once a run ([`scripts/engine_library.sh`](../scripts/engine_library.sh)).
On the Macs it is a step of its own before `ci.sh`, stored under the hash
of what it is built from as soon as it is ready: the two legs of an
architecture need the same one, and the leg that gets its runner later
restores it instead of building it again. `scripts/engine_library.sh stamp`
prints that hash and `build` builds it into `$AE3D_AETHERC_CACHE/libae3d`.

The runners run the same script, each over the part its platform is there
for (`AE3D_CI_TIER`, set in the workflow's matrix, #511):

| runner | tier | what it runs |
|---|---|---|
| Linux | `suites` | every suite, the readback suites again under the Vulkan validation layer, the checks of what is generated from the tree, and the benchmarks' smoke run |
| Linux | `apps` | the examples and the editor, its bounded run on Vulkan and, through the saved and reopened scene, on both (OpenGL's not gating, [testing.md](testing.md#opengl-does-not-gate)); the showcase scenes (item 6, `scripts/ci_scenes.sh`) only with `AE3D_CI_SCENES=1` |
| macOS | `leaks` | every suite under `leaks`, several at a time, one run for both verdicts; those that measure time by themselves, last |
| Windows | `platform` | the suites over code that differs by platform: sockets, threads, files and formats, float rounding, scripts |

The two Linux tiers run at once on two runners; `full` is both on one
machine. With no tier, the whole gate runs, scenes included. `AE3D_CI_SCENES=1` adds
the scenes to a runner's tier. A pull request that changes only prose
(`*.md` but `docs/agent.md`, `changes/`) starts no run, and a push cancels
the run under way for the one before it. A change to the workflow runs on
main once it lands, which saves the caches every later pull request
restores: a pull request reads its own and main's, never another's.

The knobs: `AE3D_CI_FRAMES`, `AE3D_CI_EXAMPLE_FRAMES`, `AE3D_CI_WIDTH`/`HEIGHT`,
`AE3D_CI_JOBS`, `AE3D_CI_RUN_LIMIT`, `AE3D_CI_TIER`, `AE3D_CI_SCENES=1`, `AE3D_CI_GPU=0` (no suite that draws is built: the macOS and Windows runners can open no window), `AE3D_CI_TRACE=1` for a trace of every
command, `AE3D_SKIP_LEAKS=1`. A pull request is the unit of review, so the
runners' checks are on the pull request; a branch without one is not built.

## Environment variables

Every program built on the engine honours these; nothing in a program has
to read them.

| Variable | Effect |
|---|---|
| `AE3D_API=opengl` | run through OpenGL instead of Vulkan |
| `AE3D_VK_DEVICE=n\|name` | the Vulkan device by its index or a piece of its name, in place of the best ranked ([The device](#the-device)) |
| `AE3D_FRAMES=n` | stop after `n` frames, so any example is a smoke test |
| `AE3D_HIDDEN=1` | no window on screen; rendering still happens, at the size asked: a hidden window is drawn at its points, not a Retina display's pixels |
| `AE3D_PIXEL_SCALE=1` | a shown window drawn at its points too, half the pixels a side on a display that scales |
| `AE3D_FRAMEBUFFER_SCALE=2` | with `AE3D_HIDDEN=1`: the hidden window acts as one on a display of twice the density (a Retina Mac's) -- made twice its points' size in pixels, content scale 2, its size and cursor in points -- so the engine's sizes, the overlay's and menus' points and the input's frame coordinates take a real HiDPI window's path with no such display; 3 and 4 too. The way to test Retina without one (`tests/test_framebuffer_scale.ae`); read once, when GLFW starts |
| `AE3D_WIDTH`, `AE3D_HEIGHT` | the window's size; a window larger than the desktop's work area is clamped to it by the system, hidden or not (`AE3D_WINDOW` for the monitor's whole size) |
| `AE3D_WINDOW=windowed|borderless|exclusive` | how the window takes the screen: its own size (default); covering the monitor at the desktop's mode (`engine.set_window_mode`, #1277); or the monitor changed to `AE3D_WIDTH` by `AE3D_HEIGHT` |
| `AE3D_PRESENT=fifo`, `mailbox` or `immediate` | Vulkan presentation preference. FIFO is the default and the fallback. See [presentation and frame timing](performance.md#presentation-and-frame-timing). |
| `AE3D_FRAME_CAP=n` | no more than n frames a second, whatever the present mode, as a settings menu's cap (`engine.set_frame_cap`, live; 0 none, #1459): each frame begins a 1 / n period after the last, waited on the window and spun over its last 2 ms, so 60 holds 16.0 to 17.4 ms frames (16.66 on average, measured) rather than the system timer's 15 and 18. Under FIFO the display's refresh still bounds it |
| `AE3D_RECORD=<dir>` | records a clip: the world stepped by 1 / fps, a PNG for every frame of the span and the mix in `audio.wav` beside them (`AE3D_RECORD_FPS`, `_FROM`, `_TO`, `_RATE`, `_AUDIO`; [recording.md](recording.md), #1507) |
| `AE3D_FRAME_PACING=0` | the world steps by the loop's clock as it is. On (the default), a visible window presenting FIFO steps its world by whole display refreshes, carrying the rest to the next frame: under FIFO the loop runs bursts of short frames and then a long one while the display shows a frame each refresh, which jerked everything moving (#1428, `engine.set_frame_pacing`, `ae3d.pacing`) |
| `AE3D_START_TIMES=1` | `engine.run` prints its start a line a phase: the window, the device and the backend, the textures' images decoded, the models taken up, the rest of the start, the scripts' start, and the backend's own clocks summed wherever they ran (the pipelines made, the meshes and the textures taken up, the batched copies and ray structures waited for). The lines add up to the start (#1434). Each scene made after it (`engine.load`) prints the same table, with the scene before let go of and the program's own making of the next as phases of their own |
| `AE3D_PIPELINE_CACHE=path` | where the Vulkan backend keeps its pipelines' cache: read as the device opens, written atomically on size changes as it closes. Drivers returning only a cache header leave no new file. Unset, `ae3d_pipelines.cache` beside the executable; `0` keeps none. A driver keys its own cache to the executable, so a new build started cold: 9.0 s of pipelines on an RTX 4070 Ti, 0.06 s from the file (#1434, `tests/test_pipeline_cache`) |
| `AE3D_FORMS=n` | the frame from which the Vulkan backend makes the forms of its pipelines, each without the code of what its draws have switched off (300); -1 for none ([rendering.md](rendering.md#what-a-surface-leaves-alone-vulkan)) |
| `AE3D_CLUSTER_CACHE=dir` | where the Vulkan backend keeps meshes' cluster LOD graphs: a file a mesh, named by a hash of its vertices, indices, material ranges and the builder's own output on a fixed grid, so a changed builder misses every old file. Unset, `ae3d_clusters` beside the executable; `0` keeps none. A mesh the size of Paddock's armco (163,216 vertices) builds its graph in 1.5 s and reads it in 13 to 20 ms (#1443, `tests/test_start_uploads`) |
| `AE3D_SNAPSHOT=path.png` | write the last frame; `AE3D_SNAPSHOT_BURST=k` for the last `k` |
| `AE3D_PERF=1` | print the frame's cost by stage at exit ([performance.md](performance.md)) |
| `AE3D_POWER=system` | leave it to Windows how fast a program with a hidden or covered window runs; unset, the engine asks for its full speed ([performance.md](performance.md#was-it-timed-on-a-slow-core)) |
| `AE3D_PROFILE=1` | print the frame's cost by system at exit, mean and worst frame ([performance.md](performance.md#a-frames-cost-by-system)); `AE3D_PROFILE_FROM=n` frames left out first (60); `AE3D_PROFILE_WORST=n` the n slowest frames whole ([performance.md](performance.md#what-do-the-slowest-frames-have-in-common)) |
| `AE3D_JOBS=n` | the job pool's thread count, the machine's by default |
| `AE3D_PASSES_APART=0` | a frame's passes recorded on one thread; unset, side by side on the job pool ([architecture.md](architecture.md#a-frame-recorded-by-several-threads)) |
| `AE3D_AGENT=port` | open the control channel on loopback; `auto` for a port the system picks, written to `AE3D_AGENT_PORT_FILE` ([agent.md](agent.md)) |
| `AE3D_AGENT_RECORD=path` | write the channel's whole session to `path`, every request and answer, for `tools/agent_replay.ae` ([agent.md](agent.md#recording-a-session-and-replaying-it)) |
| `AE3D_PROBE_SIZE=64`, `128`, `256` or `512` | Vulkan reflection face and filtered map size in texels per side, fixed at startup (default 128) |
| `AE3D_ENV=path`, `AE3D_ENV_BACKDROP=1` | light the scene from an HDR or EXR panorama and show it behind the scene ([rendering](rendering.md)) |
| `AE3D_BACKDROP_GAIN=n`, `AE3D_BACKDROP_MIP=n` | backdrop brightness and softness, independent of the light on objects |
| `AE3D_MSAA=n`, `AE3D_TAA=1`, `AE3D_SSAO=1`, `AE3D_SSR=1` | the anti-aliasing and screen-space passes |
| `AE3D_RAYS=1` | shadows by ray through the scene's acceleration structure, where the device has ray queries |
| `AE3D_RAY_SKINNED=n` | how many skinned figures the rays pose a frame, the nearest first (32; 0 leaves them to the shadow map) |
| `AE3D_SUN_SIZE=n` | the sun's size for the rays' penumbra, in tenths of a degree (5 is the sun; 0, the default, a point) |
| `AE3D_RAY_REFLECTIONS=32` | Vulkan ray-query reflection reach in world units. Zero disables local hits (engine default). |
| `AE3D_REFLECTION_ROUGHNESS=0.4` | Perceptual roughness cutoff. The local hit fades into the probe or sky over the upper half of the range. |
| `AE3D_RAY_AO=1` | ambient occlusion by ray in the screen-space pass's place |
| `AE3D_SMOKE_LIGHT=0` | smoke lit evenly, without its own shade and its shadow on the ground |
| `AE3D_GI=auto\|rt\|sky\|off` | the global illumination: the probes' (`rt`, where the GPU traces), the sky's light alone, none; `auto` the most the device does |
| `AE3D_CLUSTERS=auto\|on\|off` | a big mesh drawn at the detail its distance needs, chosen on the device each frame ([rendering.md](rendering.md#the-cluster-cut)); `auto` wherever the device can |
| `AE3D_DLSS=n` | DLSS at mode `n` (1 performance, 2 balanced, 3 quality, 4 ultra performance, 6 DLAA) |
| `AE3D_LOW_LATENCY=n` | a frame held back until the card is nearly free, its input read then ([rendering.md](rendering.md#low-latency)): 1 on, 2 on and boost, 0 only timed |
| `AE3D_FRAME_GENERATION=n` | `n` frames made between each two that are drawn ([rendering.md](rendering.md#frame-generation)); wants `AE3D_PRESENT=mailbox` or `immediate` |
| `AE3D_DENOISE=1` | the device's denoiser for the rays, where it has one |
| `AE3D_COLOURS=n` | the Vulkan device as one that draws into no more than `n` colours at once (Vulkan promises 4; the denoiser's guides need 6) |
| `AE3D_GUIDE=n` | with the denoiser on, one of its guides in the frame's place (1 diffuse albedo, 2 specular, 3 facing, 4 the ray's distance) |
| `AE3D_RENDER_SCALE=50` | draw the scene at half the window's size, the composite scaling it up |
| `AE3D_TIME=HHMM` | the time of day, where a scene takes one |
| `AE3D_WEATHER=rain\|snow\|dust\|storm\|overcast` | the weather over a scene that takes one; `AE3D_WEATHER_LEVEL` its strength, `AE3D_WEATHER_TURN=n` to come in `n` seconds |
| `AE3D_CROWD=n` | the crowd's count in the crowd examples; `zombie_city`'s horde hunts the camera, `AE3D_HUNT=0` lets it wander |
| `AE3D_CAMERA_WANDER=n` | fly the camera at random for `n` frames by injected keys and say the nearest it came to anything drawn ([rendering.md](rendering.md#the-camera)); `AE3D_CAMERA_WANDER_SPEED`, `_RANGE`, `_SEED` |
| `AE3D_PHYSICS_SCENE=pyramid\|pile\|ragdolls\|cloth` | the reference scene `examples/physics` runs |
| `AE3D_VIEW=3`, `AE3D_CAMX/Y/Z`, `AE3D_AIMX/Y/Z` | a camera placed by number, for sweeps ([testing.md](testing.md)) |
| `AE3D_TICK=60`, `AE3D_HOLD=90` | every frame advances the world and the renderers' clock by 1/60 s whatever the wall clock did, and the agent channel holds the scene at frame 90: the same frame on every run and on either renderer ([testing.md](testing.md#the-scenes-on-both-renderers)) |
| `AE3D_EYE=0` | the eye's adaptation off, where a scene turns it on |
| `AE3D_DIAG=1` | a scene's own diagnostics on the console |
| `AE3D_FONT_CACHE=dir` | where baked glyph atlases are kept, `build/cache/fonts` by default; `off` bakes every time ([ui.md](ui.md)) |

The scene-specific ones (`AE3D_LAMP`, `AE3D_MOON`, `AE3D_NOPROPS`, ...) are
documented in the example that reads them.

## Scratch and output

Programs go to `build/`, objects to `build/obj/`, generated C to
`build/<name>.c`. Anything a job makes on the way (captures, contact
sheets, measurements) goes under `build/scratch/` and is not committed.
