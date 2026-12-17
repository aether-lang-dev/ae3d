# Run the gallery

[Back to the gallery](../README.md#gallery) | [Platform setup](building.md) | [Recording guide](recording.md)

Run these commands in Bash from the repository root. Build each example once, then change the environment variables between runs to compare the same scene.

## Meridian

[![The moving lamp and trefoil reflected in the circular dais](images/meridian-tour.webp)](images/meridian-tour.webp)

*12 seconds of engine output. The camera tracks across the hall as the
lamp moves from amber to blue. [Open the clip](images/meridian-tour.webp) to replay it.*

```bash
./build.sh examples/atrium.ae
AE3D_API=vulkan AE3D_PROBE_SIZE=256 AE3D_CINEMATIC=1 ./build/atrium
```

Press **C** to switch between the tracking shot and free flight. Use
**WASD** and the right mouse button to explore. **P** pauses the sculpture,
the moving lamp and the tracking shot. **R** returns to the center.

Watch the illuminated sphere pass over the dais. With Vulkan ray queries,
the sphere and the knot appear in the polished surfaces as they move.
For a comparison with identical lighting, repeat the command with
`AE3D_RAY_REFLECTIONS=0`. A box probe captures the hall once, excluding
both moving objects. OpenGL uses environment lighting.

The trefoil has 384 longitudinal segments and 40 around its cross-section.
The duplicated UV seam carries a brushed roughness map. The floor uses a
separate stone finish. Rebuild both textures with `./build.sh tools/make_meridian.ae && ./build/make_meridian`.
The 96 marks on the dial share one instanced mesh.

### Local reflections

Call `engine.engine_set_ray_reflections(e, 32.0, 0.38)` for Meridian's
settings. The engine defaults to zero reach. A glossy pixel traces to
the nearest rigid mesh or mesh instance, including alpha-tested holes.
The shader estimates the hit color from the texture mean, emission, sky
and shadowed directional light. Single-material metallic hits sample the
prefiltered environment. Groups share an area approximation weighted
by index count. Transparent, skinned and wind-deformed geometry are
excluded from local hits. A miss or a surface outside the configured
range keeps the existing probe or sky reflection. Disabling GI also
disables local reflections.

## Material studio

```bash
./build.sh examples/environment_studio.ae
AE3D_API=vulkan ./build/environment_studio
```

Watch the light move across the chrome sphere on the left. The local probe updates two cube faces per frame. The center sample changes both roughness and color. Press **P** to freeze the animation, then **1**, **2** and **3** to compare lighting alone, a sharp panorama and a soft backdrop. Press **4** to turn the environment.

For the panorama in the clip, download the 4K HDR version of [Aerodynamics Workshop](https://polyhaven.com/a/aerodynamics_workshop) to `build/workshop_4k.hdr`. Panorama resolution, backdrop softness and the resolution of the local reflection probe are independent. For a close look at the chrome sphere, add `AE3D_PROBE_SIZE=256` before the executable in the command below. Compare with 64 and the default 128 at the same camera position.

```bash
AE3D_API=vulkan AE3D_ENV=build/workshop_4k.hdr AE3D_BACKDROP_MIP=0 \
  AE3D_BACKDROP_GAIN=0.7 ./build/environment_studio
```

### Reflection cost

The studio refreshed two faces per frame in this run on an RTX 4070 Ti
with Vulkan, 4x MSAA, 1600 by 900 and the 4K workshop. Each entry is the
median of three runs of the optimized build. GPU time sums shadow, scene
and post across the two views and the main draw. It excludes CPU work and
presentation.

| Face and map width | GPU time per frame |
| ---: | ---: |
| 64 | 0.838 ms |
| 128 (default) | 0.851 ms |
| 256 | 0.886 ms |

To reproduce, run the following with `size` set to 64, 128 or 256. The
[performance readout](performance.md) averages 1,250 frames after 10
warmup frames. The profiler starts after 60 frames.

```bash
size=128
AE3D_PROBE_SIZE=$size AE3D_ENV=build/workshop_4k.hdr AE3D_BACKDROP_GAIN=0.7 \
  AE3D_API=vulkan AE3D_WIDTH=1600 AE3D_HEIGHT=900 AE3D_HIDDEN=1 \
  AE3D_PRESENT=immediate AE3D_FRAME_CAP=0 AE3D_FRAMES=1260 \
  AE3D_PERF=1 AE3D_PROFILE=1 ./build/environment_studio
```

## Black hole

```bash
./build.sh examples/black_hole.ae
AE3D_API=opengl ./build/black_hole
```

This example needs OpenGL. Follow the bright arc above the shadow as the camera orbits. Press **Tab** for manual control and hold the right mouse button to look around. See [the ray integration walkthrough](black-hole.md).

## Fire at dusk

```bash
./build.sh examples/campfire.ae
AE3D_CAMP_HOUR=18.35 ./build/campfire
```

The fire lights a ring of irregular stones. Watch the sparks change color
as they cool, then try `AE3D_CAMP_HOUR=20` to see the fire after dark.

## Street life and open world

```bash
./build.sh examples/street_life.ae
AE3D_TIME=1730 ./build/street_life
AE3D_TIME=2200 ./build/street_life

./build.sh examples/open_world.ae
AE3D_VIEW=aerial ./build/open_world
```

Compare the street in afternoon sunlight and at night. The aerial route shows [streaming](streaming.md) at city scale. Give the first cells time to load.

## Underwater caustics and street drive

```bash
./build.sh examples/caustics.ae
./build/caustics
AE3D_VIEW=1 ./build/caustics

./build.sh examples/street_drive.ae
./build/street_drive
```

Compare the same water from below and above the surface. In the driving scene use **W/S** for throttle and reverse, **A/D** to steer and **Space** to brake. Leave the controls alone for three seconds to start the automatic drive.

## Record a clip

With the studio built, capture six seconds at 24 frames per second. A hidden window still needs a graphics context. Use an empty output directory for each take.

```bash
AE3D_API=vulkan AE3D_HIDDEN=1 AE3D_WIDTH=640 AE3D_HEIGHT=360 \
  AE3D_RECORD=build/studio-take AE3D_RECORD_FPS=24 AE3D_RECORD_AUDIO=0 \
  AE3D_RECORD_FROM=8 AE3D_RECORD_TO=152 AE3D_FRAMES=153 ./build/environment_studio
ffmpeg -framerate 24 -i build/studio-take/frame_%05d.png \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart build/studio.mp4
```

The recorder advances the scene by a fixed step for each saved frame. Use [benchmarks](../benchmarks/) to measure rendering speed. The GIFs in the gallery are edited loops.
