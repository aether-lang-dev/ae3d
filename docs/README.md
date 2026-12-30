# ae3d documentation

The engine's documentation, one page a subject, each written to be read
on its own and each holding to the same rule as the code: a claim is a
number, a command or a file the reader can check. The [README](../README.md)
at the root is the front page; this is the map.

## Reading order

| Page | What it answers |
|---|---|
| [Architecture](architecture.md) | How the engine is put together: the modules, the frame, the two renderers, the job pool, what is still C and why |
| [Building](building.md) | Toolchain, dependencies per platform, `build.sh`, `ci.sh`, the editor's build, the shader generator, the environment variables every program honours |
| [Rendering](rendering.md) | Every rendering feature, with the reasoning and the measurement behind each: shading, shadows, ray queries, DLSS, impostors, the crowd sorted on the device |
| [Physics](physics.md) | `ae3d.physics` over aephysics: rigidbodies, colliders, ragdolls, vehicles, racing cars on Pacejka tyres, hit events; the four reference scenes and the driven street |
| [Crowds and navigation](crowds.md) | Pose banks, the horde's kernels, the flow field, the ECS, the job pool the simulation runs on |
| [The asset pipeline](pipeline.md) | Blender to engine: the exporter, the manifest, the critique, glTF from anywhere |
| [The agent channel](agent.md) | The JSON channel a program, a test or an AI agent drives a running scene through |
| [Audio](audio.md) | `ae3d.audio`: sources on game objects, the listener, distance, pan and Doppler, buses and ducking, held to numbers through a headless mix |
| [Sound made as it is heard](audio-dsp.md) | `ae3d.dsp` and `ae3d.synth`: oscillators, noise, filters, envelopes and modulators; voices, buses with delay, reverb, compression and limiting; placed in the world; live parameters that glide; the trailing-block form `synth.voice(m, bus) { saw(110.0) lowpass(800.0) adsr(...) }`; offline and on the device |
| [Motion](motion/README.md) | How a figure moves, layer by layer (#853, #1027): [getting a figure moving](motion/getting-started.md), [clips and retargeting](motion/clips.md), [the animator and its graph](motion/animator.md), [IK](motion/ikrig.md), [held items](motion/items.md), [the mover and the character](motion/character.md), [physical animation](motion/physical.md), [networking motion](motion/networking.md), [performance](motion/performance.md), [measuring motion](motion/measuring.md), [engine and game](motion/engine-and-game.md); every example built by `ci.sh` |
| [Networking](networking.md) | `ae3d.net`: a host and its clients, the transports (loopback with simulated conditions, TCP), replication and interpolation, and the numbers they are held to |
| [Components](components.md) | Game objects as their components, the scene as an object: the registry of kinds the inspector, the scene file and the agent read, and the engine's own kinds |
| [Shapes](shapes.md) | `ae3d.loader`'s meshes made in code: the cube, sphere, wheel cylinder, capsule and flat ones, and the three.js shapes -- cone, tapered cylinder, disc, ring, torus, tube along a path, lathe, extruded outline, rounded box, the platonic solids -- and what each is held to |
| [Scenes in code](scenes-in-code.md) | `ae3d.scenedsl`: a scene written as nested builders, nesting the hierarchy; placing it; the editor writing every saved scene as that code, and the test that holds code and file to one scene |
| [Props placed by rule](scatter.md) | `ae3d.scatter` (#918): a district's props from tagged areas, roads, places kept clear and palettes, the same from a seed on every machine; one instanced model per prop; the scatter file; what it costs |
| [Wind, grass and cloud shadows](wind-and-grass.md) | One wind over the world that trees, grass and cloth sway in, in every pass (#1142); a ground cover of blades made on the GPU from a map, with clearings, levels of detail and a budget (#1141); cloud shadows at the ground's scale (#1127); what each costs |
| [Streaming a world](streaming.md) | `ae3d.worldbake` and `ae3d.stream` (#917): a world cut into cells and their far stand-ins, the cells loaded on workers around the camera and the players and let go behind them, a cell's states, its budget, what it holds, and the `stream.cells` op |
| [The editor](editor.md) | The scene editor: panels, controls, undo, scene files, how the viewport is drawn |
| [The game UI layer](ui.md) | Text and screen-space UI for a game: the TrueType reader, the distance-field glyph atlas, layout, and what they are held to |
| [Fonts past Latin-1 and rich text](fonts.md) | Character sets (Latin Extended, Greek, Cyrillic, punctuation) and codepoint ranges in the glyph atlas, fallback faces for what a face has not, and `<b>` `<i>` `<color>` `<icon>` markup wrapped in boxes and paragraphs, `hud.font(ui, path) { charset(...) fallback(...) }`, on Vulkan and OpenGL |
| [Shapes for HUDs and menus](hud-vector.md) | Rounded panels, strokes, gradients, arcs and rings, lines, paths and icons in the overlay, antialiased by distance in the fragment shader at any size and turn; clips, a transform, and the trailing-block form `ae3d.hudvg`, on Vulkan and OpenGL |
| [Performance](performance.md) | How a frame is measured, and where the frames are on the machine the numbers were taken on |
| [Testing and verification](testing.md) | The suites, the benchmarks, the critique, the frame budget, and how a scene is verified by number rather than by eye |
| [Graphics quality](quality.md) | One call for a quality menu, `engine.quality(e, QUALITY_LOW..ULTRA or AUTO) { quality_*(...) }`: MSAA, render scale, shadows, cascade size, lamp shadows and anisotropy set, the scene's occlusion, bloom, volumetric fog, reflections and probes' light allowed or held off; HIGH is a new engine to the pixel; AUTO by the device |
| [Instance uploads](instance-uploads.md) | A few copies of an instanced model changed send only those copies' bytes, merged into ranges, on Vulkan's ring and OpenGL's buffers, clusters kept when nothing moved; the bytes counted; frames the same as a whole send to the pixel |
| [Fog that thins with height](fog-height.md) | The distance fog whole below a base height and thinning exponentially above it, with a floor, so valleys hold their mist: `engine.set_fog_height`, a sky palette key's `fog_height`, `AE3D_FOG_HEIGHT`; off, every frame as before |
| [Settings](settings.md) | A game's options typed with defaults -- volumes, key bindings, sensitivity, graphics, language -- in a file in the player's configuration directory (XDG, Application Support, %APPDATA%), read forgivingly (a bad value is its default, a damaged file set aside), versioned with renames and migrations, written atomically, every change told to watchers, `settings.store("mygame") { number(...) key(...) }` |
| [Saving and loading](persistence.md) | `ae3d.persist`: save slots with pictures, saved off the frame; a system's own state (the bodies' motion); checkpoints and roll back; versions and migrations; what each costs |
| [Scripting](scripting.md) | A game's scripts: from an empty folder (`tools/new_game`) to a moving, tunable object; a struct's derived schema as its fields, the phases, collisions and triggers, building, the layout check, hot reload |
| [A program's canvas](canvas.md) | A program's own meshes drawn by its own `quote` shader pairs into a picture with depth, on Vulkan and OpenGL, or on the CPU over every core with the same pair as native code |
| [2D pages](scene2d.md) | `ae3d.scene2d`, `ae3d.pageshapes` and `ae3d.aevg`: a page of vector graphics as an ae2d scene (the package aether-ui draws with), or drawn in AeVG's words and clicked, over the frame or on a model in the world as its paint or its own light, pointed at by a ray; pictures baked from SVG with no loader in the engine |
| [Shaders in Aether](screen-pass.md) | A program's own `quote` shaders: a full-screen pass over every frame, sprites drawn by its shaders, the same shader run natively on the CPU, or drawn in a toolkit's window by OpenGL, Vulkan or Metal with nothing else of the engine |
| [Hooks in the lit shaders](lit-hooks.md) | A program's own vertex and surface hooks, written with `quote`, in the scene's lit, shadow and pick shaders: a field of wheat bent by the wind and by what walks through it, coloured by its ripeness, on Vulkan and OpenGL |
| [Pushers](pushers.md) | What moves through the plants bends them aside: a world list of pushers (a walker, a car, a blast) that the grass, models marked as foliage and a program's own lit hooks bend away from, on Vulkan and OpenGL, the plants standing again behind them over a recovery |
| [Creatures](creatures.md) | Flocks, herds, schools and wildlife: rigid bodies and parts drawn instanced, steered by Reynolds' behaviours over a hashed neighbour grid (`ae3d.steer`) and animated without a skeleton -- flapping, banking, grazing, striding, wagging -- the same from a seed, in the trailing-block form `creatures.flock(model, n) { ... }`; what it reuses of the crowds, nav and pushers |
| [Particles on the GPU](gpu-particles.md) | The engine's emitters on the kernels' path, `particles.emitter(e, n) { gpu(true) rate() life() speed() turbulence() colour_over_life() size_over_life() }`: born into a ring of numbered slots, moved and drawn by `quote` kernels on the Vulkan device at each frame's start, or natively on the CPU under OpenGL; shapes (ball, box, disc, mesh surface, path, ribbon), curl noise, the world's wind and pushers, attractors and swirls, ground bounce, size and colour curves, stretch, a far-first sort; held to the CPU's run on lavapipe and Venus, and what each count costs |
| [Wakes](wakes.md) | What moves through water stirs it: the world's pushers touching a body of water push rings into its ripples as they move, bob and drop in, and leave a Kelvin V at 19.47 degrees laid along their track over the waves, fading behind them; opt-in per body of water, `wakes.wakes(waves) { ... }`, on the CPU and the same each run |
| [Height fields](heightfields.md) | Terrain as a grid of heights, or a function of (x, z) sampled to one, colliding with bodies, wheels, characters, rays and overlaps as one aephysics height field collider rather than a triangle mesh, drawn from the same heights so the drawn triangles are the collided ones, `physics.heightfield(o, w, h, cell) { field_from_function(f, ctx) ... }`; its memory and cost against a mesh |
| [Overlap queries](overlap.md) | What a sphere, a box, a capsule or a cone (a sphere's sector: a swing, a blast, a view) touches in the physics world or among models and their instances, exact, nearest first in the same order everywhere, through layer masks and exclusions, into a list made once and reused, `overlap.overlaps(32) { ... }` and `physics.overlap_volume` |
| [Actions](actions.md) | What the player can do here and the HUD's prompt for it ("E — Open gate"): `ae3d.usable`'s actions, focused by reach, view, side, priority and line of sight, with a key held for a time, `usable.action(u, gate, "E", "Open gate") { ... }` |
| [The view-model](viewmodel.md) | What a first-person view holds -- hands, a tool, a weapon, a lantern -- drawn in front of the world on its own field of view and near plane (the foreground: a depth range and a matrix, no shader change), lit by the scene, carried by the camera with sway, bob, drift, a landing's dip, a recoil and eased poses, on Vulkan and OpenGL, `viewmodel.viewmodel(e) { ... }` |
| [The sky palette](sky-palette.md) | A day's colours by keyed hours -- the sun's colour and strength, the sky's tint, the fog, an ambient fill, a colour grade -- eased round the day over the engine's own sun and sky, three presets and a clock of its own, `skypalette.palette() { key(6.0) { ... } }` |
| [Ribbons](ribbons.md) | Paths and tracks on the ground: a line of points, authored or grown behind a model, made into a strip that follows the ground's height with soft edges, uvs along it, twin tracks and fading by age, alike on Vulkan and OpenGL, `ribbons.ribbon(width) { ... }` |
| [Taps shorter than a frame](input-latching.md) | Every key and mouse press and release counted between polls, so a tap or a click that goes down and up inside one frame is pressed that frame and released the next, a double tap inside a frame counts two (`input.press_count`), and the menus' clicks and keys are latched the same way |
| [Joysticks](joysticks.md) | Wheels, pedals, flight sticks and throttles, which no gamepad mapping knows: `ae3d.joystick` lists them by GUID and name, `input.bind_joystick_axis` and `bind_joystick_button` put them on actions, each axis has its range, inversion, deadzone and curve, a calibration pass finds them, a menu listens for what to bind, the settings keep it all by device, and `ae3d.haptics` gives back a wheel's torque and a pad's rumble |
| [Recording a clip](recording.md) | `ae3d.record` and `AE3D_RECORD`: a span of frames as numbered PNGs at a fixed 1 / fps, and the final mix rendered headless to `audio.wav`, sample-locked to them, for `ffmpeg` to join |
| [The game's clock](time.md) | Pause, slow motion, fast forward and a step at a time: one clock the engine runs every frame through (`engine.clock`), the fixed steps, clips, updates, wind, pushers and the shaders' time on the game's seconds, the input, menus, sound and `behaviour_real_time` ones on the real; eased ramps and bursts of bullet time `gametime.slow_motion(c, 0.15) { ... }`; at a scale of 1 the frames it drew before, to the pixel |
| [Kernels](compute.md) | Work for the GPU from one `quote`: kernels over float and int buffers chained on Vulkan compute, the same kernel native on the CPU, and how close the two are |
| [Small networks in shaders](neural.md) | `ae3d.neural`: a few dense layers with their weights as an asset, for a material, a texture set or a filter, worked out on the CPU and in any shader on any card to the same numbers, within a bound derived from the arithmetic |
| [Writing Aether in this engine](writing-aether.md) | The conventions and the language's edges the engine is written around |
| [The black hole](black-hole.md) | A worked example: Kerr geodesics per pixel, and what checking them taught the engine |

## Where things are

```
src/ae3d/     the engine, one module a directory (docs: architecture.md)
native/       the C that remains, by role: gpu/, image/, platform/, dlss/ (native/README.md)
deps/         aephysics, the physics engine, and ae2d, 2D scenes, as submodules
examples/     runnable scenes; examples/lib/ what they share
tests/        one program a suite, each printing its own verdict
benchmarks/   per-frame cost measured without a window
tools/        the agent client, the viewer, the critique, the bench, the bakers
scripts/      export, critique, perf, the build's platform and native halves
editor/       the scene editor
docs/         this
docs/images/  the pictures the pages and the README show
```

## Conventions

Every page states what a thing costs where a cost was measured, names the
machine, and quotes pairs taken in the same run. A feature that is not
measured is described as such. Numbers older than the code they describe
are dated.
