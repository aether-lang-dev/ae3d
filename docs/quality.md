# One call for the graphics quality

A game's options menu has a "Quality: Low / Medium / High / Ultra" row. The
engine already had every knob such a row turns -- `engine.set_msaa`,
`engine.set_render_scale`, `engine.set_shadows`, `engine.set_shadow_resolution`,
`engine.set_lamp_shadow_limit`, `engine.set_anisotropy`, `engine.set_ssao`,
`engine.set_post` (bloom), `engine.set_volumetric_fog`, `engine.set_ssr`,
`engine.set_gi`, `engine.set_ray_reflections`, `engine.set_upscaler` -- and `engine.quality` sets them all
from one level, each overridable, all readable back.

```aether
q = engine.quality(e, engine.QUALITY_MEDIUM) {
    quality_shadow_resolution(2048)          // this game's shadows matter
    quality_bloom(true)
}
engine.quality(e, engine.QUALITY_AUTO)       // chosen from the device
level = engine.quality_level(e)        // QUALITY_CUSTOM after an override
```

Every setter in the block is also a plain call with the preset first
(`engine.quality_msaa(q, 2)`), and an `engine_set_*` call after the preset
stands as it always did. `AE3D_QUALITY=low|medium|high|ultra|auto` chooses a
level for any program, under `AE3D_MSAA` and the other overrides.

## Applying a page of overrides together

Call `engine.quality_with(e, level, configure, context)` to apply a preset
and its overrides once. The callback `configure(context: ptr, q: *Quality)`
uses the normal `quality_*` setters. During the callback the preset holds
the new values and the device still has the old settings. When it returns,
the engine applies the final values together. This avoids a temporary
resolution change when the preset and a saved scale differ.

Use the callback for settings only. The engine owns and reuses the preset.
For Auto, reapply saved overrides after device selection, as
`examples/options_menu.ae` does in `begin`.

Local reflections have a separate switch from screen-space reflections.
Use `engine.set_ray_reflections(e, 32.0, 0.38)` to request a reach
and roughness cutoff. `engine.quality_ray_reflections(q, false)` suppresses
local hits while retaining both values for when the preset allows them
again. `engine.ray_reflections(e)` reports whether the request is
enabled by the preset, GI mode and device.

