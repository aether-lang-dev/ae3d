# Architecture

How the engine is put together: what a program is, what a frame is, which
module does what, and where the line between Aether and C now runs.

## The shape of a program

A program is written the way a Unity or gopher3D game is. Game objects
live in the engine's scene; scripts on them have Unity's phases under
Unity's names; the engine calls the phases and the program never calls
one itself.

```aether
struct Spinner { speed: float }
start(state: ptr, go: *GameObject) { ... }                  // once, the first frame
update(state: ptr, go: *GameObject, delta: float) { ... }   // every frame

e = engine.new()
cube = engine.object(e, "Cube", loader.cube(1.0))          // a game object with a mesh
engine.script(cube, "Spinner", &spinner, start, update)      // AddComponent
engine.run(e)
```

`engine.object` puts an object in the scene and its model in the renderer;
`engine.script` puts a component on it. A component is a vtable of phases
over a state pointer, which is how Aether says what Go said with an
interface and Unity with a class. A game object keeps no transform of its
own: it points at the model that already owns one, so nothing is copied
between two positions every frame.

Underneath the scene is a *behaviour*: the same phases with the engine
handed to each, which is what the engine's own systems are written as. The
weather, the physics world, the crowd and the scene of game objects are
behaviours on the engine, added and removed like any other.

## A start

`engine.run` opens the window where it belongs, in its mode and its size,
and only then shows it. Then it makes the backend, takes up the pictures and
the models it was given, and runs the scripts' `start`. The first run of a
build on a machine is the long one: the driver compiles every pipeline, and
the scene's traced pixel shader takes seconds each time. `ae3d.vkorder`
orders them together over the job pool's threads, and the file beside the
executable keeps them for the next run
([building.md](building.md), `AE3D_PIPELINE_CACHE`).

