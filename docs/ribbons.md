# Ribbons: paths and tracks on the ground

A footpath worn through a meadow, a farm lane, tyre tracks, the trail a
sledge or a herd leaves, a ploughed furrow. `ae3d.ribbons` makes each of
these as a **ribbon**: a line of points on the ground, authored or grown
live behind something that moves, turned into a strip of triangles. The
strip follows the ground's height a little above it and is `width` metres
across. It is coloured or textured, its edges are feathered soft, its uvs
run along its length, and it fades where it is old.

```aether,fragment
import ae3d.ribbons

// A footpath: authored, its ends fading into the grass.
path = ribbons.ribbon(1.3) {
    ribbon_ground(hills, null)            // a function of (x, z), as creatures and grass take
    ribbon_colour(0.50, 0.40, 0.27)
    ribbon_feather(0.5)                   // half its half-width soft
    ribbon_ends(2.5)                      // metres each end fades in over
    ribbon_point(0.0, 0.0)
    ribbon_point(12.0, 4.0)
    ribbon_point(20.0, 15.0)
}
engine.engine_add_model(e, ribbons.ribbon_model(path))

// A cart's two wheel tracks, grown behind it and fading.
tracks = ribbons.ribbon(0.28) {
    ribbon_ground(hills, null)
    ribbon_colour(0.26, 0.19, 0.12)
    ribbon_tracks(1.3)                    // two, 1.3 m apart centre to centre
    ribbon_fade(9.0)                      // seconds a stretch takes to go
    ribbon_follow(cart)
}
engine.engine_add_model(e, ribbons.ribbon_model(tracks))

// Every frame, from the game's update: the followers grown, the old faded.
ribbons.ribbons_advance(delta)
```

`examples/wakes_ribbons.ae` has both: a footpath round a pond and a cart's
fading tracks outside it ([wakes.md](wakes.md) for the pond).

## What it is made of

**Geometry, not decals.** The engine's decals ([ae3d.decals](../src/ae3d/decals/module.ae))
project a picture onto whatever lies in a box, but only on Vulkan. A
ribbon is wanted on both renderers, so it is its own mesh. It has a
cross-section at every point of its line, and between two points more
than `ribbon_step` (0.5 m) apart, as many more as keep them that close.
Each cross-section has `ACROSS` (5) points spread over its width. Each
point stands on the ground there, lifted `ribbon_lift` metres (3 cm by
default), so the ribbon neither floats over a dip nor cuts into a rise,
and does not fight the ground for depth. Its normals are the ground's,
so it takes the ground's light. A cross-section's heading is the mean of
the stretches either side of it, so the ribbon bends at a corner instead
of breaking. It is drawn alpha-blended after the opaque surfaces and
casts no shadow.

**The ground** is one of:

- a function `ribbon_ground(height, context)`;
- flat at a height, `ribbon_ground_flat(y)` (0 by default);
- the models a scene is made of, `ribbon_ground_from(models, cell)`,
  sampled by `ae3d.scatter`'s height field as `creatures.ground_from`
  does.

**Soft edges and fading are its texture's.** A ribbon's picture is made
for it and registered with `ae3d.picture` under its own name
(`ribbon_texture_name`). It is `FADE_LEVELS` (16) copies of the colour
side by side, each `LEVEL_TEXELS` (32) wide, with its two edges feathered
to nothing over `ribbon_feather` of the half-width. The first copy is at
1/16 opacity and the last is whole. Each stretch between two
cross-sections uses the copy that matches its opacity, which is its age's
fade times its ends' fade. An old stretch is drawn fainter than a new
one, in 16 steps from whole to gone. This needs no shader of its own and
looks the same on Vulkan and OpenGL. A
program's picture (`ribbon_texture(path)`) is laid across the ribbon and
repeated every `ribbon_tile` metres along it, its alpha kept and feathered
the same way. `ribbon_colour` multiplies it, and `ribbon_opacity` scales
the whole ribbon.