The roughness cutoff is the engine's, for every surface. A traced
reflection is one ray along the mirror direction, so a surface just under
the cutoff mirrors the scene as sharply as a polished one, faded out from
half the cutoff. `engine.set_glossy_reflections(e, true)` makes it as soft as
the surface is rough ([rendering.md](rendering.md#reflections-as-rough-as-the-surface),
about 1 ms at 1920x1080). A material can carry its own cutoff instead
(`core.material_set_reflection_limit(material, limit)`, or
`core.model_set_reflection_limit` for every material of a model, saved
in a scene as `reflection_limit`; 0 keeps the engine's). That way a wet
road's film can reflect the cars up to 0.6 while a carbon part at 0.3
stays satin at its own 0.25 (#1640). The engine's
`set_ray_reflections` still turns the rays on, and a material's cutoff
works in both directions: below or above the engine's.

| floor at roughness 0.3, posts before a wall (test_ray_reflections) | mean step between neighbouring pixels |
|---|---|
| engine cutoff 0.6 | 11.2 (the posts mirrored) |
| engine cutoff 0.6, the material's own 0.25 | 0.44 (the probes', as under an engine cutoff of 0.25) |
| engine cutoff 0.02, the material's own 0.6 | 11.2 |

What a traced reflection shows is seen through the air before it (#1958).
The scene's fog lies over the ray's way as over the eye's, so a thing lost
in the fog is lost in the wet road under it too. Soft particles
(`core.model_set_soft`: smoke, spray, dust) are in no structure a ray meets;
`ae3d.airgrid` lays them into three grids of 48 by 48 columns, one in another
round the eye, their columns 2, 4 and 8 m a side: they go 188 m to each side
of the eye, however short the mirrors' rays are. A cloud between a road and a
car hides the car in the road and is seen there itself. A column holds how
much its smoke stops, at what height it stands and how deep it is; where it
is spread over more than 4 m it is held as two, so spray on a road under a
tall plume stays on the road. The ray is marched through the finest grid it
fits in, a column to a step and at most 16 of them, which is up to 32 m of
the finest and 128 m of the widest. The grid is coarse: it says how thick the
air is there, not the outline of a puff. It is laid once a frame, and again
for a view whose eye is more than 16 m from the one it was laid round. Past
4096 particles in it some stand for the others. Particles the device moves
(`particles.gpu`) are not in it.

The volumetric fog (`engine.set_volumetric_fog`) is drawn by a grid of the
eye's own view, which has nothing of a mirror's side. So the ray takes it by
the medium's own law, summed over its way in closed form (#1990): a thing lost
in a ground mist is lost in the wet road, and the mirrored sky pales with it.
Its light there is the sky's and the sun's with nothing in their way: a wall's
shadow through the mist, and a lamp's glow in it, are not mirrored.

Smoke in a mirror is lit where most of what hides stands: by the sky from
above, which under a roof is what the irradiance probes hold there (with
`core.GI_SKY` there are none, and it is the open sky); by the key light, with
a ray toward it; and by as many lamps as light the surfaces in the mirror
(`engine.set_reflection_lamps`, none by default and four at most), with a ray
toward the brightest alone. So at night smoke by a lamp is dark in the wet road
until a program asks for lamps there, and the clouds' drifting shadow is not on
it (#2002).

What a ray hits is shaded by the material of the group it hits, and by the
mesh's own normals between the corners of the triangle, so a car's body,
glass and wheels are each themselves in a mirror and a round shape of few
sides reads round (#1726, #1724). In a model of more than 64 groups, the
ones past the 63rd share their mean colour. A mesh that does not fit in the
table the rays read (128 MiB for the scene) is left out of the traced
mirrors, and the rest are traced as before.

## The levels

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| MSAA samples | 0 | 2 | 4 | 8 |
| Render scale | 0.75, spatial upscaler | 1 | 1 | 1 |
| Sun's shadows | on | on | on | on |
| Shadow cascade size (texels) | 1024 | 1024 | 2048 | 4096 |
| Lamps with shadow maps | 2 | 4 | 10 | 10 |
| Anisotropy | 2 | 8 | 16 | 16 |
| Scene's occlusion (SSAO) | held off | held off | allowed | allowed |
| Scene's bloom | held off | allowed | allowed | allowed |
| Scene's volumetric fog | held off | allowed | allowed | allowed |
| Scene's screen-space reflections | held off | held off | allowed | allowed |
| Local ray reflections | held off | held off | allowed | allowed |
| Glossy reflections' rays sent at what glows (`engine.set_glow_rays`) | held off | held off | allowed | allowed |
| Global illumination, at most | the sky's | the sky's | as asked | as asked |

**HIGH is a new engine.** Its numbers are `engine.new`'s, setting for
setting, so a game that chooses HIGH draws what it drew before: a frame at
HIGH is the frame with no preset, to the pixel, on both renderers
(`tests/test_quality.ae`). An engine with no preset reads back HIGH.

**The look stays the scene's.** Occlusion, bloom, volumetric fog, reflections
and the probes' light are what a scene chooses for how it looks, not only what
it costs; a level *allows* them or holds them off, and allowing them again
gives back exactly what the scene asked for. `engine.ssao`, `engine.bloom` and
`engine.volumetric_fog` read what the scene asked; `engine.gi` reads what is in
force. A level never turns an effect on that the scene did not ask for.

A level that draws below the window's size upscales with the spatial upscaler.
A program that asked for the one over time (`engine.UPSCALER_TEMPORAL`, #2028)
keeps it: no level turns that one on or off.

MSAA is made when the engine starts (a menu says "applies on restart"); the
rest change at the next frame. The shadow maps' size among them (#1463): on
Vulkan the frame after it is set makes the sun's cascades' atlas again at the
new size before its shadow pass, the old one let go as the new one is made
(`tests/test_shadow_resolution.ae`). OpenGL still takes it at the next start.

## Lamp budgets

`quality_lamp_shadows(q, 4)` limits the cube maps. On Vulkan,
`quality_ray_lamps(q, 2)` independently limits how many clustered lamps
can trace shadows in one view. All presets retain the unrestricted default
(-1). Zero leaves direct lighting and any assigned shadow maps intact.
`engine.set_ray_lamp_limit` and `engine.ray_lamp_limit` also work without
a preset. The limit does not enable ray tracing or affect the key light.
Both go to the lamps that give the eye the most light, and a lamp that loses
its place to another fades to unshadowed first (`ae3d.lampbudget`, the
lamps' own shadows in `docs/rendering.md`).

The options example saves Auto and each override separately. Choose Scene
to follow the original shadow mode, Maps for raster shadows or Rays on a
capable device. The HUD shows the applied scale and budgets, flags an
unavailable ray path and shows the MSAA requested for the next start.
Reset returns the overrides to the selected preset.

## Auto

`QUALITY_AUTO` chooses from the device once the backend is up
(`engine.quality_device`, by `quality_for_device(software, kind, megabytes)`):

- a software rasterizer (lavapipe, llvmpipe, SwiftShader), or a GPU with less
  than 1.5 GB of its own memory: LOW;
- an integrated or virtual GPU, or one OpenGL cannot tell (GL names no kind):
  MEDIUM;
- a discrete GPU: HIGH. ULTRA is never chosen for the player.

The device's kind is Vulkan's (`vkdevice.kind`), its memory the largest
device-local heap (`vkhost.device_local_megabytes`); under OpenGL the renderer's
name says only whether it is software. Asked before the run, AUTO uses HIGH's
settings until the device is known, then the chosen level's live settings;
its MSAA is the next start's (a game saves the level it was
given, `docs/settings.md`).

## The display rows

A settings menu's display rows sit beside the preset, each applied live:

```aether
n = platform.monitor_mode_count()                 // the primary monitor's modes (#1460)
w, h, hz = platform.monitor_mode(k)               // one: a size and a refresh
engine.set_window_mode(e, platform.WINDOW_EXCLUSIVE)   // or WINDOWED, BORDERLESS (#1277)
engine.set_window_size(e, w, h)            // the window, or the exclusive mode
engine.set_refresh(e, hz)                  // an exclusive mode's hertz, 0 the desktop's
engine.set_present(e, 0)                   // vsync: 0 FIFO, 1 mailbox, 2 immediate (#1274)
engine.set_frame_cap(e, 60)                // frames a second at most, 0 none (#1459)
```

The modes are GLFW's, kept to the desktop's colour depth, smallest first. In
a window, `engine.set_window_size` resizes it and the frame follows at the
next frame; held exclusively, the display takes that mode at
`engine.set_refresh`'s hertz; borderless, the size waits for the window's
return. `tests/test_display_modes.ae` lists the modes (148 on the machine it
was written on, the desktop's 1920x1080 at 144 Hz among them) and resizes a
running window from 320x240 to 400x300, its framebuffer with it. It does not
change the display's mode: a test does not take the desktop's screen.

## What it does not set

Only what the engine has. There is no engine-wide LOD bias, grass or particle
density or view distance: those are each system's own (a grass field's
`grass_field_set_lod_pixels`, an emitter's rate, the camera's far plane), and a
game sets them beside the preset. The sun's cascade count is fixed at four.

## Checked

`tests/test_quality.ae`: each level's settings as the table says, read back;
overrides in the block and as calls; the scene's choices reading back as asked;
AUTO before the device; the device rule. Drawn on OpenGL and Vulkan with steady sky illumination (dynamic probes update between frames): HIGH the
frame with no preset (0 px), LOW different and back at HIGH the same frame
again, the scene's bloom, occlusion and volumetric fog held off to the frame
without them and given back to the frame with them, the global illumination
capped, and a software device choosing LOW.
