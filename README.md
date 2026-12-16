# ae3d

[![CI](https://github.com/aether-lang-dev/ae3d/actions/workflows/ci.yml/badge.svg)](https://github.com/aether-lang-dev/ae3d/actions/workflows/ci.yml)
[![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Aether](https://img.shields.io/badge/language-Aether-365c88)](https://github.com/aether-lang-dev/aether)

**A 3D game engine written in [Aether](https://github.com/aether-lang-dev/aether) for open worlds, animated characters and real-time simulation.**

[Quick start](#quick-start) · [Gallery](#gallery) · [First program](#first-program) · [Editor](#editor) · [Documentation](docs/README.md) · [Performance](docs/performance.md)

[![Pedestrians on a brick-lined street in low afternoon sunlight](docs/images/hero.jpg)](examples/street_life.ae)

*Street Life · Vulkan · [Scene source](examples/street_life.ae) · [Animation pipeline](docs/motion/README.md)*

Use the same scene API on Vulkan and OpenGL. Attach scripts to game objects, stream city blocks around a moving camera, or drive a scene from a test and read back the pixels. Aether code defines the game loop, physics, animation and shaders. [Native bindings](native/README.md) connect the engine to the platform.

## Gallery

Each title links to the Aether source. Open any image for the full-size capture.

| [Material studio](examples/environment_studio.ae) | [Black hole](examples/black_hole.ae) |
| :--- | :--- |
| [![A moving light crosses chrome, lacquer and copper samples](docs/images/studio.gif)](docs/images/studio.gif) | [![An orbiting camera reveals light bending around an accretion disc](docs/images/black-hole-orbit.gif)](docs/images/black-hole-orbit.gif) |
| Watch the chrome sphere reflect its surroundings as the center sample changes color and roughness. The Vulkan probe refreshes two faces per frame. | An OpenGL fragment shader traces rays back from the camera through curved spacetime. The far side of the disc appears above the shadow. [How the shader works](docs/black-hole.md) |
| **[Street life](examples/street_life.ae)** | **[Open world](examples/open_world.ae)** |
| [![People walking past the camera and stopping to talk on the pavement](docs/images/street-life.gif)](docs/images/street-life.gif) | [![An aerial view over city blocks streamed around the camera](docs/images/open-world.jpg)](docs/images/open-world.jpg) |
| Retargeted gaits, foot placement and turns play out at street level. Change the hour with `AE3D_TIME`. | Fly over the roofs with `AE3D_VIEW=aerial`. The engine loads and releases cells as the camera moves. |
| **[Underwater caustics](examples/caustics.ae)** | **[Street drive](examples/street_drive.ae)** |
| [![Sunlight refracted into bright moving patterns on the seabed](docs/images/caustics-vulkan.png)](docs/images/caustics-vulkan.png) | [![Driving between houses on a lamp-lit street](docs/images/street-drive.png)](docs/images/street-drive.png) |
| Follow the bands of sunlight across the seabed as the surface rises and falls in Gerstner waves. | Steer a car with simulated suspension through a city block. Press **E** to explore on foot. |

[Run the scenes and record a clip](docs/gallery.md) · [More examples](examples/)

The studio and black hole clips play forward and back. The studio clip uses Poly Haven's [4K Aerodynamics Workshop](https://polyhaven.com/a/aerodynamics_workshop). The example includes a 1K copy. Use `AE3D_ENV` to load a higher-resolution HDR or EXR panorama.

## Quick start

Install the [Aether toolchain](https://github.com/aether-lang-dev/aether) and put `ae` and `aetherc` on your path. For the tested version, see `AETHER_REF` in [CI](.github/workflows/ci.yml). You also need a C compiler, GLFW 3.3 or later, zlib, pkg-config and Vulkan headers. See the [platform setup](docs/building.md) for Linux, macOS and Windows with MSYS2 UCRT64.

```bash
git clone --recursive https://github.com/aether-lang-dev/ae3d.git
cd ae3d
ae run examples/spinning_cube.ae
```

For the shared-library build, run the following commands in Bash from the repository root.

```bash
./build.sh examples/environment_studio.ae
./build/environment_studio
```

Move with **WASD** and hold the **right mouse button** to look around. Press **1** for lighting only, **2** for a sharp background, **3** for a soft one and **4** to rotate the environment. **P** pauses the material and light animation. **R** resets the camera.

Try another scene or compare renderers with the same binary.

```bash
./build.sh examples/street_life.ae
AE3D_API=vulkan ./build/street_life
AE3D_API=opengl ./build/street_life
```

## First program

A script holds its own state. The engine calls `start` once and passes elapsed seconds to `update` on each frame.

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
    object = engine.object(e, "Cube", cube)
    engine.script(object, "Spinner", &spinner, start, update)
    engine.engine_run(e)
    engine.engine_free(e)
}
```

For a working project, start with [spinning_cube.ae](examples/spinning_cube.ae). See [scripting](docs/scripting.md) for fixed updates and [components](docs/components.md) for editable properties.

## Engine guide

| Area | What to try | Further reading |
| :--- | :--- | :--- |
| Rendering | Tune shadows, light budgets, temporal filtering and resolution in [Options](examples/options_menu.ae). | [Rendering](docs/rendering.md) · [Quality](docs/quality.md) · [Shader hooks](docs/lit-hooks.md) |
| Characters | Inspect animation blending, retargeting and foot contact in the [animation viewer](tools/anim_viewer.ae). | [Motion](docs/motion/README.md) · [Animation](docs/motion/animator.md) · [Crowds](docs/crowds.md) |
| Physics | Explore rigid bodies, contacts and constraints with [aephysics](https://github.com/aether-lang-dev/aephysics). | [Physics](docs/physics.md) · [Overlap queries](docs/overlap.md) |
| Worlds | Compare [smooth terrain](examples/smooth_terrain.ae) and [voxel terrain](examples/voxel_world.ae). | [Streaming](docs/streaming.md) · [Heightfields](docs/heightfields.md) · [Wind and grass](docs/wind-and-grass.md) |
| Audio | Build and audition a signal chain in [Audio DSP](examples/audio_dsp.ae). | [Audio](docs/audio.md) · [DSP](docs/audio-dsp.md) |
| Multiplayer | Study a networked character in [Net Walk](examples/net_walk.ae) or a vehicle in [Net Cars](examples/net_cars.ae). | [Networking](docs/networking.md) · [Time](docs/time.md) |
| Interface | Build a [scrollable menu](examples/menu_scroll.ae) or a [vector HUD](examples/hud_vector.ae). | [UI](docs/ui.md) · [Settings](docs/settings.md) |
| Tooling | Inspect a live object, follow a value over time and trace a model back to its source. | [Agent channel](docs/agent.md) · [Asset pipeline](docs/pipeline.md) |

## Editor

[![Scene editor with the viewport, object hierarchy and property inspector](docs/images/editor-viewport.png)](docs/editor.md)

The [scene editor](docs/editor.md) uses [aether-ui](https://github.com/aether-lang-dev/aether-ui). Select an object in the hierarchy, edit its components in the inspector and run the simulation in the viewport.

```bash
git clone https://github.com/aether-lang-dev/aether-ui.git ../aether-ui
./editor/build_editor.sh
./build/ae3d_editor
```

## Verification

Run one suite during development, or use `./ci.sh` for the full local checks. CI distributes the work across Linux, macOS and Windows. The hardware ray-query gate requires a compatible Vulkan GPU and a working OpenGL context.

```bash
./build.sh tests/test_anim_pipeline.ae && ./build/test_anim_pipeline
bash scripts/test_ray_gpu.sh
```

The [testing guide](docs/testing.md) explains image comparisons, leak checks and cross-platform determinism. The [performance guide](docs/performance.md) records hardware, workloads and frame timings.

## Project

[Architecture](docs/architecture.md) · [All examples](examples/) · [Benchmarks](benchmarks/) · [Open issues](https://github.com/aether-lang-dev/ae3d/issues) · [Changelog](CHANGELOG.md) · [Writing Aether](docs/writing-aether.md)

## Credits and license

ae3d continues [Gopher3D](https://github.com/nicolas-maman/gopher3D), the author's earlier Go engine. It uses [GLFW](https://www.glfw.org/), [Vulkan](https://www.vulkan.org/) and [MoltenVK](https://github.com/KhronosGroup/MoltenVK) on macOS. The image decoders are Aether ports of [stb_image](https://github.com/nothings/stb).

Character assets by [Quaternius](https://quaternius.com/) and the [Poly Haven](https://polyhaven.com/) workshop environment are CC0. Motion capture by [100STYLE](https://ianxmason.github.io/100style/) is licensed under CC BY 4.0.

The engine is available under the [MIT license](LICENSE). See [NOTICE](NOTICE) and [third-party licenses](THIRD_PARTY_LICENSES.md) for asset and dependency terms.
