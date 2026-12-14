# ae3d

[![ci](https://github.com/aether-lang-dev/ae3d/actions/workflows/ci.yml/badge.svg)](https://github.com/aether-lang-dev/ae3d/actions/workflows/ci.yml)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**A 3D game engine for open worlds full of people, written in [Aether](https://github.com/aether-lang-dev/aether): streets and crowds, characters that move like people, physics, weather and multiplayer. Programs can drive it and check it.**

![A street of brick terraces at half past five, the low sun at its end, people walking the pavements and two talking by a door](docs/images/hero.jpg)

<sub>`examples/street_life`, an unedited Vulkan frame. Quaternius's CC0 people walk and talk on the animation pipeline: gaits retargeted from authored clips, feet held on the paving and kerbs, the light ray-traced.</sub>

ae3d draws with Vulkan or OpenGL behind one scene API, simulates with a physics engine of its own, animates people through a pipeline of retargeting, blending, IK and physical reactions, and puts half a million of them on screen as a crowd. A program, a test or an AI agent builds a scene through a control channel, reads back the frame it drew, and holds it to a number. It is the next generation of [Gopher3D](https://github.com/nicolas-maman/gopher3D), the same author's Go engine.

## Why ae3d

- **Every claim is a number.** Each feature ships with a test that measures it on the frame or the simulation, and scenes are judged from a sweep of camera positions, not one flattering still ([testing](docs/testing.md)).
- **Programs drive it.** `AE3D_AGENT=port` opens a JSON channel. Through it a program or an AI agent can:
  - change the scene, hold a frame, read its pixels, and trace a model from its Blender object to the pixels it landed on;
  - run the game until a condition holds (`frame.until "Player.Health.value < 50"`) and watch a value on the way there;
  - read the console with each line's frame and object;
  - ask the physics what touches what and the navigation how to walk from here to there;
  - rebuild a script and swap it into the running game, hearing the compiler's errors when it fails ([agent channel](docs/agent.md)).
- **One language, top to bottom.** The loop, the renderers, the physics and the crowd's kernels are Aether. The C that remains is listed with a reason for each ([native/README.md](native/README.md)).
- **Two renderers, one interface.** Vulkan by default and OpenGL at parity; one test draws the same scene through both and holds them within 0.7% of channels. DirectX 12 and Metal are next on the same interface.

## What's inside

**Characters and animation** ([docs](docs/motion/README.md))

![People walking a sunlit street toward the camera, others standing in pairs by the buildings](docs/images/street-life.gif)

- **One writer per figure.** The animator owns a figure's pose. A game sets speeds, parameters and states, never a bone, and can hand the figure to another writer (a ragdoll, a sit) and take it back without a pop.
- **Any humanoid.** Rigs named as UE5, Rigify, Mixamo or Quaternius's modular people map onto one layout. Clips are retargeted between bodies once and shared, and motion capture comes in from BVH (100STYLE) with its feet kept.
- **The graph:** 1D and 2D blend spaces synced on footfalls, inertialized transitions, aim offsets, masked and additive layers, motion matching, and a mover that starts, stops and turns on the spot in steps.
- **IK:**
  - knees and elbows held to their limits;
  - FABRIK chains and whole-body reach;
  - an aim spread up the spine, with both hands on a rifle;
  - feet on any ground: soles traced heel to toe on stairs and slopes, measured from the mesh where a rig has no toes.
- **Held to numbers on real people:**
  - from 1 to 6 m/s a planted toe slides under 1 mm, and 4.4 mm at 8 m/s ([ikrig](docs/motion/ikrig.md)), and the feet carry the ground at the speed asked within 1%;
  - on 0.2 m stairs and a 20° ramp no sole sinks 1 mm into the ground;
  - a change of gait turns no joint 2% faster than the clips themselves do.
- **Active ragdolls** on any figure, struck and recovering ([physical animation](docs/motion/physical.md)). Physical animation and get-ups into matched clips are under way ([#853](https://github.com/aether-lang-dev/ae3d/issues/853)).

**Rendering** ([docs](docs/rendering.md))
- Physically based materials, sixteen lights a frame from any number, normal maps, texel-snapped shadow maps.
- Global illumination: DDGI probes traced on the GPU where it can trace, and the sky's own light elsewhere.
- Ray-traced shadows and ambient occlusion through Vulkan ray queries, screen-space reflections, SSAO.
- MSAA, TAA, DLSS and a spatial upscaler; HDR with bloom and ACES; depth of field; environment maps from HDR and EXR files.
- A sky by the hour with volumetric clouds, weather (rain, snow, dust, storm), and a Gerstner sea with caustics.
- A day's colours from keyed hours: the sun, the sky's tint, the fog, an ambient fill and a colour grade eased round the day, with presets ([sky palette](docs/sky-palette.md)); and what a first-person view holds, drawn in front of the world on its own lens with sway, bob and recoil ([view-model](docs/viewmodel.md)).
- Shaders written in Aether with `quote`, ae3d's own and a program's: a full-screen pass of the program's drawn over every frame, and its own shaders drawn as sprites in rectangles of it, on Vulkan and OpenGL ([screen pass](docs/screen-pass.md)); and its own meshes drawn by its own shader pairs into a canvas with depth, on the GPU or on the CPU over every core with the same pair as native code ([canvas](docs/canvas.md)).
- Kernels: compute written as `quote`s, run on the GPU through Vulkan compute, chained a run at a time, and the same source compiled natively for the CPU, held to the GPU within a few units in the last place ([kernels](docs/compute.md)).

**Worlds** ([streaming](docs/streaming.md), [props by rule](docs/scatter.md))

![A city of brick terraces from above in the late afternoon, looking down its middle street: damp roads catch the sky, lit windows near the camera, block after block on both sides into the haze](docs/images/open-world.jpg)

<sub>`examples/open_world` with `AE3D_CITY=16x12`: the street's block laid out as a city of 192 blocks (1.3 by 0.5 km, 36,879 models), baked into 372 cells and streamed around the camera. The near cells are the block as modelled. Past 150 m each cell is a stand-in, out to 1.4 km: one simplified model with its textures' colours baked in. An unedited Vulkan frame.</sub>

- **Larger than memory.** A world is cut into cells, each with a far stand-in. Cells load on worker threads around the camera and every player and attach within a per-frame budget. Their colliders and walkers' blockers come and go with them. A 30 m/s drive never finds a near cell missing, and streaming adds under 2 ms to the 99th-percentile frame of one with everything loaded.
- **Props by rule.** Street clutter, vegetation and debris are placed from tagged areas, roads, slopes and spacing, the same from a seed on every machine, with one instanced draw per prop.
- **Copies culled by cluster.** A prop laid over a whole map is cut into clusters of nearby copies. Each camera and shadow tile draws only the clusters it reaches. At 600 tiles the scene pass falls from 30 ms to 7.6 ms and the shadows from 19 ms to 2.2 ms.

**Physics** ([docs](docs/physics.md))
- [aephysics](https://github.com/aether-lang-dev/aephysics), a rigid body engine on Box3D's design written in Aether: hulls, meshes, every joint, ragdolls that wear a skinned figure, vehicles, continuous collision, and a parallel step identical to the bit at any thread count.
- Racing tyres that heat as two bodies, a tread over a carcass that stores the heat of its flexing (West and Limebeer 2022), so a hard stop or a fast corner shows in the tread while the carcass barely moves.
- A character controller over kerbs, stairs and slopes: 10,000 random moves through the street end no deeper than the solver's 5 mm slop.
- Height fields ([docs](docs/heightfields.md)): terrain as one collider from a grid of heights or a function, a sixteenth of a triangle mesh's memory, drawn from the same heights; overlap queries ([docs](docs/overlap.md)): spheres, boxes, capsules and view cones against the world or models, exact, nearest first, allocation-free; and the player's actions with their HUD prompts ([docs](docs/actions.md)).
- Racing cars on Pacejka tyres that heat and wear, with a drivetrain, aero and a tyre spring in the ride: a wheel hops at 23.345 Hz where its springs and mass give 23.337, and over a measured class A road the chassis shakes within 6% of a pitch-plane car's model ([racing cars](docs/physics.md#racing-cars)).

**Crowds and navigation** ([docs](docs/crowds.md))
- Walk cycles baked into pose banks, every instance posed on the GPU from its own phase, in three tiers by distance down to lit impostors, sorted and drawn indirect on the device.
- Half a million animated zombies at 79 fps, steered by a flow field over the ground.
- Creatures ([docs](docs/creatures.md)): flocks of birds, herds and schools steered by Reynolds' behaviours and animated without a skeleton (wings that flap and bank, heads that graze, legs that swing), a few instanced draws for hundreds, three thousand stepped in 4 to 6.5 ms on a Chromebook core, the same from a seed.
- Particles on the GPU ([docs](docs/gpu-particles.md)): the engine's emitters with `gpu(true)`, hundreds of thousands born, moved and drawn by kernels on the Vulkan device each frame, and the same kernels natively on the CPU under OpenGL: shapes, curl-noise turbulence, the world's wind and pushers, attractors, bounces, curves and a far-first sort, the same particles from a seed on both.
- Wakes ([docs](docs/wakes.md)) and ribbons ([docs](docs/ribbons.md)): boats, ducks and splashes stirring a pond's ripples, with a Kelvin V that follows the track; footpaths and fading wheel tracks laid on the ground.
- Recording a clip ([docs](docs/recording.md)): `record.start` or `AE3D_RECORD`, the world stepped by exactly 1 / fps however long a frame takes to draw, a numbered PNG for every frame of the span and the mix of every voice beside them in `audio.wav`, sample-locked to the frames and rendered headless, so a hidden run records a trailer's clip in silence.
- The game's clock ([docs](docs/time.md)): pause, slow motion and fast forward, bullet time eased in and out, a single fixed step while paused; the world on the game's seconds, the input, menus, sound and a photo-mode camera on the real ones, the frames to the pixel what they were at full speed.

**Sound** ([docs](docs/audio.md))
- Sources placed in 3D with distance, Doppler and equal-power panning, on buses that duck one another; rain, wind, thunder and contacts heard from the systems that make them.
- Sound made as it is heard ([docs](docs/audio-dsp.md)): oscillators, noise, biquads, envelopes and modulators, voices on buses with delay, Freeverb, a compressor and a limiter, placed in the world with Doppler and air, every parameter gliding as the game sets it; wind, an engine on its revs, footsteps by the ground and blips with no samples, the same samples from the same calls, 64 heavy voices in about 3 ms a frame.
- Cars that sound like their own recorded engines at any revs: the recording read on where the revs are, joined without a seam and never looping, its pitch within 1% of the revs asked.

![A spectrogram of the engine voice as the revs climb from 5000 to 11000 rpm: bright harmonic lines rising together, each on the dashed line the revs asked put it](docs/images/engine-voice.png)

**Multiplayer** ([docs](docs/networking.md))
- UDP with a reliable ordered channel of its own, TCP, or loopback with simulated latency, jitter and loss.
- Snapshots quantised and sent as changes against what each client acknowledged: only what is near each client or in its view, within its budget of bytes.
- Players predicted and reconciled, a horde simulated on every peer, and the editor playing a scene as a host with its clients.

**Tools and assets**
- A scene editor in the Unity mould: objects as their components, gizmos, terrain sculpting, Simulate, and Play as a host with clients ([editor](docs/editor.md)).
- A Blender pipeline whose builds are critiqued (texel density, planted feet, lit windows) and held to a frame budget ([pipeline](docs/pipeline.md)).
- glTF 2.0 with skins, animations, data URIs and sparse accessors; OBJ; OpenEXR; distance-field text for game UI ([UI](docs/ui.md)).
- Text beyond Latin-1 ([fonts](docs/fonts.md)): Latin Extended, Greek, Cyrillic and a UI's punctuation in the atlas, fallback faces for what a face has not, and rich text -- bold, italic, colours and icons inline, wrapped into paragraphs.

## Quick start

You need the [Aether toolchain](https://github.com/aether-lang-dev/aether) (`ae`, `aetherc`) on `PATH`, a C compiler, GLFW 3, zlib, `pkg-config` and the Vulkan headers. The Vulkan loader is opened at run time, so a Vulkan driver is optional.

```bash
brew install glfw molten-vk vulkan-loader                        # macOS
sudo apt install libglfw3-dev libvulkan-dev mesa-vulkan-drivers  # Debian/Ubuntu
pacman -S mingw-w64-ucrt-x86_64-{gcc,glfw,zlib,pkgconf,vulkan-headers,vulkan-loader}  # Windows, MSYS2 UCRT64
```

```bash
git clone --recursive https://github.com/aether-lang-dev/ae3d.git && cd ae3d
ae run examples/spinning_cube.ae                 # build and run, as any Aether project
```

`build.sh` builds a program against the engine as one shared library, which is what the editor and anything that loads scripts need:

```bash
./build.sh examples/street_drive.ae && ./build/street_drive      # W/S A/D, space, shift; drives itself if left alone
./build.sh examples/street_life.ae && ./build/street_life        # people on the street at half past five
./build.sh tools/anim_showcase.ae && ./build/anim_showcase       # the animation pipeline on seven people
./build.sh tools/anim_viewer.ae && ./build/anim_viewer           # a clip and its retarget side by side, scrubbed
./build.sh examples/zombie_city.ae && AE3D_CROWD=100000 ./build/zombie_city
AE3D_API=opengl ./build/zombie_city                              # the other renderer
```

Every program reads the same environment: `AE3D_FRAMES=n` stops after `n` frames, `AE3D_HIDDEN=1` runs without a window, `AE3D_SNAPSHOT=frame.png` saves the last frame, and `AE3D_PERF=1` prints the frame's cost by stage. The full list and the build's options are in [Building](docs/building.md).

## A first program

A program reads the way a Unity or Gopher3D game does: game objects in a scene, scripts on them with Unity's phases under Unity's names, and the engine calling the phases.

```aether
import ae3d.core
import ae3d.engine
import ae3d.behaviour
import ae3d.loader

struct Spinner { pitch: float, yaw: float }        // the script's own state

start(state: ptr, go: *GameObject) {               // once, on its first frame
    cam = engine.engine_camera(engine.of(go))
    core.camera_look_at(cam, behaviour.object_position(go))
}

update(state: ptr, go: *GameObject, delta: float) { // every frame
    spin = state as *Spinner
    core.model_rotate(behaviour.object_model(go), spin.pitch * delta, spin.yaw * delta, 0.0)
}

main() {
    e = engine.engine_new()
    cube = loader.cube(1.0)
    core.model_set_scale(cube, 20.0, 20.0, 20.0)
    spinner = Spinner { pitch: 18.0, yaw: 30.0 }
    object = engine.object(e, "Cube", cube)                     // a game object with a mesh
    engine.script(object, "Spinner", &spinner, start, update)   // AddComponent
    engine.engine_run(e)
    engine.engine_free(e)                                       // the scene and its models go with it
}
```

Each frame runs `fixed_update` as many times as the fixed step fits, then `update`, then `late_update` after the draw. Physics is one more component:

```aether
physics.attach(e)
physics.rigidbody(crate, physics.DYNAMIC)
physics.box_collider(crate, core.vec3(0.5, 0.5, 0.5), physics.material(0.6, 0.0))
```

And a person, from [examples/people.ae](examples/people.ae): the figure, its gaits from motion capture, its feet on the ground and its eyes where it goes, in one call, then asked:

```aether
gaits = character.gaits("${PEOPLE}100style/neutral")                    // walks, runs, a start, a stop, a stand
hero = character.humanoid(e, "Hero", "${PEOPLE}ual1_rigify.glb", gaits)
character.move(hero, core.v3_mul(way, speed), core.vec3(0.0, 0.0, 0.0)) // every frame, from the game
s = usable.find(u, at, NEAR, "sit", hero as ptr)                        // the nearest free seat
if s >= 0 { _sat = character.use(hero, u, s) }                          // walked to, turned at, sat on
```

Given whole captures instead (`character.match_add`), it moves by motion matching over them. Under it, each part is the game's to reach: the animator, the mover, the feet. A graph of states can be a file rather than calls ([runner.graph](tests/fixtures/graphs/runner.graph), `animgraph.load(a, path)`):

```
take idle Idle_Loop
take walk Walk_Loop
state idle idle loop
blend move speed                    # along parameter speed
  walk measured                     # at the take's own measured speed
end
transition idle move 0.2
  when speed above 0.1
end
```

How the loop, the behaviours, the renderers and the job pool fit together is in [Architecture](docs/architecture.md).

## Gallery

| | |
|---|---|
| ![A car on wheel joints driving the zombie street at night](docs/images/street-drive.png) | ![The seabed under the swell, caustics on the sand](docs/images/caustics.png) |
| **`street_drive`**: every building and kerb a collider of its own triangles, a car on suspension, drive and steering joints, and bystanders who are active ragdolls the car knocks down. 501 bodies; the physics takes 0.09 ms of a 144 fps frame. | **`caustics`**: the seabed under a Gerstner swell, the light refracted through the surface every frame. |
| ![A pyramid of crates scattered by a cannonball](docs/images/physics-pyramid.png) | ![A horde of zombies marching down a lamplit street at night](docs/images/zombie-city-night.png) |
| **`physics`**: four of the physics engine's reference scenes, every body a game object. | **`zombie_city`**: the street made a city at night, and a horde of the real zombie marching down it, every one a decimated instance posed from a shared bank. |
| ![Rain, a storm, dust and snow over an island](docs/images/weather.png) | ![A million grains of sand](docs/images/sand.png) |
| **`smooth_terrain`** under `AE3D_WEATHER=rain`, `storm`, `dust` or `snow`. | **`sand`**: a million grains you plough into a heap that slumps to its angle of repose. |
| ![A voxel island with a forest](docs/images/voxel-world.png) | ![A Kerr black hole](docs/images/black-hole.png) |
| **`voxel_world`**: 3.9 million voxels as 259,000 faces in one draw. | **`black_hole`**: Kerr geodesics traced per pixel, the shadow checked against √27 M ([the write-up](docs/black-hole.md)). |

## Examples

| | |
|---|---|
| `street_life` | People on the street at half past five, every one on the animation pipeline; `AE3D_TIME` sets the hour, `AE3D_AWAY=1` turns the camera from the sun. |
| `people` | A person made in one call (`ae3d.character`): WASD walks it, E sits it on a log, the right mouse aims its pistol. |
| `street_drive` | Drive the street, then press E and walk it first person on a character controller. |
| `zombie_city` | The street instanced into a city and a horde hunting the camera; `AE3D_CROWD` sets the count. |
| `open_world` | The street baked into a city of cells and streamed around a car driving it; `AE3D_CITY=16x12` the large city, `AE3D_VIEW=aerial` flies over the roofs, `AE3D_PERF=1` says what is held. |
| `net_walk`, `net_cars` | Multiplayer: `./build/net_walk` hosts, `AE3D_NET=join:127.0.0.1 ./build/net_walk` joins. |
| `gltf_crowd`, `gltf_viewer` | Any glTF figure as a horde, or on a floor playing one of its animations. |
| `physics` | The reference scenes: `AE3D_PHYSICS_SCENE=pyramid`, `pile`, `ragdolls` or `cloth`. |
| `tools/anim_showcase` | The animation pipeline on seven people: gaits, retargets, motion capture, a graph on a mover, stairs and a ramp, a rifle aimed with both hands, hit layers, feet and look IK; `AE3D_METRICS=1` measures what a player would see wrong. |
| `tools/anim_viewer` | A clip on UAL1's Rigify mannequin and the same clip retargeted onto another figure (`AE3D_TARGET`), side by side: the clip list, scrubbing a frame at a time, each skeleton drawn over its figure, and its `ae3d.metrics` meters on screen. |
| `caustics`, `smooth_terrain`, `voxel_world`, `sand`, `black_hole` | Water, terrain, voxels, a million instances, curved space. |
| `lights`, `models`, `blender_pipeline`, `backend_switch`, `spinning_cube` | Materials and lights, OBJ, the Blender export, the two renderers, the smallest program. |

## The editor

`editor/` is a scene editor built on [aether-ui](https://github.com/aether-lang-dev/aether-ui). It has a hierarchy, an asset browser, an inspector drawn from what each component declares, a viewport with gizmos, a sculpting brush, a Simulate button that runs the physics and puts the scene back, and undo. Any program's scene opens in it:

```bash
git clone https://github.com/aether-lang-dev/aether-ui.git ../aether-ui
./editor/build_editor.sh && ./build/ae3d_editor
AE3D_SCENE_OUT=build/street.json ./build/street_drive && ./build/ae3d_editor build/street.json
```

## Testing

`./ci.sh` is the whole gate, and CI runs it on Linux, Windows and macOS. It type-checks every module, runs every suite and benchmark, drives every example hidden, critiques the demo scene on both renderers, and holds it to its recorded frame cost. Each suite in `tests/` is one program that prints its own verdict, so `./build.sh tests/test_anim_pipeline.ae && ./build/test_anim_pipeline` runs one on its own ([testing](docs/testing.md)).

## Repository layout

```
src/ae3d/     the engine, one module a directory: core, engine, behaviour, input, jobs,
              vulkan and vk*, gl, rendering, sky, weather, water, terrain, voxel,
              pose, clips, animator, ikrig, retarget, figure, motion, physics,
              crowd, horde, nav, net, audio, gltf, agent, scene, ...
native/       the C that remains, by role: platform/, dlss/
deps/         aephysics, the physics engine, as a submodule
examples/     runnable scenes            tests/       one program a suite
benchmarks/   per-frame cost, no window  tools/       the agent client, viewer, critique, showcases
scripts/      export, critique, perf     editor/      the scene editor
docs/         the documentation, docs/images/ its pictures
```

## Documentation

[Architecture](docs/architecture.md) ·
[Building](docs/building.md) ·
[Rendering](docs/rendering.md) ·
[Motion](docs/motion/README.md) ·
[Physics](docs/physics.md) ·
[Height fields](docs/heightfields.md) ·
[Overlap queries](docs/overlap.md) ·
[Actions](docs/actions.md) ·
[Crowds](docs/crowds.md) ·
[Creatures](docs/creatures.md) ·
[GPU particles](docs/gpu-particles.md) ·
[Wakes](docs/wakes.md) ·
[Ribbons](docs/ribbons.md) ·
[The game's clock](docs/time.md) ·
[Recording a clip](docs/recording.md) ·
[Taps shorter than a frame](docs/input-latching.md) ·
[Settings](docs/settings.md) ·
[Graphics quality](docs/quality.md) ·
[Instance uploads](docs/instance-uploads.md) ·
[Fog height](docs/fog-height.md) ·
[View-model](docs/viewmodel.md) ·
[Sky palette](docs/sky-palette.md) ·
[Networking](docs/networking.md) ·
[Pipeline](docs/pipeline.md) ·
[Streaming](docs/streaming.md) ·
[Props by rule](docs/scatter.md) ·
[Scenes in code](docs/scenes-in-code.md) ·
[Agent channel](docs/agent.md) ·
[Audio](docs/audio.md) ·
[Sound made](docs/audio-dsp.md) ·
[Editor](docs/editor.md) ·
[Game UI](docs/ui.md) ·
[Fonts](docs/fonts.md) ·
[Performance](docs/performance.md) ·
[Testing](docs/testing.md) ·
[Writing Aether](docs/writing-aether.md) ·
[Changelog](CHANGELOG.md)

## Roadmap

The engine is built toward an open-world game it has to carry: hordes of animated zombies, extreme weather, the best picture the hardware gives, and multiplayer ([#326](https://github.com/aether-lang-dev/ae3d/issues/326)). Underway:

- **Animation** ([#853](https://github.com/aether-lang-dev/ae3d/issues/853)): physical animation on a ragdoll with a weight per bone, get-ups into matched clips, a character component that makes a person a few lines ([#903](https://github.com/aether-lang-dev/ae3d/issues/903)), motion matching over whole motion capture ([#906](https://github.com/aether-lang-dev/ae3d/issues/906)), and combat ([#907](https://github.com/aether-lang-dev/ae3d/issues/907)), then the older motion code moved onto the pipeline.
- **DirectX 12 and Metal** ([#311](https://github.com/aether-lang-dev/ae3d/issues/311), [#312](https://github.com/aether-lang-dev/ae3d/issues/312)) beside Vulkan.
- **Prompt to scene** ([#416](https://github.com/aether-lang-dev/ae3d/issues/416)): the agent pipeline that builds a game's scenes and assets through the engine.

## Credits

ae3d continues [Gopher3D](https://github.com/nicolas-maman/gopher3D) (MIT), the same author's earlier Go engine. Its architecture, GLSL programs, material and lighting model and OBJ loader's behaviour carry over; the Go served as the reference and none of it was copied. Built with [GLFW](https://www.glfw.org/) and [Vulkan](https://www.vulkan.org/) (MoltenVK on macOS); the image decoders are Aether ports of [stb_image](https://github.com/nothings/stb)'s. The people are [Quaternius](https://quaternius.com)'s, all CC0: the test mannequins and their animations, and the modular men and women in `resources/people`. The motion capture is [100STYLE](https://ianxmason.github.io/100style/)'s (CC BY 4.0). See [NOTICE](NOTICE) and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

## License

MIT. See [LICENSE](LICENSE).
