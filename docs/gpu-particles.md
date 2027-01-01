# Particles on the GPU

Fountains, smoke, sparks off a grinder, fireflies, snow, dust shed from a
statue: hundreds of thousands of particles at once, born, moved and drawn by
kernels on the GPU. They are the engine's own particles (`ae3d.particles`):
the same emitter, the same setters and the same look, with one more line,
`gpu(true)`.

```aether,fragment
import ae3d.particles

sparks = particles.emitter(e, 25000) {
    gpu(true)                              // the kernels' path
    position(4.0, 1.0, 3.0)
    direction(1.0, 0.4, 0.0, 25.0)         // the way out, and the cone's half angle in degrees
    rate(12000.0)                          // a second
    speed(5.0, 11.0)
    life(0.4, 1.2)
    gravity(0.0, 0.0 - 9.81, 0.0)
    drag(0.3)
    ground(0.0)
    land(particles.LAND_BOUNCE, 0.35, 0.3) // bounce at 35% of its speed, lose 30% along the ground
    size(0.02, 0.01)
    stretch(0.02)                          // drawn as long as 20 ms of its flight
    colour_over_life(0.0, 1.0, 1.0, 1.0, 1.0)
    colour_over_life(1.0, 0.45, 1.0, 1.0, 0.0)
}
particles.set_heat(sparks, 2300.0)         // the CPU emitter's look setters work as before
particles.burst(sparks, 500)               // and its bursts

smoke = particles.emitter(e, 12000) {
    gpu(true)
    disc(0.3)                              // born anywhere on a level disc
    rate(2400.0)
    life(4.0, 5.0)
    drag(0.6)
    wind(1.0)                              // carried by the world's wind and its gusts
    turbulence(1.5, 0.6)                   // curl noise: 1.5 m/s^2, eddies about 1/0.6 m across
    size_over_life(0.0, 0.25)
    size_over_life(1.0, 1.6)
    colour_over_life(0.1, 0.32, 0.31, 0.3, 0.35)
    colour_over_life(1.0, 0.5, 0.5, 0.5, 0.0)
    blend(core.BLEND_ALPHA)
    soft(0.5)
    sorted(true)                           // far first, for the alpha
}
```

Every setter in the block is also a plain call on the emitter:
`particles.rate(smoke, 100.0)`, `particles.turbulence(smoke, 2.0, 0.5)`.
`examples/gpu_particles.ae` has six effects: a fountain, chimney smoke,
grinder sparks, fireflies, snow and dust off a statue, 70,000 slots by
default (`AE3D_PARTICLES=100` for 140,000, a percentage).

## Where it runs

- **Vulkan:** under the Vulkan renderer the kernels run on the device at the
  start of each frame, before any pass, recorded into the frame's own
  command buffer: the fixed steps since the last frame, each a dispatch, then
  the sort if there is one, then the points. They write the points straight
  into a buffer the frame draws as the model's point instances, so nothing
  of a particle crosses to the CPU and the frame waits on nothing.
- **OpenGL, and anywhere without a device:** the same kernels run natively
  on the CPU, over every core (`ae3d.jobs`), at each fixed step, into the
  model's own points, which the renderer sends as it sends any. The engine's
  OpenGL backend is 4.1, which has no compute (virgl on this machine offers
  4.3, but macOS stops at 4.1, and the backend is written to it), so this is
  its path; it draws the same particles, slower.
- `device(1)` asks for the device even without the Vulkan renderer (a test,
  a headless tool: `ae3d.vkcompute` opens a device of its own); `device(0)`
  keeps an emitter on the CPU; `device(-1)`, the default, is the device under
  the Vulkan renderer and the CPU otherwise. `particles.on_device(em)` says
  which it took, at its first step.

Both run one source. The kernels are Aether `quote`s
(`src/ae3d/particlekernels`), made into SPIR-V and into native Aether by
`tools/particle_kernels_gen.ae` (`ae3d.particlekernels_spirv`,
`ae3d.particlekernels_native`), as any program's kernels are
([compute.md](compute.md)). Run it after changing them:

