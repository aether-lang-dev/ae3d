# Run the gallery

[Back to the gallery](../README.md#gallery) | [Platform setup](building.md) | [Recording guide](recording.md)

Run these commands in Bash from the repository root. Build each example once, then change the environment variables between runs to compare the same scene.

## Night Line

[Night Line source](../examples/night_line.ae) | [10-second camera pass](images/night-line.webp)

```bash
./build.sh examples/night_line.ae
AE3D_API=vulkan AE3D_CINEMATIC=1 ./build/night_line
```

Look across the platform at North Quay as the last train rolls through.
Watch the station name in the polished floor and train windows. The four
signs share one mesh for the name. The departure time and platform number
use live world text, so the ray reflections omit those smaller labels.
Pause with **P** and switch bloom with **B** to see how far the lettering
lights the surrounding pixels. **V** toggles floor reflections. The scene
uses local rays where available and screen-space reflections elsewhere.
On a ray-capable GPU, press **R** to force screen-space reflections and
press it again to restore automatic selection. Press **F** to select
screen-space reflections and cycle through polished stone, rough stone,
puddles and a mirror. **H** shows the finish and shadow statistics.
With the train paused, tap **N** to advance the train, lamp and camera rail by 1/60 second.
**C** releases the camera for right-mouse and **WASD** flight.

## Nocturne

[Nocturne source](../examples/nocturne.ae) | [12-second camera pass](images/nocturne.webp)

```bash
./build.sh examples/nocturne.ae
AE3D_API=vulkan AE3D_CINEMATIC=1 AE3D_PROBE_SIZE=256 ./build/nocturne
```

**C** releases or resumes the camera. Hold the right mouse button and use
**WASD** to fly to the glass. **R** returns to the central view. **P**
holds the sculpture, lamp, camera rail and solar clock. Rain keeps falling.

With the view held, press **V** to cycle through probes, screen-space
reflections and local rays where supported. The window title names the
selection. **L** cuts or restores the moving light and its glowing surface.
**G** switches between sky lighting and ray-traced indirect light on
ray-query devices. Watch the colour on the stone after switching the lamp.

For a closer look at lighting, run Nocturne with
`AE3D_SHADOW_STUDY=1`. The beacon fades out and back over eight seconds.
With one shadow map available, the fixed lamp gets the map while the
beacon is dark. **L** takes over the beacon manually. **H** toggles the
readout. With traced indirect light active, **I** changes the probe sweep
between 1, 2, 4, 8 and 16 frames. Pause the sculpture and switch the beacon
to see how long the reflected colour takes to settle.

For a repeatable comparison, fix the simulation tick with `AE3D_TICK=60`
and start each run on the rail. Set `AE3D_PERF=1 AE3D_PROFILE=1` for frame
and pass timings. Compare these settings one at a time.

| Control | Nocturne | Work it controls |
| --- | --- | --- |
| `AE3D_PANE_RAIN` | 1 | Set to 0 for dry glass. Drops perturb a vertical pane's world-space normal without a simulation texture. |
| `AE3D_RAY_REFLECTIONS` | 32 | Maximum local ray distance. Zero leaves the sky and probes. Requires Vulkan ray queries and indirect lighting. |
| `AE3D_REFLECTION_ROUGHNESS` | 0.38 | Skip local rays above this roughness. Lower values keep more rough surfaces on the probe path. |
| `AE3D_REFLECTION_LAMPS` | 3 | Consider the first 0 to 4 lamps in the packed table. Each in-range, front-facing lamp can add one visibility ray per reflected hit. Other scenes default to zero. |

`core.material_set_brush(mat, amount)` stretches highlights and reflections
along one UV axis (`core.material_set_anisotropy` along any). Change the sign to exchange axes. The allowed range is
-0.95 to 0.95. Missing UV gradients retain isotropic shading.
`core.material_set_glass(mat, ior, rain)` samples the probe or sky in the
refracted direction. Local objects behind the glass show through with the
material's existing alpha. Their silhouettes remain undistorted. An index
at or below one turns off the effect.

The implementation uses [Filament's anisotropic microfacet model](https://google.github.io/filament/main/filament.html)
and builds on [neighborhood clipping for temporal antialiasing](https://alextardif.com/TAA.html).
The marble albedo can be regenerated with `tools/make_nero.ae`.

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

[Compare four finishes in eight seconds](images/meridian-finishes.webp).
The same camera move continues across four two-second cuts, from gold
to silver, copper and red lacquer. The [material settings](settings.md)
control the base roughness independently of the lacquer's clear coat.

Press **M** to cycle the finishes or **N** to step the roughness. To
start with silver, add `AE3D_FINISH=1` to the command above.
Press **F3** for the frame graph and the three costliest GPU passes.

[Watch silver under four lighting setups](images/meridian-lighting.webp)
or follow the same camera path live. The beacon changes colour as it
moves around the sculpture. Look for its reflection on the inside curves.

```bash
AE3D_API=vulkan AE3D_PROBE_SIZE=512 AE3D_CINEMATIC=1 \
  AE3D_LIGHT_TOUR=1 AE3D_FINISH=1 ./build/atrium
```

The tour changes lighting every three seconds. **P** holds the shot.
Press **L** to leave the tour and cycle Amber, Skylight, Blue hour and Stage. These presets
move the sun, rebalance the two fill lights and request one new reflection
capture. The clerestory and canopy provide broad highlights on the metal.
Set `AE3D_SOFTBOXES=0` to compare the original colonnade with these two
draws disabled. Start on a particular rig with `AE3D_LIGHT_RIG=0` through `3`.

Press **P** to hold the camera and sculpture, then **B** to sweep only
the beacon. Watch the coloured light travel along the brushed metal.
Press **B** again to freeze it, or **P** to resume the full scene.

Pause with **P** and press **T** to compare the ACES fit with Khronos
PBR Neutral. Look at the colour of the brightest reflections along the
curves. Press **T** again or open **F2** to end the preview. Save a choice
under **Tone mapping** in the graphics panel.

Press **F2** to compare graphics settings next to the sculpture. **Escape**
saves your settings and returns to the scene. Press **G** while paused to compare neutral, tungsten, cool and monochrome
grades on the same composition. Set `AE3D_LOOK=2` to start with the cool grade.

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

Call `engine.set_ray_reflections(e, 32.0, 0.38)` for Meridian's
settings. The engine defaults to zero reach. A glossy pixel traces to
the nearest rigid mesh or mesh instance, including alpha-tested holes.
The shader estimates the hit color from the texture mean, emission, sky
and shadowed directional light. Single-material metallic hits sample the
prefiltered environment. Groups share an area approximation weighted
by index count. Transparent, skinned and wind-deformed geometry are
excluded from local hits. A miss or a surface outside the configured
range keeps the existing probe or sky reflection. Disabling GI also
disables local reflections.

## Fox Trail

[Scene source](../examples/gltf_crowd.ae) | [Forest geometry](../examples/lib/foxtrail/module.ae) | [10-second tracking shot](images/fox-trail.webp)

```bash
./build.sh examples/gltf_crowd.ae
AE3D_API=vulkan AE3D_TRAIL=1 AE3D_RAYS=1 ./build/gltf_crowd
```

The camera tracks one animated fox at eye level. Use **WASD** and the
right mouse button to explore the forest. Press **F** to resume tracking.
The snowfield rises into ridges behind the trees. Instanced branches
and snow caps share geometry across 560 firs. A GPU emitter simulates
the flakes. On a device with Vulkan ray queries, watch the shadow
follow the fox's feet through each pose.

### Snow Pack

[![Three foxes cross a snowfield beneath fir trees](images/snow-pack.webp)](images/snow-pack.webp)

```bash
AE3D_API=vulkan AE3D_TRAIL=1 AE3D_ROUTES=1 AE3D_RAYS=1 ./build/gltf_crowd
```

The camera follows the middle fox as it crosses the trail. Watch the
feet and shadows of the other two foxes. All three share one walk cycle,
each at its own phase. The GPU advances their positions and phases
in the same pass that selects the detail level. The tracking camera
samples just the middle route on the CPU.

For a crowd comparison, leave out `AE3D_TRAIL` and set `AE3D_CROWD=300`.
Add `AE3D_PERF=1` to report how often the renderer needed shadow maps.

The [Khronos Fox sample](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox)
uses PixelMannen's [CC0](https://creativecommons.org/publicdomain/zero/1.0/)
model. Tomkranis rigged and animated it. Asobo Studio and scurest converted
it to glTF. The rig, animation and conversion are licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Both clips render
the walk animation in AE3D with new scenery, lighting and camera motion.

## Impact Ring

[Physics source](../examples/physics.ae) | [Nine-second orbit](images/impact-ring.webp) | [Debris pools](physics.md)

```bash
./build.sh examples/physics.ae
AE3D_API=vulkan AE3D_PHYSICS_SCENE=ring AE3D_GALLERY_REPEAT=12 ./build/physics
AE3D_API=vulkan AE3D_PHYSICS_SCENE=gallery ./build/physics
```

The ring fires a volley through 20 walls of 200 bricks. The last command
runs **Impact Gallery**, a close view of one cannonball striking 288 bricks.
Press **Space** to replay either scene. The dust starts at the first hard
contact of each shot, so the strike stays visible through the opening.

In the ring, set `AE3D_GALLERY_LOD=0` to keep the bevels at full resolution
as the camera rises. In either scene, set `AE3D_GALLERY_DUST=0` to isolate
the rigid bodies. The program reports sleeping bricks and transform updates
at exit. See [the recording guide](recording.md) for fixed-step captures.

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

[![A walk past pedestrians and warm street lamps reflected on wet asphalt](images/wet-street.webp)](images/wet-street.webp)

**Wet Street** follows the pavement at 1.6 metres per second. Look across
the kerb as the camera passes the lamps. Their reflections stretch over
the puddles and break up on rougher patches. [Open the six-second walk](images/wet-street.webp)
or run [Street Life](../examples/street_life.ae) with the same camera.

```bash
./build.sh examples/street_life.ae
AE3D_API=vulkan AE3D_WIDTH=1920 AE3D_HEIGHT=1080 AE3D_TICK=30 \
AE3D_AWAY=1 AE3D_PEOPLE=6 AE3D_WET=1 AE3D_WALK_CAMERA=1.6 ./build/street_life
```

Omit `AE3D_WALK_CAMERA` to take control. Set `AE3D_SSR=0` to compare
the same route without screen-space reflections.

### Changing the hour and the scale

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
AE3D_CINEMATIC=1 AE3D_NO_RAYS=1 AE3D_RAYS=0 ./build/street_drive
```

Compare the same water from below and above the surface. In the driving scene use **W/S** for throttle and reverse, **A/D** to steer and **Space** to brake. Leave the controls alone for three seconds to start the automatic drive. The people on the pavements walk round each other, stagger from a nudge, go down when the car hits them and get up again.

The cinematic command starts a tracking shot on an empty road at dawn. Press **C** to switch between tracking and chase cameras. The wheels and suspension follow the same physics as the interactive drive. Look for the spokes turning as the camera passes the front wing. The shot uses shadow maps so the car crosses pools of light on the wet pavement. Set `AE3D_HOUR` to change the sun angle or `AE3D_EXPOSURE` to adjust brightness.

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