**Growing.** `ribbon_follow(model)` grows the ribbon behind a model.
`ribbons_advance` keeps the newest point under the model and, each
`ribbon_spacing` metres (0.4 m by default) it goes, fixes that point and
starts a new one. `ribbon_extend(r, x, z)` does the same by hand.
`ribbon_most` (1024 by default) caps the points kept, and the oldest go
first. With `ribbon_fade`, points whose fade has run out are let go from
the old end. The mesh is made again only when the line changed or a fade
moved a stretch to another level; `ribbon_builds` counts how often. The
renderer uploads it again before its next frame
(`core.model_geometry_changed`).

## Calls

| Call | What it does |
|---|---|
| `ribbons.ribbon(width) { ... } -> *Ribbon` | A ribbon `width` metres across, with no points, on flat ground at 0; its block sets the rest. |
| `ribbon_point(x, z)` | In its block: a point at the end of its line. |
| `ribbon_ground(fn, context)`, `ribbon_ground_flat(y)`, `ribbon_ground_from(models, cell)` | What it lies on. |
| `ribbon_lift(m)`, `ribbon_step(m)` | Its height over the ground (0.03 m by default); the most metres between cross-sections (0.5 m by default). |
| `ribbon_width(m)`, `ribbon_tracks(gap)` | Its width; two tracks `gap` metres apart, centre to centre, each that wide (0 for one). |
| `ribbon_colour(r, g, b)`, `ribbon_opacity(a)`, `ribbon_texture(path)`, `ribbon_tile(m)` | How it looks (a worn-earth brown by default); its texture repeats every `tile` metres along it (2 m by default). |
| `ribbon_feather(share)` | The share of its half-width its edges soften over (0 hard, 1 soft to the middle; 0.35 by default). |
| `ribbon_ends(m)` | The metres its two ends fade in over (0 by default: cut square). |
| `ribbon_fade(seconds)` | The seconds a stretch takes to fade away (0 by default: it stays). |
| `ribbon_follow(model)`, `ribbon_spacing(m)`, `ribbon_most(n)` | Grown behind a model; the spacing of its points; the most kept. |
| `ribbons.ribbon_new(width)` | The same without a block; every setting can be called with the ribbon first, at any time. |
| `ribbons.ribbon_extend(r, x, z)`, `ribbon_clear(r)` | A point added now; every point gone. |
| `ribbons.ribbon_model(r) -> *Model` | The model it is drawn as, made the first time it is asked for. Add it to a backend or the engine. |
| `ribbons.ribbons_advance(seconds)`, `ribbon_advance(r, seconds)` | Every ribbon, or one, moved on: followers grown, fades aged, the mesh made again where it changed. |
| `ribbons.ribbon_free(r)` | Gone, its model with it (take the model out of its backend first). |
| `ribbon_points`, `ribbon_point_x/z/age`, `ribbon_length`, `ribbon_ground_height`, `ribbon_builds`, `ribbon_level_of_u` | What it is: its points, its length, the ground under it, how often it was built, and the opacity a texture coordinate is drawn at. |

## What it does not do

- Grass is not thinned under a path. Grow the grass field round it, or
  draw the path where the grass is sparse.
- A ribbon over a very steep or very fine bump between two of its five
  points across can cut into it. Shorten `ribbon_step` along the ribbon,
  or raise `ribbon_lift`.
- The fade is 16 steps, one per stretch: a stretch laid at a slow walk
  differs from the next by under one step. Mip-mapping far off blends
  neighbouring levels a little.

`tests/test_ribbons.ae` checks:

- the vertices stand on the ground under them, within half the width of
  the line;
- the cross-sections are a step apart, the uvs run along the ribbon, it
  bends at a corner, and its normals are the ground's;
- its ends fade in, and two tracks lie where they should;
- the picture is feathered;
- it grows behind a mover, fades with age, lets faded points go and keeps
  at most `most` points;
- it is not built again when nothing changed.

It also draws a feathered path and a fading trail on OpenGL and Vulkan.