```
./build.sh tools/particle_kernels_gen.ae && PATH=$HOME/.cache/ae3d/glslang-16.6.0/bin:$PATH ./build/particle_kernels_gen
```

`tests/test_gpu_particles.ae` fails when either is stale.

## The same particles on both, from a seed

An emitter is a ring of `capacity` slots. Every particle it makes has a
number, and particle n is born into slot n mod capacity, over whatever was
there: the oldest. A step's births are a range of numbers the CPU counts
(the rate's share of the step, owed fractions carried as the CPU emitter
carries them, and the bursts asked for since the last step), so each slot
knows on its own whether it is born into: there is no counter, no atomic
and no compaction, and the result does not depend on how many threads ran
it or in what order. A particle's chances (where on its shape, which way,
how fast, how long it lives, its size, its spin) are a hash of its number and
the emitter's seed, whole-word integer arithmetic made into floats exactly,
so the device and the CPU draw the same ones to the bit. Then it moves in
single floats on both: on the device within a few units in the last place
of the CPU (the order of the arithmetic is the same; Vulkan may fuse a
multiply and an add, and its `sin`, `sqrt` and division are within an ulp
or two).

What the test holds it to, one second of 2000 a second with every force on
(turbulence, an attractor, a swirl, drag, bounces on the ground, the size
and colour curves, stretch and the sort): the same slots alive on the device
as on the CPU and drawn in the same far-first order, and:

| Device | Worst position | Worst velocity | Worst size, colour, alpha, age, stretch |
|---|---|---|---|
| lavapipe (llvmpipe 15) | 1.8e-6 m | 3.8e-6 m/s | 4.8e-7 |
| Venus (Intel ADL GT2 under virtio-gpu) | 1.6e-4 m | 2.7e-4 m/s | 2.9e-5 |

