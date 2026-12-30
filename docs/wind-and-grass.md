# Wind, grass and cloud shadows

A ground that moves: one wind over the world (#1142) that trees, grass,
banners and laundry sway in; a dense ground cover of blades made on the GPU
(#1141); and cloud shadows at the ground's scale that the wind carries
across a top-down view (#1127). `examples/living_ground.ae` has all three:

    ./build.sh examples/living_ground.ae && ./build/living_ground
    AE3D_LIVING_NEAR=1 ./build/living_ground      # from a walker's height
    AE3D_LIVING_GRASS=0 ./build/living_ground     # without the grass

## The wind

```
engine.set_wind(e, 1.0, 0.35, 9.0, 0.7)   // toward (x, z), m/s, gustiness 0..1
core.model_set_sway(tree, core.SWAY_TREE, 1.0, 7.0)    // mode, stiffness, height in metres
core.model_set_sway(banner, core.SWAY_CLOTH, 1.0, 2.0)
core.model_set_sway(reeds, core.SWAY_GRASS, 0.8, 1.2)
```

- **The field.** `engine.set_wind(e, x, z, strength, gustiness)`: the way it
  blows on the ground (made unit), its speed in metres a second (0 calm, 5 a
  breeze, 10 a fresh wind, 20 a gale), and its gustiness: 0 a steady push, 1
  gusts from calm to twice the mean. The gusts are a value noise of 16 m
  cells carried down the wind at its speed, so a gust is seen crossing a
  field and a wood. `engine.wind_strength`, `engine.wind_gustiness` and
  `engine.wind_direction` read it back. Its clock is the engine's frame
  (`core.wind_advance`): a held or paused frame stands still, and a program
  driving its own loop calls `core.wind_advance(seconds)` itself.
  `core.wind_set_clock(t)` seeks to a moment for tests and replays.
  Each view restarts cloud sampling on the next draw so clouds from the
  previous time cannot bleed into the new image. Use `core.wind_advance`
  for continuous play to keep the samples accumulated by earlier frames.
- **A model's sway.** `core.model_set_sway(m, mode, stiffness, height_ref)`:
  - `SWAY_TREE`: the trunk bent from its foot, its top furthest; its leaves --
    any surface whose material is an alpha cutout (`model_set_cutout`, glTF
    `MASK`) -- flutter on top of it, the more the higher and the further out
    from the trunk. A tree whose trunk and leaf cards are two models gives
    both the same sway: they bend together.
  - `SWAY_GRASS`: bent at the tip, still at the root, never past nine tenths
    of its height.
  - `SWAY_CLOTH`: streaming from the model's origin -- put it at a banner's
    pole top or a line's peg -- with a ripple running out along it. Give the
    mesh rows to bend (a banner of 8 by 12 quads, not two triangles).
  - `stiffness` divides the push: 1 an ordinary tree, 3 a stiff one, 0.5 a
    whippy one. `height_ref` is the height in metres above the origin the
    bending is measured against: the tree's height, a blade's, a banner's
    length.
  - It is measured in the world from each copy's own origin, so an instanced
    wood sways copy by copy, each at its own phase. `SWAY_NONE` stands still.
- **Every pass alike.** The sway is one function, `wind_sway` in
  `ae3d.shaders.lit`, run in the vertex stage of the camera's pass, the depth
  prepass, the sun's cascades, the lamps' faces and the pick, on Vulkan and
  OpenGL, so a tree's shadow and its depth are where its leaves are. Last
  frame's sway, from last frame's clock, is its motion vector: the temporal
  pass reprojects a swaying tree as it moves. A swaying model counts as
  moving for a lamp face's static layer, stays out of the ray-traced
  shadows' static structure (its shadow is the map's), and merges into a
  batch only with models that sway alike.
- **Saved.** The wind is the scene's Environment (`wind heading`, `wind
  strength`, `wind gustiness`); a model's sway is written with it in the
  scene file (`"sway": {"mode": "tree", "stiffness": 1, "height": 7}`). Over
  the agent channel: `render.set` with `wind_strength`, `wind` (`[x, z]`)
  and `wind_gustiness`.
- **What it costs.** `benchmarks/bench_cutout.ae`'s wood (400 trees of 900
  cutout leaf cards, 720,000 leaf triangles, 2560x1440, M1 Pro, Vulkan,
  median of 60 frames): the scene pass 25.44 ms swaying against 25.46 ms
  still, the shadow pass 5.20 against 5.02 ms -- within a run's spread; the
  sway is a few dozen instructions a vertex.
  `tests/test_wind.ae` draws a swaying pole and the same pole bent on the
  CPU by the same function, standing still: not a pixel differs, on either
  renderer, under the cascades, under a lamp's faces and with the prepass on
  and off; its motion vector is the wind's move to 0.3 px.

It is the one wind of the world. The weather (`ae3d.weather`) blows its rain,
snow and dust down it: `weather_set_wind(w, direction, speed)` sets it as
`engine.set_wind` does (its gustiness kept), and the Weather component's wind
heading and speed are its rows. A world with no wind set is calm, and its
rain falls straight. The sky's clouds drift down it too, at their own pace
(`engine.set_clouds(e, cover, speed)`: 1 is about 3 m/s, as fast as they went
when they kept a heading of their own), the weather tile, their shape, their
puffs and their eroded edges carried alike and repeating where the drift wraps
at the 24 km tile; the ground's cloud shadows (below) go at the wind's own
speed.

## Grass

```
f = grass.grass_field_new(e, -100.0, -100.0, 200.0, 200.0, 2.0)   // corner, size, texels a metre
grass.grass_field_heights_from(f, ground_models)                  // or grass_field_set_height_fn / _set_heights
grass.grass_field_set_ground(f, 0.30, 0.44, 0.15, "ground_colour.png")
grass.grass_field_clear_line(f, grass.CLEAR_PATHS, ax, az, bx, bz, 3.0)
grass.grass_field_clear_rect(f, grass.CLEAR_BUILDINGS, x0, z0, x1, z1)
grass.grass_field_clear_circle(f, grass.CLEAR_WATER, x, z, radius)
grass.grass_field_clear_polygon(f, grass.CLEAR_PATHS, points, count)  // float[count * 2], x then z
grass.grass_field_lift(f, grass.CLEAR_PATHS)                      // the paths moved: lay them again
...
grass.grass_field_free(e, f)
```

- **What it is.** Nothing of a blade is stored. A field is a map over its
  rectangle -- `texels_per_metre` a metre, each the ground's height (two
  bytes), how dense the grass grows and whether a clearing takes it -- and
  the cells in view, streamed each frame from the engine's late update to
  three models, one a level of detail, whose mesh is a template of 128
  blades. The vertex stage of every pass (`meadow_blade`) makes each
  template vertex its cell's blade: where its root falls, how tall and wide,
  which way it faces and leans, the ground under it from the map, its tint
  from root to tip, and its sway in the wind (as `SWAY_GRASS`). So a field of
  a million blades is its map and three draws. A program drawing the field
  itself makes it with `grass_field_create`, adds `grass_field_model(f, k)`
  for k = 0..2 to its renderer and calls `grass_field_update(f, cam,
  screen_height)` each frame.
- **The ground.** `grass_field_heights_from(f, models)` samples the ground
  models given (every triangle as it stands, the highest kept);
  `grass_field_set_height_fn(f, fn(ctx, x, z) -> float, ctx)` takes a
  heightfield's function; `grass_field_set_heights(f, floats, w, h)` a grid.
- **Density.** `grass_field_set_density(f, bytes, w, h)` (0 none, 255 every
  blade a cell holds) over the field's rectangle, and
  `grass_field_paint_density(f, x, z, radius, amount)`.
- **Clearings.** Eight layers (`CLEAR_PATHS`, `CLEAR_BUILDINGS`,
  `CLEAR_WATER` and five of the game's own) laid with `grass_field_clear_line`
  (a path `width` metres across, its ends round), `_rect`, `_circle` and
  `_polygon` (any simple polygon by the even-odd rule: a band that bends, a
  bed beside a corner, a quad strip's outline), and lifted whole with
  `grass_field_lift(f, layer)`. Each clear walks its shape row by row over
  only the texels it covers and asks again only the cells it touched: a
  65 m by 300 m band laid as 300 quads a metre apart takes 1.6 ms, and as
  300 capsules 65 m wide 19 ms, against 36 ms when every clear rebuilt its
  bounding box (#1451). Those times are from before each clear
  also laid the points round a texel (below), and are to be taken again.
  Ground is cleared while any layer takes it. The map holds for each texel
  the share of 64 points round it that the clearings cover, so the lawn ends
  where the shape does and not at the nearest texel (#2203): within 5 cm at
  two texels a metre, whichever way the line runs, and with no seam where
  shapes are laid side by side. Clear to the line itself, with no half texel
  added. A path, circle or rectangle narrower than a texel takes whole texels.
  A blade is gone where its root's clearing, read between texels, is half or
  more, and shorter toward a clearing's edge. A change uploads the map again in the frame it is
  made (a few hundred kilobytes for a 200 m field at two texels a metre).
  `grass_field_cleared_at`, `_density_at` and `_height_at` read the map back.
- **Colour.** The field's material colour times its texture spread over the
  field's rectangle (`grass_field_set_ground(f, r, g, b, path)`, `""` for
  none), times the tint from root to tip with blades differing by
  `variation` (`grass_field_set_colours(f, root, tip, variation)`).
  `grass_field_set_blades(f, height, width, stiffness)`: 0.45 m, 0.06 m and 1
  by default. The sun on a blade's far side comes out on the near one, 0.67 of
  what it would reflect, as measured in grass (Sellers, 1985), so a field looked
  at toward the sun glows where it was black;
  `grass_field_set_translucency(f, share)` sets another, 0 for none. Toward a
  sun 40 degrees up the darkest tenth of a lawn's blades stands at 92 of 255 in
  green against a median of 115, where without it it was 48 against 75; from the
  sun's side, 128 against 151, the lawn stays as it was:

  ![A lawn looked at toward the sun, without and with the light through its blades](images/grass-toward-sun.webp)
- **In the rain** (#2196). Where the scene is wet (`engine.set_wetness`, the
  weather's) the blades darken by the rule of any surface that takes water in and
  by one porosity with the ground they grow on, 1 as made: wet through, a dark
  green keeps about half its light. A blade is as wet as level ground, whatever
  it stands on: bare ground on a slope is less so, by the square of its normal's
  height, so on a slope of 30 degrees the ground is three quarters wet and its
  grass all of it, and the grass is the darker there. `grass_field_set_porosity(f, 0.7)` keeps three tenths of the
  water on the blades' upper sides, where the sky and the lights shine in it as
  they do in a wet road's film: lawns glisten toward a low sun. They are then
  lighter than ground of porosity 1. A third number says how rough that water is
  (0.4, a look and no measurement). Dry, nothing of it is worked out
  (`tests/test_grass_wet.ae`).
- **Levels of detail.** Cells of 2 m, 4 m and 8 m, each of 128 blades: four
  times fewer a square metre at each step out, each four times wider, so the
  clumps far off cover the ground the blades near do. A cell is drawn at the
  finest level whose blade is at least `lod_pixels` wide on the screen where
  the cell is (1 by default, `grass_field_set_lod_pixels`), so a camera 170 m
  up draws clumps and one at head height blades, with no distances to tune.
  The nearest level's blades bend at their middle; the coarser levels'
  clumps are a triangle each, and they lie over further at each level out
  (their lean times 1, 2.25 and 3.5): a clump standing up covers a sliver of
  the ground seen from above, and the coarsest level is what a builder's
  camera sees of the whole field. Past `fade_start` the blades shorten into the
  ground, gone by `fade_end` (240 m and 300 m, `grass_field_set_fade`).
  Both are for a lens of 45 degrees up and down, or a wider one. A longer lens
  puts them as many times as far as it magnifies, so the grass ends where a
  blade is as small in the picture, not across the middle of it.
- **The budget.** `grass_field_set_budget(f, blades)`, 64,000 by default:
  past it the levels are coarsened, never within 12 m of the camera, and with
  every cell at the coarsest that level is thinned at random until the
  blades fit. What the grass costs is the pixels its blades are shaded at,
  which follow the blades; `grass_field_blades(f)` and `grass_field_cells(f,
  k)` say what the last update drew.
- **Shadows.** All three levels receive them; only the nearest casts (a
  blade's shadow further off is under a pixel). Every level goes through the
  depth prepass, so the blades a pixel has many of are lit once there.
- **Pushers.** The blades bend aside from the world's pushers -- a walker,
  a car, a blast -- each from its root, and stand again behind them over a
  recovery ([pushers.md](pushers.md)); `grass_field_set_pushable(f,
  response)` scales it (1 as made, 0 not at all).
- **Shading.** A blade is lit by what a blade needs and no more: its tint
  over the ground's colour, every light wrapped round it and let through it
  where it stands against the light, the key light's shadow
  and the clouds', the sky's light, the lamps of its cell and the air
  (`draw.meadow` in ae3d.shaders.lit, the same branch in the ray-traced
  shader), and the water on it where a field is told to keep some. Blades are
  thin, and a thin triangle shades every pixel of each
  2x2 quad it touches: lit through the scene's whole surface model, 64,000
  blades cost 2.6 ms where they cost 1.0 ms now.
- **Saved.** A field's models are not written to a scene file: the program
  makes the field again from its own map.

### On Vulkan: blades placed on the device (#1237)

On a Vulkan engine (`grass_field_new`, or `grass_field_set_device(f, true)`
for a program drawing the field itself) no cell is streamed. A compute pass
(`ae3d.vkgrass`, the shader `COMPUTE_GRASS_PLACE`) makes the blades the view
sees every frame from the same map, one blade an instance, and the draws
read their counts from indirect commands: the CPU sends the view's planes,
the eye and a few numbers, and nothing of a blade comes back. OpenGL 4.1 has
no compute and keeps the cells.

- **Placement.** A workgroup a 4 m tile of the square round the eye the fade
  reaches, in the strips of it the view crosses; a tile out of the view is
  dropped whole. A tile's blades are
  `grass_field_set_blades_per_metre` (48 by default) a square metre at
  their densest, each from its hash and the map under it: its root and
  ground, the density's share and the clearings as the cells had them.
- **Thinning without bands.** Blade i of a tile has the rank (i + 0.5) / N
  and is kept where its rank is under keep(d) = min(1, (D0 / d)^2), d its own
  distance: the blades a pixel holds are the same at every distance, and the
  count of a view grows with the log of its reach. A kept blade is drawn
  1/sqrt(keep) wider, so the cover holds; the last two fifths of a blade's
  keep shrink it to nothing, so it leaves without a pop. D0 is where a blade
  is `lod_pixels` wide, brought in while the frames before placed past the
  budget (counted from each frame slot's own copy once its fence has
  passed, so a count is never half-written) and held still within 15% under
  it: a still camera's thinning does not move. It follows the lens (one k times as long
  sees as many blades from a square root of k as far off), and after
  `engine.camera_cut` the budget takes its whole step from the new view's
  first counts, settled in eight frames; else it moves 2 % a frame.
- **Seen from above.** A thinned blade the eye looks down on grows, its
  width and length alike, and lies over, until the blades cover the ground
  twice over (at random, e^-2 of it, an eighth, shows between them): a
  builder's camera sees the field covered by tufts, a walker's by blades,
  with no level between. Weighted by how steeply the eye looks down and how
  thinned the blade is, so a blade at full density, or seen from the side,
  is as it was.
- **The cover, and a bound on it.** `grass_field_set_cover(f, cover, most)`
  (#1504): `cover` is how many times over the blades cover the ground from
  above (2 as shipped). A game whose ground is already turf sets 0: a
  thinned blade then keeps its own size and stance, neither widened nor
  grown nor laid over, and the turf shows between the blades, so a meadow
  does not change scale as a builder's camera zooms. `most` bounds the
  widening and the growth together, either way: no blade is drawn more
  than `most` times its size (0, as shipped, for no bound). From 60 m
  straight down over test_grass's field (320x240): 15,467 of the middle's
  19,200 pixels covered as shipped, 77 bounded at 1.5 times, 3 with a cover
  of 0 (its 5 cm blades under a pixel there), the same blades placed each
  way. `grass_field_cover(f)` and `grass_field_most(f)` read them back.
- **The blade.** A cubic Bezier from its root to its tip (Jahrmann and
  Wimmer; Ghost of Tsushima, GDC 2021): upright at the root, arched by its
  bend, its tip leaning along its way, its width tapering. Seen edge on it
  turns toward the eye by how edge on it is, so it never thins to a line
  that comes and goes. Its normal is the curve's, rounded across the blade,
  turned to the eye and drawn toward the sky with distance. Blades grow in
  clumps (a Voronoi cell of `grass_field_set_clumps`' metres, 1.1 by
  default) that share a way, a height and a shade, and splay out from the
  clump's middle.
- **The lean** (#1420). Which way the grass is laid, a texel at a time:
  a mower's roller lays a pass's blades the way it went and the next pass
  the other way, so seen down the stripes the blades leaning away show
  their lit faces and those leaning toward the eye their shaded side; wind
  flattens a patch the same way, and a path is trodden.
  `grass_field_set_lean(f, ways, kept, w, h)` takes a grid as the density
  does (a way in radians from +x toward +z, and the share of the clumps'
  own way and lean kept: 1 the field as it grew, 0 every blade laid);
  `grass_field_lean_line(f, ax, az, bx, bz, width, way, kept)` lays a pass,
  `grass_field_clear_lean` lifts it all. Read nearest, so a stripe's edge
  is sharp, from a word a texel after the map in the device's buffer; a
  field with no lean is placed exactly as before. `tests/test_grass` lays
  the left half toward the eye and the right half away under a low sun
  behind it: 139 against 207 of mean light, where the field as it grew
  gives 179.6 and 179.4.
- **Two templates.** A blade standing 24 pixels tall or more on the screen
  is drawn with seven rows (15 vertices), the rest with three (7): the
  rows of each crowd toward the tip, where the curve turns, and at the
  switch the two differ by under half a pixel.
- **Shadows.** The blades cast cascade by cascade: the compute sorts each
  into the cascades its depth along the view falls in (the next one too in
  the band the lit pass blends them over, and its height past either end),
  where it stands at least one and a half of that cascade's texels tall
  upright, and each cascade draws its own with the three-row template. Its
  shadow grows in over the next half texel, so none pops. A lamp's faces
  take the nearest cascade's, the blades round the eye.
  A cascade holds three quarters of the budget's casters. Where its
  blades outgrow that (a builder's camera, whose whole view lies in one
  cascade), it casts a share of them, steered from the counts read back
  and held still once they fit (#1501): the blades of the lowest rank
  within their keep, the same ones every frame, each as much wider as the
  thinning widens a kept blade. Cut where the room ran out instead, the
  blades past it went in whatever order the device placed them, and a
  still view's grass shadows flickered: 3185 to 4111 of a 320x240 frame's
  pixels moved between two frames, 16 with the share.
- **The budget.** 20,000 blades by default when the program sets none
  (64,000 for the cells, whose clumps were a triangle each).
  `grass_field_blades(f)` and `grass_field_cells(f, 0)` / `(f, 1)` read the
  near and far counts back, a frame or two behind.

`benchmarks/bench_grass.ae` times a 200 m field over a ground plane under a
sun with shadows, in a gusty wind, at 2560x1440 on an M1 Pro (Vulkan through
MoltenVK; it skips on a software rasteriser), each frame whole, the field's models in and out of the
renderer in alternating blocks, the fastest block of six; Vulkan at 1x MSAA
(a game drawing under TAA) and 4x (`AE3D_MSAA`):

| view | blades | Vulkan 1x | Vulkan 4x |
|---|---|---|---|
| builder, 170 m off at 45 degrees (the whole field), budget 16,000 | 16,000 | 0.67 ms | 1.34 ms |
| the same, budget 32,000 | 32,000 | 0.89 ms | 1.88 ms |
| the same, budget 64,000 (the default) | 64,000 | 1.02 ms | 2.57 ms |
| walker at 1.7 m, budget 16,000 (grass to the horizon, most of the frame) | 16,000 | -0.42 ms | 0.59 ms |

The blades the device places (#1237), on the same machine and field, its
ground covered from above (the cells left it bare between their clumps):

| view | blades | Vulkan 1x | Vulkan 4x |
|---|---|---|---|
| builder, 170 m off at 45 degrees, budget 16,000 | 14,673 | 2.37 ms | 5.82 ms |
| the same, budget 32,000 | 28,972 | 3.08 ms | 6.06 ms |
| the same, budget 64,000 | 57,941 | 6.15 ms | 8.59 ms |
| walker at 1.7 m, budget 16,000 | 15,464 | -1.89 ms | 1.07 ms |

Of the builder's 2.37 ms at 1x, the placement's compute is 0.5 to 0.7 ms and
the cascades' casters about 1.5 ms; the scene pass itself takes 0.24 ms
more. At 4x the blades' edges cost the scene pass 5 ms more. A walker's view
costs less than the bare ground, as the cells' does. These runs are the
fastest of six blocks on a shared machine, which moved a bare frame between
16 and 22 ms: read them to a millisecond.

From a walker's height the field costs less than the bare ground it hides:
its blades are lit for less than the ground's surface model, and through the
prepass a covered pixel of ground is never lit.

`tests/test_grass.ae` holds the map's heights to the centimetre, the
clearings to their shapes and layers, the levels to what a blade measures,
the budget, a still camera sending nothing again, the blade's root to its
cell and its ground, a cleared root growing nothing, and on both renderers
the field drawing over the ground, a pad cleared at run time showing the
ground, the nearest level's shadows, the prepass on and off alike and the
two renderers covering alike.

## Cloud shadows at the ground's scale

```
engine.set_cloud_shadows(e, 40.0, 0.5, 0.4, 0.6)   // metres, cover, softness, strength
```

The sky's own cloud shadow is cells of hundreds of metres to kilometres: one
tint over a builder's 200 m view. `engine.set_cloud_shadows(e, scale_m,
coverage, softness, strength)` shades the ground with a pattern of its own,
cells of `scale_m` metres (20 to 80 for a top-down or isometric camera),
`coverage` of the sky clouded, edges `softness` soft, the sun darkened by
`strength` under them, carried down the wind (`engine.set_wind`) at its
speed; projected along the sun, so a roof and the ground under its eave share
a cloud. It is a lookup in the lit pixel shader on both renderers, no
geometry, and needs no clouds drawn in the sky; 0 metres turns it off and the
sky's own clouds shade the ground as before. Kept in the scene file as the
Environment's `cloud shadow scale`, `cover`, `softness` and `strength`, and
set over the agent channel by `render.set`'s `cloud_shadows` (`[metres,
cover, softness, strength]`).

`tests/test_cloud_shadows.ae` holds the shaded share to the cover, the cells
to their size, the darkening to the strength and the pattern to the drift
the wind gives it, and on both renderers a 200 m ground seen from above one
tint without them and patched with them, the two renderers shading the same
patches.