Meanwhile the window answers its events, and a program can draw its loading
screen in it (#1956, Vulkan):

```aether
screen(context: ptr) {
    e = context as *Engine
    hud.text(engine.hud(e), 40.0, 60.0, 24.0, engine.loading_what(e), WHITE)
    hud.rect(engine.hud(e), 40.0, 80.0, 400.0 * engine.loading_share(e), 6.0, WHITE)
}

engine.on_loading(e, screen, e)
engine.run(e)
```

When changing scenes, a loading callback can also call `engine.texture_show`
for a picture made with `engine.texture_new`. The picture goes over the clear
colour and under the HUD. Queue it on each loading frame where it belongs.
Use `engine.texture_update_parts` to update just a progress strip.

`engine.loading_share` goes from 0 to 1 and never back;
`engine.loading_steps` gives the steps made and the steps known of, and
`engine.loading_what` names what is being made. A program that loads its
world in the `start` of a behaviour of the engine's (`engine.behaviour_new`)
counts its own steps in:
`engine.loading_expect(e, 40)` before, then `engine.loading_step(e, "the
trees")` as each begins, which also answers the window and draws the screen.
`engine.loading(e)` is false from the first frame on. A game object's script
starts in that frame, before its first update, and is no part of this. A window closed
meanwhile goes at once: the driver finishes the pipelines it is making, no
other is begun, the scripts not started yet are not started, and `engine.run`
returns.
`AE3D_START_TIMES=1` prints where a start's time went, and each other scene's. `tests/test_start.ae`,
`tests/test_loading.ae`.

To keep a transition on screen until the first ordinary frame reaches the
window, remember `engine.presented_frames(e)` and wait for it to increase.
This per-engine `long` counts main-window presentations accepted by the
backend, including a hidden desktop window. Vulkan increments it before
`late_update` on success or `SUBOPTIMAL`. A rejected image such as
`OUT_OF_DATE` leaves it unchanged. OpenGL increments it after a swap
without a GLFW error, after late updates and before the next update.
The counter makes no guarantee about physical display scanout.

Loading screens, secondary views, extra picking draws and hand-stepped
updates produce no increment. An engine used only offscreen or through
`engine.update` or `engine.simulate` stays at zero. Use a separate
readiness condition when the owner presents its own frames. A held
simulation can still present new frames.

## Another scene

`engine.load(e, build, context)` lets go of the scene that is there and makes
another in the same window, as Unity's `LoadScene` does (#2128). It can be
asked for anywhere, a menu's button too; it happens between two frames, with
the loading screen of the start drawn meanwhile.

```aether
level(context: ptr, e: *Engine) {
    engine.loading_expect(e, 2)
    engine.loading_step(e, "the ground")
    engine.add_model(e, ground())
    engine.loading_step(e, "the trees")
    engine.add_model(e, trees())
}

engine.keep(e, player)          // stays, with its model and its scripts
engine.load(e, level, null)
```

Before `build` is called, what was there is gone: the objects with the models
they own, the lights, decals, probes, menus and behaviours, every system given
to `engine.on_free` (the physics, the sounds, and what the program gave), and
the sky, hour, fog, wind and wetness are a new engine's. A model the program
lent with `engine.add_model` is out of the renderer and still the program's to
free: from `build` on, it may. The window, the pipelines, the settings, the
input's actions and the camera stay.

`engine.keep(e, thing)` names what stays: an object (its model, its scripts
with their states, and what is parented to it), a model, a light, a decal, a
menu, a behaviour, or a system by its pointer, such as the audio for music that
plays on. `engine.keep(e, thing, false)` takes that back. A body in the physics
goes with the physics: keep both, or make it again.

The next frame's step is a frame long, however long the load took.
`vulkan.memory_used()` is what the program holds of the card's memory, by the
driver's count, to watch that a scene leaves none behind.
`tests/test_second_scene.ae` goes from a menu to a level and back twenty times.

## A frame

`engine.run` owns the loop. Each frame, in order:

1. **Input.** The window's events are polled and `ae3d.input` resolves the
   actions and axes a program bound (`pressed`, `held`, `axis`) before any
   script asks for them. The camera's own controls are actions too, so a
   gamepad flies every example, and the camera they fly keeps out of the
   scene: `ae3d.viewpoint` sweeps it through the static geometry
   ([rendering.md](rendering.md#the-camera)).
2. **`fixed_update`** as many times as the frame's time covers at the fixed
   step (1/60 s by default, `engine.set_fixed_step`). Simulation goes here:
   the physics world steps, the horde separates and moves, the
   particles fly. An object another peer simulates -- in a multiplayer
   session, what the host owns seen from a client, or another client's
   player -- is passed by: its scripts' `fixed_update` runs only where the
   object is simulated (`behaviour.object_remote`,
   [networking.md](networking.md#who-simulates-what)).
3. **The clips advance** by the frame's delta, then **`update`** runs once
   with it: game logic, cameras, anything that reads the simulation.
4. **The clips are applied** to their skins, then **`pose`** runs:
   inverse kinematics and whatever else puts a bone where the frame needs
   it rather than where the clip left it. Both run on a held frame too,
   so an agent looking at a pose looks at a solved one.
5. **Interpolation.** What the fixed steps moved is drawn between its last two
   steps, by the frame's share of the next (`engine.step_fraction`), in
   world space under its parent as the parent is now. Without this, a body
   drawn at 144 frames a second where its last step left it stands still on
   most frames and jumps twice on some (#563). It is put there only for the
   draw and taken back after, as Godot's physics interpolation is. Every
   script reads where the steps left things, so the simulation never reads
   a drawn pose. A camera that follows a body asks
   `core.model_interpolated_position(m, engine.step_fraction(e))` and moves
   with it on the screen. A transform written in `update` is drawn where it
   was put. A teleport in a step is drawn where it lands
   (`core.model_reset_interpolation`). It is off on a fixed tick
   (`AE3D_TICK`), where every frame is one step, with `AE3D_INTERPOLATE=0`,
   or with `engine.set_interpolation(e, false)`. `tests/test_interpolation`
   runs the issue's falling ball: without interpolation 57 of 98 frames drew
   it where the frame before had, the worst moving 6.1 times what its time
   asked; with it, none of 101 did, the worst at 1.005 times.
6. **The draw.** The backend renders the scene (below), and over it,
   after the post chain, the engine's overlay: the text and rectangles
   the frame's scripts asked for (`ae3d.hud`, [ui.md](ui.md)), which
   are then cleared for the next frame.
7. **`late_update`** after the draw, for anything that wants the picture:
   reading the frame back, recording, the agent channel's snapshot.

A phase left null is not taken part in. `AE3D_FRAMES=n` stops the loop
after `n` frames, which is what makes every example a smoke test.

## The renderers

`ae3d.core` defines the scene types -- models, meshes, materials, lights,
the camera -- and a `Backend` vtable. Two backends implement it:

- **`ae3d.vulkan`** (Vulkan, the default), the renderer the engine is built
  toward: shadow pass, camera-depth prepass, sky, opaque, occlusion,
  transparent and post, with ray queries where the device has them, the
  crowd sorted by compute and drawn through indirect commands, DLSS
  through Streamline.
- **`ae3d.gl`** (OpenGL 4.1 core), kept at parity: `tests/test_backend_parity`
  draws the same scene through both and holds them to 0.7% of channels.

Which one runs is a constructor argument (`engine.new_with`) or
`AE3D_API=opengl`; nothing else in a program changes. The GLSL lives in
`ae3d.shaders`, and `tools/generate_shaders.ae` derives the Vulkan
SPIR-V and the uniform block layout from it, so one source feeds both
(`ci.sh` fails if the derived files are stale). DirectX 12 and Metal are on
the roadmap as further implementations of the same vtable
([#311](https://github.com/nicolas-maman/ae3d/issues/311),
[#312](https://github.com/nicolas-maman/ae3d/issues/312)). What each pass
does and why is [rendering.md](rendering.md).

## The job pool

`ae3d.jobs` is one scheduler for everything a frame spreads over the
cores: the horde's passes, the flow field's steer and
the physics world's stages. The scheduler is aephysics's (Box3D's
`scheduler.c` in Aether: threads made once, waiting on a semaphore, tasks
claimed by compare-and-swap, the calling thread helping while it waits),
and the physics world is lent it rather than making its own, so the engine
has one set of worker threads and not one per subsystem competing for the
same cores. `AE3D_JOBS=n` sets the count; the default is the machine's.
The pool is the program's: each engine holds it from `engine.new` to
`engine.free`, and it ends when the last one lets go, so one of two engines
can be freed while the other's world steps. A program that calls `jobs.start`
itself calls `jobs.stop` as many times.

A pass is `jobs.parallel_for(body, count, grain, context)`: blocks of at
least `grain` items claimed by workers and the calling thread alike, the
body told which worker it is on so per-worker scratch needs no lock.
`parallel_for_fixed` cuts the range into a fixed number of runs for passes
that index a slot by their run (the tier sort). Every pass is written so
that one thread and many give the same answer; the tests run at both.

`jobs.submit` hands one piece of work to the background and `jobs.wait`
collects it. Work that no worker has come to by then is done by the thread
that waits: a pipeline or a texture that keeps a worker for seconds stands
before nobody's sound.

### A frame recorded by several threads

A Vulkan frame is thousands of calls that say what to draw, and each needs its
pipeline, its material and its words of the uniform block found first. The
passes with the most draws are spread over the pool (#2171): the opaque one,
the depth before it, the transparent one and the shadows' maps.

A pass's draws are listed first, in the order they are drawn in, each with
what it weighs. The list is then cut into pieces of about the same weight, and
each piece is recorded into a command buffer of its own, which the frame's
buffer runs in the list's order. The device is given the same draws in the
same order however many threads there are, so the picture is the same to the
bit and so are the counts of draws and binds
(`tests/test_passes_apart`).

What a draw is recorded through is kept once for each lane (`ae3d.vklanes`):
the block being filled and the ring it is copied to, the pipeline, material
and buffers bound last, the descriptor pools. The frame's own thread is lane 0.
It alone draws what makes something as it goes or takes the next place of a
shared buffer: crowds, runs of merged models, water, stand-ins, pose banks,
meshes cut by cluster, a material's first draw. Those stay in their place among
the pieces.

`vulkan.set_passes_apart(false)`, or `AE3D_PASSES_APART=0`, records everything
on the frame's own thread; so does a pool of one thread.
`benchmarks/bench_record` times both ([performance.md](performance.md)).

## The modules

One directory a module under `src/ae3d/`, each with a header comment that
says what it is for and why it is shaped as it is.

| Area | Modules |
|---|---|
| Foundation | `core` (linear algebra, scene types, camera, the backend vtable), `platform` (the window, input and timing, over GLFW called directly), `engine` (the loop, behaviours, the window), `loading` (how far a start has come), `behaviour` (game objects and components), `input` (actions and axes), `jobs` (the pool), `viewpoint` (where the camera may stand -- a sphere the scene's static geometry keeps out -- and where it stands to frame something) |
| Rendering | `vulkan`, `gl`, `glapi` (the GL entry points), `glpass` (a quoted shader drawn, or run for its numbers, in any OpenGL context), `vkpass` (the same on Vulkan, in a toolkit's window, in images shared with it, or in none), `mtlpass` (and on Metal), `vkwindow` (a GLFW window's handle for a surface), `capture` (a GL frame read back), `vkdevice` (the loader, the instance, the surface and the device), `vkframe` (the frame: its passes, its draws, its post chain, DLSS, the submit), `vktargets` (what the frame draws into), `vkpipes` (the pipelines), `vkorder` (the graphics pipelines made over the job pool, a start's together, others while frames go on), `vklanes` (several threads recording one frame: a lane and its command buffers each), `spirvcut` (a pixel shader without the outputs a device has no place for), `vkdesc` (the uniform blocks and the descriptor sets), `vkmeter` (the frame's light), `vkreadback` (a frame read back, offscreen or captured), `vktexture` (textures made and uploaded, and their table), `blocks` (a picture's levels made and packed into BC7 by the device; `blockkernels_spirv` and `blockkernels_native` are generated from it), `vkmesh` (meshes uploaded, geometry many models share uploaded once, and the instance streams), `vkrays` (the acceleration structures the shadow rays trace, and the skinned figures posed into them each frame), `vkcrowd` (a crowd sorted on the device), `vkoverlay` (the HUD recorded into the frame), `vkbetween` (frames made between the drawn ones), `vkover` (hot air and a lens's water between the eye and the frame), `television` (the frame as an analogue signal: its systems, fields, filters and faults), `vktelevision` (the images its passes draw in), `ranges` (where pieces lie in a space, with no device: the arithmetic of a memory allocator), `vkmemory` (the device's memory, asked for in blocks and laid out by `ranges`: [performance.md](performance.md#device-memory-comes-in-blocks)), `vkhost` (their buffers, images and command buffers; the thirteen on contrib.vulkan.vk), `shaders` (the GLSL), `vkscene` and `vkspirv` (generated: the uniform block's offsets, the SPIR-V), `rendering` (shading presets), `lightgrid` (the lamps cut into the view's clusters, for both renderers), `airgrid` (the soft particles in the air as a grid of how much light they stop, for a mirror's rays), `cascades` (the key light's shadow in cascades a moving camera does not move), `lampshadows` (each lamp's own shadow, a cube of maps in an atlas, drawn in a static and a moving layer), `shelter` (what stands over the rain and the snow: tiles of a depth map seen along the way they fall) and `vkshelter` (its images on Vulkan), `offscreen` (a frame to a buffer), `sky` (the sun by the hour), `cloudnoise` (the clouds' textures), `water` (a Gerstner sea), `weather` (rain, snow, dust, storm), `lens` (water and dirt on a visor, a windscreen or a camera's glass), `topcoat` (surfaces laid over a model's own by a mask written at run time) |
| In a toolkit's window | `ae3dui.panel`, a package of its own beside ae3d: a quoted shader in an aether-ui panel by `mtlpass` or `vkpass`, the way chosen. It alone imports aether-ui, and nothing imports it |
| Geometry and assets | `geometry` (the mesh and instance stores the renderers read), `posing` (bone palettes, pose banks), `loader` (OBJ, primitives: [shapes.md](shapes.md)), `gltf`, `figure` (an animated glTF figure as one game object, and its scene record), `assets` (the Blender export), `blob` (a file as bytes), `picture` (an image file as RGBA: PNG, JPEG, TGA, BMP, and images registered by name), `jpeg` (its JPEG decoder), `inflate` (its PNG's deflate), `png` (a frame as a file), `noise`, `voxel`, `terrain`, `raycast`, `skin`, `anim`, `ik`, `glyphs` (a TrueType font, and its glyphs as a distance-field atlas; [ui.md](ui.md)) |
| Game UI | `hud` (text and rectangles over the frame in the window's pixels, drawn by both renderers; [ui.md](ui.md)) |
| Simulation | `physics` (aephysics in the loop: bodies, ragdolls, vehicles, the character controller), `buoyancy` (bodies floating on the Gerstner sea), `granular` (sand and water made of grains and drops, among the bodies), `ripples` (the small waves they make), `shallow` (water over the ground: floods, rivers, run-up), `motion` (the active ragdoll: muscles, balance, the protective fall, getting up), `falls` (recorded falls read for a knocked figure to go down by), `handover` (a horde's struck zombies handed to a pool of active ragdolls and taken back), `crowd` (pose banks, the device crowd), `horde` (the crowd's kernels), `nav` (the flow field), `ecs` (dense columns for crowds too large to be objects) |
| Multiplayer | `net` (transports -- loopback, TCP, UDP -- snapshots quantised and sent as deltas against what each client acknowledged, relevance and a budget a client, prediction and reconciliation, events, objects created mid-game), `netudp` (a connection over UDP: handshake, acknowledgements, a reliable ordered channel, unreliable channels, fragments, the link simulated), `nethorde` (the horde simulated on every peer, not sent; its zombies handed over and given back as inputs), `nethandover` (struck zombies handed to active ragdolls the host simulates and every client draws), `netanim` (a character's inputs and events streamed, every peer evaluating the same graph from them; drift found by a compact state and eased out) |
| Tooling | `agent` (the channel's requests), `channel` (its socket and thread), `probe` (the channel, asking side), `replay` (a recorded session asked again), `script` (a script as a shared library), `scene` (scene files), `persist` (save games: slots, ids, migrations), `history` (undo) |

## What is still C, and why

The engine is written in Aether. `native/` holds the C that remains --
the platform's and DLSS's -- and each folder is there for one reason,
stated in [native/README.md](../native/README.md):

| Folder | Why |
|---|---|
| `platform/` | the crash handler (a signal handler may call only what is async-signal-safe, and it is installed when the library loads), and the Objective-C surface MoltenVK draws into on macOS |
| `dlss/` | the Streamline SDK's interface is C++ |

What was C for any other reason has moved to Aether, each port measured
against the C it replaced in the same run on the same machine: both
renderers -- OpenGL's calls, its GL entry points and its offscreen
context, and Vulkan whole, on contrib.vulkan.vk, every step drawing the
same numbers in `tests/test_backend_parity` channel for channel (#398,
#402) -- the mesh and instance stores and the door their loops reach the
job pool through, the crowd's kernels (`ae3d.horde`: half a million separated in
51.4 ms against the C's 51.5), the flow field (`ae3d.nav`: the flood 8.2 ms
against 8.3), the weather's particles, the clouds' noise (the weather map
byte for byte the same, the shape within one count in 22 texels of a
million), the PNG writer, the file reader, the script loader, the
channel's asking side (a request and its answer 359 ms against 356), the
window, input and timing layer, which calls GLFW itself, and the image
decoders (`ae3d.picture`, `ae3d.jpeg`, `ae3d.inflate`: every image in the
repository and 87 fixtures the same bytes stb_image gave; a 2048 x 2048
PNG in 62 ms against 63, a 2048 x 2048 JPEG in 34 ms against stb's SSE2
path's 20, as fast as its scalar one's 37), and the compressor
(`ae3d.deflate`, with `ae3d.checksum`: the PNGs and the scene's mesh
files, zlib and gzip framed, within 0.3% of the size zlib makes and read
by zlib's own inflate).

There is no C API left to declare: the Aether modules bind the few entry
points in `native/` by `extern` directly. Every C file compiles under
`-Wall -Wextra -Werror` on all three platforms, and `ci.sh` compiles each
one alone to prove it.

## Dependencies

- [Aether](https://github.com/aether-lang-dev/aether), the language and
  its standard library (`std.list`, `std.heap`, `std.tcp`, `std.dl`,
  `std.worker`, ...).
- [aephysics](https://github.com/aether-lang-dev/aephysics), the physics
  engine, as the submodule `deps/aephysics`; its scheduler is the engine's
  pool.
- GLFW for the window, the Vulkan loader at run time; Streamline when
  DLSS is built in. Compression is the engine's own (`ae3d.deflate`,
  `ae3d.inflate`); `std.zlib` is only what `tests/test_deflate.ae` holds
  them to. The editor adds [aether-ui](https://github.com/aether-lang-dev/aether-ui).

## Where a design decision lives

The reasoning is kept next to the thing it explains: a module's header
comment says why the module has the shape it has; a feature's page in
[rendering.md](rendering.md) says what it costs and what it was measured
against; a pull request's description says what changed and what proved
it. When a decision is about the language rather than the engine, it is in
[writing-aether.md](writing-aether.md).