Venus is further off because its compiler fuses and reorders more (and its
`sin`, `cos` and `pow` are the hardware's); a second's turbulence and
bounces carry that from ulps to a tenth of a millimetre. The test holds it
to 2 mm. The drawn frames: the same sparks and sorted smoke, Vulkan from the
device's points and OpenGL from the CPU's, are 0.10 (lavapipe) and 0.02
(Venus) levels apart on average out of 255.

## What an emitter is

The CPU emitter's settings, all of which the kernels' path reads the same
way: `position`, `direction` (and its cone), `rate`, `life`, `speed`,
`gravity`, `drag`, `size` (start and end), `colour` and its colour keys
(`colour_over_life`, alias of `add_color_key`), `spin`, `stretch`, `seed`,
`set_area` (a disc), `ground`, `burst`, and the look: `blend` (opaque, alpha,
added), `set_opacity` (a share of whatever alpha the particles have, for
what fades them from outside), `glow`, `soft`, `texture` and its flipbook, `set_fire`, `set_heat`,
`set_smoke`, `set_books` (the texture's frames are several flipbooks one after
the other, and each particle plays one), `set_light`, `set_haze`, and two of
the builder's: `size_vary(share)`, each its own size, up to that share larger
or smaller, and `wind(share)`, carried by the world's wind (`engine.set_wind`)
and its gusts, the same gust field the grass and trees sway in. Drag is what
carries them: a particle with no drag feels no wind (#1948). `set_trail` is the CPU path's only: an
emitter on the kernels is born where it is. `set_birth_opacity(em, share)`
also requires the CPU emitter and returns false on the kernels. It captures
each new particle's alpha keys at the given strength (0 to 1). Later key
changes still affect its RGB. `set_opacity` fades all particles on both paths.

What the kernels' path adds:

| Setter | What it does |
|---|---|
| `gpu(on)` | The kernels' path (true) or the CPU emitter (false, the default). |
| `device(mode)` | 1 the device, 0 the CPU, -1 (default) the device under the Vulkan renderer. |
| `sphere(radius, hollow)` | Born in a ball about the position, or on its skin. |
| `box(x, y, z)` | Born in a box of those half extents. |
| `disc(radius)` | On a level disc (as `set_area`). |
| `mesh_surface(model)` | On a model's surface as it stands, evenly by area (its triangles taken once, moved by its matrix). |
| `path_point(x, y, z)`, `path_radius(m)` | Along a polyline, evenly by length, in a ball of `path_radius` about it. |
| `along_ribbon(ribbon, lift)` | Along an `ae3d.ribbons` ribbon as it lies, over its ground. |
| `outward(on)` | Thrown along the shape's normal where born (a ball's radius, a face's normal), in the cone about it. |
| `size_over_life(t, metres)` | A size curve, up to 8 keys; with none, `size`'s start and end. |
| `turbulence(strength, scale)`, `turbulence_speed(m/s)` | Curl noise: a flow with no sources or sinks, so the particles swirl and never bunch up. |
| `attractor(x, y, z, reach, strength)` | Pulled toward a point (pushed away below 0), falling off to nothing at its reach. |
| `swirl(x, y, z, reach, strength)` | Pushed round the upright line through a point. |
| `pushers(strength)` | Pushed away by the world's pushers ([pushers.md](pushers.md)): a walker through the snow, a car through the smoke. |
| `land(mode, bounce, friction)` | At the `ground`: `LAND_DIE`, `LAND_BOUNCE` or `LAND_STOP` (lie there until the life is over). |
| `sorted(on)` | Drawn far first every frame, for alpha blending: a bitonic sort on the device, a merge sort on the CPU. |
| `eye(x, y, z)` | The eye to stretch and sort by where the engine has no camera. |

Reading back, for a test or a game: `alive(em)`, `spawned(em)`,
`particle_position(em, slot)`, `particle_velocity(em, slot)`, `slot_alive`,
`slot_age`, `slot_life`, `slot_bounces`, and the buffers whole,
`kernel_state(em)` and `kernel_points(em)`. On the device each of these waits
for the frames in flight first, so a game does not call them every frame.

## What was reused, and what is new

- **The emitter** is `ae3d.particles`' own: the kernels' path is a part of
  it (`gpu(true)`), not a second system. Its look is untouched: the
  particles are drawn as the CPU emitter's are, a full billboard for each
  point instance, by the lit shaders' point path, with their flipbook,
  soft edges, blend, fire and heat. The kernels write the twelve floats of
  a point instance (`geometry.POINT_FLOATS`), so the renderers cannot tell
  them apart; the Vulkan renderer only binds the kernels' buffer as the
  stream (`Model.device_points`, `vkmesh.borrow_points`) and leaves it out of
  the frustum cull, as it does a device crowd.
- **The kernels** are `ae3d.gpu` kernels and run through `ae3d.vkcompute`,
  which gained a frame mode: `record_begin(commands, slot)` and `record_end()`
  record dispatches into a frame's command buffer, with the barriers before
  (the frames before done drawing the stream) and after (the stream the
  vertex stage's), their params from an arena per frame slot. `ae3d.vkframe`
  gained begin hooks (`add_begin_hook`) to record them before any pass.
- **The wind** is the world's (`core.wind_*`), and its gusts are the lit
  shaders' own gust noise (`cloud_noise2`, now exported), so smoke and the
  grass under it lean in the same gust.
- **The pushers** are core's list, read as the grass reads it.
- **Ribbons** give a path their points.
- **New:** shapes, curl noise, attractors and swirls, the size curve, bounce
  and stop, the sort, and the ring of numbered slots that lets a kernel be
  born into without counting.

What the kernels' path does not do, which the CPU emitter does: land on the
physics' static world (`physics.ray_static_hit`) and say where each one
landed (`on_land`). Its ground is a plane; collision against the depth
buffer, which would need the frame's depth read in a kernel (kernels read
buffers, not textures), is not done.

The CPU emitter's landing is exact and cheap where its particles drift in
the open (#1664). Each particle keeps a sphere the static world was found
free of (`physics.static_sphere_free`, tested against the shapes, a mesh's
triangles too) and casts no ray while a step's move stays inside it: a
segment between two points of a sphere stays in it, so every landing the
rays found is still found, to the bit (test_particles' spray). A sphere is
as wide as the particle can go in `set_free_ahead` seconds (0.5; its speed
spent as drag spends it, gravity on top) and at most twice the last it
kept. Near a surface, where none is free, it casts its rays and looks
again 8 steps on. The static world's version moving on forgets them all.
`set_free_ahead(em, 0.0)` casts a ray every step, as before; `rays(em)` and
`looks(em)` count both.

| Paddock's spray repro, 96 emitters, 400 boxes, 300 frames | particles' fixed update a frame |
|---|---|
| a ray every step (main) | 3.28, 3.36 ms |
| free spheres | 1.14, 1.13 ms |
| no static collisions | 0.80, 0.86 ms |

So the collisions' share goes from 2.5 to 0.31 ms (RTX 4070 Ti box, ae3d's
optimised build, `AE3D_TICK=60`).

## What it costs

`tests/test_gpu_particles.ae` with `AE3D_PARTICLE_COST=1` times one step
of an emitter with turbulence, gravity and the colour curve at a count,
unsorted and sorted, on the device and natively (a run of steps, each
waited for; on the device the step, the sort and the points are one
submission), and then whole frames of a renderer drawing that many, every
particle alive, stepped once a frame (320 x 180, the step recorded into the
frame on Vulkan, the renderer waited for at the end). This machine (an Intel
Alder Lake Chromebook under Crostini, shared with three other agents' builds
at a load of about 15, so the numbers are noisy), milliseconds:

A step on its own:

| Particles | CPU | CPU sorted | lavapipe | lavapipe sorted | Venus | Venus sorted |
|---|---|---|---|---|---|---|
| 10,000 | 7.2 | 6.9 | 7.4 | 90 | 11.6 | 15.5 |
| 50,000 | 15 | 52 | 48 | 233 | 10.1 | 23.5 |
| 100,000 | 65 | 146 | 52 | 477 | 4.3 | 31 |
| 250,000 | 106 | 276 | 194 | 2083 | 6.6 | 25 |

A whole frame, added and sorted-alpha particles:

| Particles | OpenGL (CPU kernels) | OpenGL sorted | lavapipe | lavapipe sorted | Venus | Venus sorted |
|---|---|---|---|---|---|---|
| 0 | 3.2 | 3.2 | 6.9 | 8.5 | 4.1 | 4.9 |
| 10,000 | 13 | 18 | 92 | 214 | 4.9 | 67 (a stall: noise) |
| 50,000 | 24 | 45 | 1553 | 1580 | 6.7 | 37 |
| 100,000 | 54 | 70 | 1817 | 3375 | 12.8 | 11.1 |
| 250,000 | 114 | 355 | 7346 | 7741 | 13.9 | 28 |

On Venus a quarter of a million particles costs about 10 ms a frame over
an empty one; on OpenGL the native kernels over the job pool, what that
path pays, about 0.4 ms per thousand. The CPU's columns are the same
native kernels, so what OpenGL's frames cost is mostly them. lavapipe is the CPU emulating a GPU
on one thread (`LP_NUM_THREADS=0`, as the suites run it): its frames are
the rasterising of a quarter of a million blended quads, and its sort (136
dispatches at 100,000, a bitonic sort's log^2 passes) is where its steps
suffer most. Sort only what needs it (alpha blending). The device's step
times are a run each, submitted and waited for, so they carry a round trip
through virtio-gpu; in a frame the step is recorded with the draws and the
frame waits for nothing.

`examples/gpu_particles.ae` at 140,000 slots (`AE3D_PARTICLES=100`): 10 frames at 960 x 540 with
4x MSAA in 169 s on lavapipe (one thread) and in 12 s on OpenGL (virgl,
native kernels), wall clock including start-up. (Venus has no swapchain
here, so the example's window cannot run on it; the suite's offscreen
frames above are Venus's.)
