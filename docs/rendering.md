# What the engine draws, and how

The feature list in full, with the reasoning behind each. The [README](../README.md) is the short form.

## Features

- **Two renderers behind one interface.** `Backend` is a vtable both the OpenGL
  and Vulkan renderers fill in; a program picks its renderer with a constructor
  argument and nothing else changes. `tests/test_backend_parity` draws the same
  scene through both and compares them channel by channel across materials,
  textures, instancing, transparency, skybox, FXAA, bloom, shadows, multiple
  lights, a Gerstner ocean, an instanced voxel chunk, the clouds, the
  occlusion and instances placed as points. They agree to within 0.7% of
  channels, and CI fails if the generated Vulkan shaders fall behind the GLSL
  they are made from. The scenes a person looks at are held to each other
  too: `tools/scene_parity.ae` draws `zombie_city` from its seven views,
  `zombie_street` and `street_drive` on both at a fixed tick and compares
  them region by region ([testing.md](testing.md#the-scenes-on-both-renderers)).
- **The sun by the hour.** `engine.set_time_of_day(hours)` puts the sun where
  the hour does and sets the key light, the fog and a sky drawn from the same
  sun -- blue at noon, gold and red at dusk, moonlit at night -- so the sky,
  the clouds and the light agree; the editor has it as a switch and a slider,
  and the scene file carries the hour. Once the sun is 0.10 under the
  horizon the key light is the moon, across the sky on the sun's arc, and
  the night is lit and shadowed from above; the sky stays the hour's whatever
  the key light is, with the stars and the moon's disc over it at night
  (#526). The sun's disc is the sun's size (the one `engine.set_sun_size`
  gives the rays' shadows, else the real 0.53 degrees) and the moon's its
  0.52, each drawn as radiance, not as the sky's shown colour: the light it
  gives over the solid angle it fills, the sun's darkened toward its limb,
  at most 512 a channel, so with bloom on it glares (#1395). Drawn as shown
  colour it was clamped to the frame's white, a flat coin 2.8 to 4.3
  degrees across. A light gives the side turned from it nothing (#2044): what
  is lit there is lit by the sky, an environment map or the light probes, and
  is black where a scene has turned them all off (`core.GI_OFF`).
- **Ground that holds up to the horizon (#737).** Scene textures filter
  across up to 16 texels at a slant (`engine.set_anisotropy`, both
  backends), so ground ahead of a walker stays sharp where one mip blurred
  it: a 1 m checker's detail at a grazing view reads 71.7 at 16 against
  44.6 at 1 (`tests/test_anisotropy.ae`). A material can break up its
  repeat (`material_set_tile_breakup`: hex-tile sampling, three offset and
  optionally turned copies blended, Mikkelsen 2022), vary its albedo over
  world patches (`material_set_variation`), and add its own textures again
  at a finer scale near the eye (`material_set_detail`), for the grain a
  texture magnified at the feet does not have. `tests/test_tile_breakup.ae`:
  a repeating noise wall's frame matches itself a tile over at 0.94 and at
  0.01 broken up; varied, a white wall's spread is 0.076 against 0.002;
  the detail layer takes a magnified wall's grain from 16.8 to 46.1. A
  layered ground's detail is its first layer's colour and normal (#1921,
  `tests/test_ground_layers.ae`); textures read on the three planes have none.
  Hex offsets, ember cells and glitter facets use an integer cell
  hash ([PCG3D](https://jcgt.org/published/0009/03/02/)) so rounding a
  sine cannot relocate a grain between renderers. Glitter blends adjacent
  footprint levels as the camera pulls away. The tile test compares flash
  positions and measures texture grain using a common trilinear sampler,
  since [anisotropic footprints vary by implementation](https://docs.vulkan.org/spec/latest/chapters/textures.html#textures-texel-anisotropic-filtering).
  `material_set_triplanar` maps a material from the world on three planes
  (slopes and cliffs without stretch, whiteout-blended normals), and every
  normal map's averaged-away bumps widen its roughness (Toksvig's idea; the
  map's levels keep in their alpha how rough what they hide is), so a
  highlight over bumps finer than a pixel spreads instead of sparkling.
- **Instances as matrices or as points.** An instanced model carries a
  matrix, a colour and a phase per instance, or -- `model_enable_point_instancing`
  -- a position, a scale, a colour and a phase, and a particle's alpha, life
  and turn, in twelve floats, with the
  model's own rotation and scale applied to all of them in the shader. A
  million grains of sand that all move in a frame are a 32 MB stream
  instead of an 80 MB one built matrix by matrix, on both backends. An
  instanced model is its instances, however many: it can be added with none
  and filled later (`model_set_instance_draw_count` up and down its
  capacity, a city streamed around the camera), and with none it draws and
  casts nothing, not its mesh where it stands (`tests/test_instance_streams.ae`
  holds the two backends to the same frames as the count, the places and
  the colours change).
- **Skinned crowds in one draw.** A figure's walk is baked once into a pose
  bank (a texture of bone palettes); every instance carries its own phase and
  is posed from the bank in the vertex shader. A crowd of the real 26,636-
  triangle zombie is one instanced call per distance tier, and the bake is
  *in place*: the clip's travel is taken out of the poses and handed back to
  the simulation as speed, so feet plant instead of skating and nothing
  snaps at the loop. A bank's texture is made once, by whichever model over
  it draws first, and every model over that bank draws with it (#1396), so a
  crowd of many figures over shared banks needs one set of images a bank.
  People who each have a skeleton and takes of their own need a bank each,
  and there may be any number of them: the sets, and the blocks the draws'
  values go in, grow with what a frame draws (#2064). They were 16 and 1024
  a frame, and what came after was not drawn: 24 people over 24 banks were
  16 (`tests/test_pose_bank_sets.ae`).
- **A data-oriented ECS** (`ae3d.ecs`): entities as integer handles, components
  in dense columns a system walks in one pass, a crowd rendering straight from
  the position column's buffer. The crowd step, separation grid and
  distance bucketing are `ae3d.horde`, over those columns and the job pool.
- **Physically based shading**: metallic/roughness materials as glTF 2.0
  defines them (its appendix B: a metal reflects its base colour, a light's
  highlight and the surroundings' reflection are one microfacet term, held to
  give back the same light by `tests/test_direct_light`); what is no metal
  reflects 0.04 of the light head on, or by `core.model_set_reflectivity` up
  to a gem's 0.16; the key light and any directional light reach every pixel, and every point and spot
  light the scene registers, however many, lights what it reaches through
  clustered shading (`ae3d.lightgrid`, [Lamps](#lamps)); a spot light
  (`core.light_spot`) is a point light confined to a cone about its
  direction, whole within an inner angle and gone at an outer with a smooth
  fall-off between, which is what a headlight is -- normal mapping, baked per-vertex occlusion and
  screen-space ambient occlusion from the scene's depth (`engine.set_ssao`,
  both backends), the key light's shadow in four cascades that a moving camera does not
  move ([Shadows](#shadows), both
  backends), volumetric clouds and their shadows, a sky drawn from the sun by
  the hour or a painted one, fog mixed in as light before the frame's one
  tone curve, volumetric fog on Vulkan (the sun's shafts, shadows through
  the air and lamps glowing in it; [Volumetric fog](#volumetric-fog)),
  MSAA, FXAA and bloom, a colour grade from a strip PNG or a .cube
  ([Colour grading](#colour-grading)). Screen-space reflections on wet
  surfaces on Vulkan.
- **Polished planes.** Call `engine.set_ssr_roughness(e, roughness)`
  alongside `engine.set_ssr` to give the plane a uniform finish on Vulkan
  and OpenGL. Zero is a mirror. Positive values up to one spread the
  reflection over the lobe of that roughness. A negative value restores the
  default puddles. A finish of 0.05 or less follows one ray a pixel, and zero
  skips both blur draws. Zero strength skips the reflection draw too. Neither setting
  changes the reflections produced by ray tracing.

  The view and the **reflection roughness** field in the inspector keep
  this setting even when reflections are disabled. To try a different
  finish at runtime, send `{"op":"render.set","ssr_roughness":0.15}`.
  This preserves the plane height and strength. Read all three back in
  `frame.stats` under `render`. Screen-space reflections fade near the
  frame edges because they cannot recover objects outside the view.
- **Wet roads.** The reflection (`engine.set_ssr(e, on,
  road_height, strength)`) is Fresnel-weighted -- little from a camera
  looking down at the road, most at a grazing look -- over a puddle mask in
  the road's own metres: still water in the puddles mirrors sharply, the
  damp tarmac between them dimmer and rough. It follows rays over what the
  screen shows (`ae3d.shaders.march`), to the horizon: one from still water,
  with 48 looks at the depth, and six from damp tarmac, 16 looks each, spread
  over its lobe. The tarmac shows their mean, and a ray that meets nothing
  counts for the sky that is there already, so a board in the road softens at
  its edges as its colour does, the more the higher up it is (#1927). Each ray
  leaves the surface by the way it faces, which the depth beside it tells, so a
  road that climbs or leans mirrors what stands on it where it stands; puddles
  lie level and thin out on a grade, none past one in twenty (#1926). A mean
  of six rays leaves a fine grain in a single frame, which goes where frames
  are folded together. What a ray stands for, where that is wider than a pixel
  or so, is read from a quarter-size copy of the frame,
  each the light of the texels it stands for, out of an image that stays
  in the cache -- across the full frame the scattered taps missed it at
  every one, 1.3 of the city's 4.3 ms of reflection. The base
  reflectance is water's 0.02: the frame is light, so a lamp is the thousand
  times its tarmac it is, and two percent of it is the streak every wet
  street has. What the march finds stands in place of the sky the road
  reflects there, it is not added to it (#2057): each opaque pixel leaves in
  the frame's alpha how much of its light is that reflection
  (`ae3d.shaders.film`), and the pass takes it out as far as the ray hit. A
  dark wall then darkens the wet road under it, as it does in the rain.
  `road_height` is a limit: only what lies there mirrors, read from the depth
  with a tolerance of what one pixel spans there, since a multisampled frame's
  depth is a sample's and not the pixel centre's. On Vulkan
  `engine.set_ssr_any_height(e, true)` takes the limit away, and whatever
  is wet mirrors, at any height: a hill road, a kerb, a second level. The
  puddles are then the surface's own: each leaves in the alpha how smooth the
  water on it lies (its wetness, its porosity, `core.model_set_wet_roughness`,
  the rain's rings), in steps of 0.012 of roughness up to 0.7, past which
  nothing is added. Give it a `strength` of 1, for how wet the world is counts
  already. A coat (a car's paint) and a metal keep the sky's and the probes'
  reflection. The march asks the same of
  what it meets: a ray leaves the plane upward, so the plane is never in its
  way, though far off, where one pixel of depth covers metres of it, it
  looks so. What stands less than a pixel and a half over the plane counts
  as the plane (#1944: a long road mirrored itself from a straight line up).
  The critique
  counts the reflection as the share of the road band the mirrored scene
  lifts by a visible step (13.6% in the street, wanted 5%), not as cells
  that go white -- the mirror did that; a wet road does not. One pass on
  both renderers, from the same shader, each reading its own scene depth
  (OpenGL's since #491): street_drive's road band is 0.34 of 255 apart
  across the two with it on.
- **Models compose.** A model keeps its own transform and composes it onto its
  parent's, so bones are ordinary models: a clip exported from Blender drives a
  bone exactly as it drives a part, and `ae3d.ik` solves a limb of bones
  without being told they belong to a skin.
- **The sea mirrors the sky drawn (#742).** `water.simulation_set_sky_capture`
  reflects the frame's own captured sky and lights the water by its
  irradiance; the underside is drawn only when the eye is under the surface
  over it (`tests/test_water_sky.ae`).
- **Bodies that float (#637).** `water.simulation_height_at` and
  `simulation_normal_at` are the sea's surface on the CPU, the vertex
  shader's four trains summed the same way (a drawn vertex is within 3
  micrometres of the height the query gives over it), and
  `buoyancy.floater(sea, body, half)` floats a body on it: its box as four
  columns over its bottom corners, each pushed up by the water it displaces
  and held back at a share of critical damping, so it rights itself and
  rolls with a swell. A box half water's density settles 0.51 under, a
  quarter's 0.25, and on a 2 m swell one rises and falls 2.08 m
  (`tests/test_buoyancy.ae`). `ae3d.ripples` draws the small waves bodies
  make over the swell (`water.simulation_set_ripples`): a damped wave
  equation a floater disturbs as it moves through the surface, so a boat
  leaves a wake and a bobbing crate rings the water.
- **Water that runs over the ground (#744).** `ae3d.shallow` is the
  shallow-water equations over a square near the player, a depth a cell
  and a discharge a face, over whatever ground the caller gives
  (`shallow_ground_from`): gravity drives each face down the water's slope,
  carried by the water above the higher of its two beds, so a dry bank
  stays dry and water over any ground stands still when its surface is
  level; a cell gives no more than it holds, so the volume is the volume;
  a little viscosity takes the grid's own two-cell ripple out of a front.
  `shallow_fill_box`, `shallow_add` and `shallow_clear` put water in and
  take it out, `shallow_level` and `shallow_depth` read it, and
  `shallow_model` draws it as a heightfield, tucked under the ground where
  dry, moved each frame by `shallow_refresh`. A lake over a bumpy bed stays
  level to a tenth of a millimetre, a dam breaking keeps its volume to a
  part in 10^11, a small wave runs at 3.25 m/s against sqrt(g h)'s 3.13, a
  dam's front over a dry bed at two thirds of sqrt(g h0), and a wave runs
  up a beach and falls back to rest at its level (`tests/test_shallow.ae`).
  With 3.5 m of water a frame costs 0.24 ms at 128 x 128 cells and 1.28 ms
  at 256 x 256 (M1 Pro, -O2). `examples/flood.ae` lets a dam go down a
  street.
- **Water that is water.** A Gerstner sea with deep-water dispersion, shaded
  as one physically based surface: Schlick fresnel between the body of the
  water and the reflected sky (the scene's own skybox image, where it has
  one), GGX glitter from the sun, light through the crests, whitecaps on the
  steep faces, ripples finer than the mesh from scrolling noise slopes,
  fogged the same way as the shore beside it and tone mapped with the rest
  of the frame. The shore itself
  comes from the scene's depth, captured after the opaque pass on both
  backends: shallows go clear over the sand and a foam line runs along the
  waterline. From underneath, the
  surface is the sky through the swell and the seabed is lit by a two-scale
  caustic web with a chromatic fringe.
- **The sun's glint by the wind (#2117).** A calm lake throws the sun back as
  a glint about as sharp as its disc. `water.simulation_set_wind(w, metres a
  second)` adds the slopes of the ripples too small to be drawn, 0.00356 U -
  0.005 by Cox and Munk's photographs of the sun's glitter (1954), and the
  same light goes wider and dimmer: at 5 m/s the glint's top is a five
  hundredth of a calm's and it sends up 0.95 of the light
  (`tests/test_gpu_sea.ae`). `water.simulation_set_glitter(w, roughness)`
  sets a calm's own roughness (0.07 by default, the least), and
  `water.simulation_roughness(w)` says what the two come to. The lamps' paths
  of light take the same. The drawn waves do not follow this wind: they are
  the water's own settings. Both are saved in scene files.

  ![A calm lake's glint, and one in 5 m/s of wind](images/water-glint-wind.webp)

- **Water lit as the ground beside it is (#1190-#1194, Vulkan).** The sea's
  pixel shader reads the frame's camera and world sets as every lit surface
  does, with nothing copied: the sun's (or the moon's) cascades and the key
  lamp's cube shadow its glitter, body and crest light, as dark as
  `water.simulation_set_shadow` says (1 takes all of the key light, the
  sky's light stays); the clouds' shadows drift across it; and the light
  grid's lamps lay their paths of glitter on it and light its body within
  their reach, through their own shadows. Its key light is the scene's key,
  the sun by day and the moon by night, not the first lamp in the list.
  What it reflects is kept apart from what it lets through (premultiplied
  by its coverage): the body thins with the depth under it, the mirror and
  the glitter do not, so a clear shallow is seen through from above and
  still mirrors the sky at a grazing look. The light through the crests
  takes a tint and a strength, `water.simulation_set_crest_light(w, r, g,
  b, strength)` (0.0, 0.06, 0.04 and 1 by default; 0 for none), saved in
  scene files. A water draw costs what any draw does: its blocks are filled
  by copies resolved once (41 surfaces, 0.5 ms of CPU a frame against 7.3
  before; `benchmarks/bench_water.ae`); the shadows and the clouds add
  about 3 ms of GPU to those 41 at 2560x1440, 4x MSAA, on an M1 Pro.
  `tests/test_water_light.ae` holds the shadow, a lamp at night and the key
  light; `tests/test_gpu_sea.ae` the lighting point by point.
- **Volumetric clouds.** A layer of cloud marched in the sky shader over
  whatever sky is set, built the way a production sky builds it: a weather
  map says where cloud is and what kind, from a low stratus to a tall
  cumulus, with flat bases at the condensation level; a tileable
  Perlin-Worley cube gives the body and a Worley fractal erodes its edges;
  close up a detail cube of curl noise turns the sample position and its
  own Worley fractal breaks the edges into wisps at the base and
  cauliflower above (#317). Each sample is lit by the sun through the
  cloud over it, in three octaves of Beer's law each with its own
  two-lobe phase, flatter each octave and half the one before's weight
  (Wrenninge's multiple scattering), with the powder darkening, and by the
  sky. It is lit in radiance as the ground is -- the key light's
  irradiance, a thick cloud giving it back as a white surface of albedo 0.9
  does -- and laid over the sky's radiance before the frame's one tone
  curve, so a crown in the sun is as bright as it is and the exposure
  follows it: a cloud lit from behind the eye shows at 204 where a white
  wall square to the same sun shows at 225 (one scattering left it at 0.3
  of the sun). The noise is baked
  once at start into a 2D and two 3D textures (`ae3d.cloudnoise`), so the
  march is a fetch a sample. The march runs in a cloud pass of its own
  before the scene, at half the frame's size, half the steps a frame with
  the dither turned every frame, each texel folded at an eighth into its
  history read back from where its direction was last frame (#317): the
  march's grain averages away, a view reached by turning matches one held
  still, and the sky draw only reads the result. The sky's light (the
  capture) follows the clouds every half second of drift and the eye
  every 16 m. Over smooth_terrain's view at 2560x1440 on an M1 Pro the
  clouds are 4.0 ms of the frame on OpenGL and 9.1 ms on Vulkan, where
  marched in the sky draw at every pixel they were 12.8 and 24.6. The
  sky is drawn after the opaque geometry, so a GPU that shades in draw
  order spares it the pixels the ground covers. The ground computes
  the same weather field where the sun's ray meets the layer, so their
  shadows cross the terrain as they drift. One call,
  `engine.set_clouds(cover, speed)`, on either backend; they drift down the
  world's wind (`engine.set_wind`) at `speed` times their own pace.
- **Weather.** `ae3d.weather` puts rain, snow, dust or a storm over any
  scene with one call: `weather_set(w, STORM, 0.8)`, or a sky that clouds
  over and rains nothing (OVERCAST); and it changes while the scene runs
  ([Weather that changes](#weather-that-changes-1933)). The particles are point
  instances sent to the device once and moved there by the vertex shader
  ([Drift](#drift-points-that-travel-by-themselves-1961)), in a box that rides
  ahead of the camera, so a hundred thousand drops cost the processor what
  one does wherever the eye goes; rain falls fast, snow is a flake swaying down, dust
  a mote carried by the wind, and each is drawn as the line it crosses past
  the camera while the shutter is open
  ([Streaks](#streaks-points-drawn-as-the-lines-they-cross-1905)), so rain
  comes at a camera that drives. Each kind sets the fog it
  brings, the cloud cover, the sky's overcast (`engine.set_sky_overcast`:
  that much of the sky a covered one, grey or ochre, three times as bright
  overhead as at the horizon as the CIE's overcast sky is, which the clouds'
  ambient, the light on the ground, the fog and the reflections follow) and
  dims the sun; a storm adds lightning, the key light thrown up for three
  frames every few seconds at the storm's own beat. What the weather takes it gives back when set clear: the scene's
  own fog, clouds and overcast as they stood when the weather came
  (`engine.clouds`, `engine.sky_overcast` and their colour and drift are
  what the engine last set), and the key light's intensity, re-taken by
  `weather_relight` when the scene sets its light under the weather. The
  weather is a behaviour the engine runs; `tests/test_weather` holds the
  counts, the box, the sun, the fog, the sky given back and the lightning
  to their numbers. The editor runs the same module over its viewport
  through `engine.over`, an engine wrapped around a renderer somebody else
  draws with ([docs/editor.md](editor.md)); the agent channel sets the
  sky a weather brings by hand (`render.set` with `clouds`, `cloud_wind`,
  `overcast`, `overcast_color`) so a frame under it can be held against
  the clear one.

  ![Rain, storm, dust and snow over the island](images/weather.png)

- **Voxel worlds as a face mesh.** Only the faces that show, each corner
  carrying the sky it can see from the three voxels that crowd it -- the
  darkening in a crevice and the light on an edge a voxel world reads by --
  with the block kinds told apart through a palette image the world registers
  in memory. Surface nets over a signed distance field for the smooth kind.
- **Images the engine paints.** The skies, the sand and its normal map, a
  voxel palette, an island's albedo baked from its own height and slope: made
  by the engine from its own noise, registered under a name any texture path
  can use, nothing downloaded and nothing written to disk that need not be.
- **A camera that keeps out of the scene, and frames what it is shown.** The
  camera the engine flies is a sphere the static geometry keeps out: swept
  and slid, never inside a wall or under the ground, at 200 m/s as at a
  walk. One call places a camera where a model or a group fills a share of
  the frame from a chosen angle, its near and far planes fitted to it,
  whatever its size ([The camera](#the-camera)).
- **Also:** Perlin terrain, an OBJ/MTL loader, ray casting, keyframe animation
  in glTF's shape (step, linear, cubic), scenes that save and load with
  everything attached to them, a scene editor, and `AE3D_API=vulkan` to run
  any program on the other renderer.

![Twenty thousand zombies filling the street from end to end, seen from above the pavement](images/zombie-horde.png)

*`AE3D_CROWD=20000 AE3D_NEAR=28 ./build/zombie_city`: the near tier draws the
full mesh, the far tier the build's own 168-triangle stand-in, and past
eighty metres each zombie is a picture; the draw count does not change with
the crowd, and the simulation runs over the engine's job pool on every
core. Twenty thousand hold ~120 fps on an RTX 4070 Ti at 1280x720 with
the GPU shared, half a million 79.*

### Thin glass and moving contact shadows

Use a separate model for the panes so the frame and fittings stay opaque.

```ae
core.model_thin_glass(pane, 1.52, 0.72, 0.08)
```

The arguments after the model are the index of refraction, transmission
and reflection roughness. The pane shows the opaque scene behind it.
Reflection increases at grazing angles. The preset disables shadow casting
and sets a neutral surface on every material in the model. It treats glass
as a thin sheet with no lateral refraction or coloured absorption. Overlapping
panes are blended back to front.

On Vulkan every blended model of a view, glass, smoke or a mark, is drawn in one
order whatever order they were added in (#2040): the farthest first, by the
middle of its bounds. `core.model_set_draw_order(m, order)` places what a
distance cannot, the lower first: `core.DRAW_ON_GROUND` for a mark or a print on
the ground, whose one model may hold pieces all round a circuit and is under
every puff, then `core.DRAW_WATER` for a sheet of water, then 0, every other
model's. `ae3d.car`'s marks and ae3d's waters have theirs.

Run `examples/street_drive.ae` with `AE3D_CINEMATIC=1` to see the interior
through the windshield. Press C to alternate between tracking and chase.
For a close look at the tyre contact, compare `AE3D_PREPASS=1` and
`AE3D_PREPASS=0` on Vulkan with screen-space ambient occlusion enabled.

With a depth prepass, Vulkan computes occlusion from this frame's depth
before shading. Geometry omitted from the prepass cannot occlude at that
stage. A second resolve includes the completed opaque scene for water and
reflections. Without a prepass the renderer reprojects the previous frame's
occlusion, which can leave a short trail where a moving object uncovers
the ground. Ray-traced occlusion has its own path.

### Impostors

The third tier of a crowd is a picture. `tools/bake_impostor` bakes a
figure into an atlas: the figure seen from eight angles around it by eight
frames of its walk, posed exactly as the crowd poses it (its gait baked in
place into a pose bank, one instance at the origin), through a lens narrow
enough that the picture is near orthographic. Two atlases, read back
through the engine's capture channel (`engine.set_capture_channel`; no
effect -- post chain, reflections, occlusion -- runs over a channel): the
figure's **albedo**, before any light, and its **normals** in its own
frame. A crowd model whose mesh is one upright quad, given the atlases and
`model_set_impostor(m, cols, rows, width, height)`, draws each instance as
that quad turned to the camera, showing the cell for the angle the camera
sees the instance from (measured around its facing, the instance's own +X,
which is the crowd's yaw zero) and the frame its phase is at; the fragment
cuts it out by the atlas's alpha, turns the baked normal into the world by
the facing, and lights it with the scene's lights, shadow, occlusion and
fog like any surface. A lamp that warms the mesh beside it warms the
picture the same. The transparent pixels of an atlas carry the colour of
the nearest opaque ones (bled outward at the bake), so the texture's filter
and mip levels never blend a key colour into an edge.

### Impostors of still models

A tree far off is thousands of triangles over a few hundred pixels.
`ae3d.impostor` bakes any model that does not move within itself (a tree, a
rock, a mast; one mesh or several drawn over the same places) into pictures
of itself from every side and from above, and draws a sheet of 72 triangles
in its place, lit by the scene's own lit shaders:

```aether,fragment
tree = impostor.load("trees/oak_far")                     // tools/bake_far wrote it
colour, surface = impostor.name_atlases("trees/oak_far")
matter = 0                                                // the third picture, for one that has it
if impostor.matter_size(tree) > 0 { matter = engine.engine_load_texture(e, impostor.name_matter("trees/oak_far")) }
far = impostor.model(tree, engine.engine_load_texture(e, colour), engine.engine_load_data_texture(e, surface), matter, impostorspirv.impostor())
parts = list.new()                                        // the tree's instanced models: its wood, its leaves
list.add_raw(parts, wood as ptr)
list.add_raw(parts, leaves as ptr)
_ok = impostor.stand_in(parts, far, impostor.distance(tree, core.lod_lens(), 1080.0))
```

Make it in a script's `start`: the textures need the device, which starts with
`engine.run`, and before that `engine.load_texture` gives 0 and says so.

**Baked first.** `./build/bake_far oak.glb` writes `oak_far.png`,
`oak_far_surface.png`, `oak_far_matter.png` where it needs a third (below)
and `oak_far.json` beside the model, with no window and
no graphics device, and says the error in metres and the distance where that
is a pixel. Ship the files. A program that makes its models itself bakes them
as it runs: `impostor.bake_begin` reads the parts and hands the views to the
job pool's background workers, `bake_done` says when they are ready and
`bake_wait` takes them, so the start waits for nothing and the models are
drawn as they are until then; `impostor.register` gives the pictures names
the renderer loads as it loads files, and `impostor.unregister` lets those
copies go once it has (18.9 MB a kind). `impostor.bake` is the same at once: 0.7 s on eight
threads for a tree of 12,360 triangles, which is why it is the last choice at
a start.

**A file missing or old.** `impostor.load` returns null, with the reason in
`impostor.last_error`, for a file of its own that is not there, pictures of
another size than the JSON says, and files baked by another
`impostor.VERSION`; `impostor.model` returns null without all its textures.
`impostor.stand_in` then changes no part and returns false, so the trees are
drawn as they are.

**Letting go.** Take the stand-in off its parts
(`core.model_clear_instance_lods`), or the parts out of the scene, then
`impostor.dispose` it: the levels of every part share its hooks.

**The pictures.** 12 by 12 views over the upper half of a sphere, laid out
as half an octahedron unfolded, so they lie evenly and none is wasted under
the ground; 128 texels each way a view. The views are taken in the model's
bounding ellipsoid made a sphere, so a tall pine fills its cells as a round
oak does. One atlas holds the colour and the share of the texel covered, the
other the normal and the depth. Texels nothing covers carry what is nearest
them, so no filter or mip brings a foreign colour into an edge.

**Light and roughness by texel.** A third atlas is made only for a model that
needs one: its colour is the light the surface gives of itself (`emissive` and
its map) over the brightest there is, its alpha the roughness, the map's
counted. A block with lit windows has it as fine as the others; a model that
gives no light, and whose surfaces are 0.1 apart in roughness or have a map of
it, at half the texels each way; any other has none, and one roughness, the
mean. `impostor.matter_size` is its texels a side, 0 for none.

**The budget.** A kind of model is 1536 by 1536 texels twice, 6.3 MB on the
device in blocks with their mips (`impostor.bytes`); a wood of eight kinds is
50 MB however many trees it has. The third atlas adds 0.8 MB for roughness
and 3.1 MB for light. `--views` and `--cell` trade it: the size
goes with the square of each, the error in metres with one over the cell.

**Drawn.** The sheet is turned to the eye and pushed in and out by the depth
of the three views nearest the direction it is seen from, so what it passes
through, the fog and the occlusion meet it where the model's surface is.
Each pixel follows its ray into the three pictures by their depth and mixes
what it finds by how near each view is, so the picture turns without a step
as the camera goes round. This is the octahedral impostor
[Arycama's notes on impostors](https://arycama.github.io/2024/10/05/Imposters.html)
describe, with four things of its own:

- **The light is the scene's.** The hook gives the lit shader an albedo, a
  normal, a roughness and a place, and the shader does the rest, so the sun,
  the sky, wetness, clouds, fog and the shadows of other things fall on it by
  the same code as on the model. The key light's shadow is looked up where
  the model's surface is, not on the sheet
  ([lit-hooks.md](lit-hooks.md#what-a-hook-reads-and-writes)).
- **Leaves are not one leaf.** A texel holds many leaves, and light on their
  mean normal is not the mean of the light on them. The normals are kept as
  unnormalised means: how short one is says how far they were spread, and
  each texel's normal is taken that far from the mean, the same way each
  frame. Solid surfaces keep their mean.
- **Thin things stay.** The share a texel covers is kept as a share of the
  pixels, by a grain that is not the fade's. The grain is moved on by where
  the copy stands, so a tree behind another fills the holes of the one before
  it as its model would, and a copse six deep hides the sky as six rows do.
- **A tall model is not smeared.** A pine's cell is a square of texels three
  times as high as they are wide, and a pixel over it is read at the mip of
  its shorter side, in up to four places along the longer one, as an
  anisotropic filter reads a floor.

![One row of pines 400 m off and six: the trees, their pictures as they were, thin and pale, and as they are](images/impostor-copse.jpg)

**The change** is made by the copies' distance levels
([below](#distance-levels-for-an-instanced-models-still-copies)):
`impostor.stand_in` gives the first part the stand-in and hides the others
past the same distance. `impostor.distance` is where the stand-in's error is
a pixel, and like every level's distance it is written for one lens and one
height of frame and scaled for the camera's. The copies go on casting their
shadows through the mesh they had, so a shadow does not change where the
picture does.

In the wind (`core.model_set_sway`) the stand-in leans as the first of the
parts does, from the same foot at the same phase, so give the trunk the sway
the leaves have. Its leaves flutter over that: each pixel looks into the
pictures as far aside as the scene's own shake moves a leaf there, by how far
its texel holds normals every way, its height and how far out it is.
`impostor.stand_in` takes the sway from the first part; after a later
`core.model_set_sway` call `impostor.set_sway(far, part)`. The flutter has no
motion vectors of its own.

**What it does not do.** It is one metallic and one specular, the means over
its surfaces. Its light does not change after the bake: windows that go dark
need another. Seen from under the horizon it is drawn as
from the horizon. Rays (reflections, ray-traced shadows of other things)
meet the model's mesh, not the pictures. OpenGL draws no stand-ins: the level
before goes on there.

`tests/test_far_impostor.ae` bakes a tree from a glTF file and holds the
stand-in to it at that distance: from the side and from above, dry and wet,
under a high sun and a low one, what it covers, its colour over the whole and
block by block; and along a drive at 80 m/s across the change, that no part of
the picture steps from what the trees alone would show.
`tests/test_impostor_copse.ae` holds a copse one row deep and six to its trees'
own triangles, seen four times nearer: it takes as much of the sky's light, and
is as dark.
`benchmarks/bench_far_scenery.ae` measures a wood along a road with and
without them.

### One stand-in for a still thing of many models

A hall, a stand of seats or a yard of machines is hundreds of draws at any
distance. `ae3d.hlod` (#1960) bakes one stand-in for a list of still models,
or for a single one, and says what it gets wrong in metres:

```aether,fragment
s = hlod.load("far/hall_far")                             // ./build/bake_far hall.glb --from 180 wrote it
far = hlod.mesh(s)
engine.add_model(e, far)
g = hlod.group(s, null, models, null)                     // ae3d.lodgroup: the change by size on screen
```

The bake takes the distance the stand-in is first to be seen from, and its
measured errors choose between two ways, or both:

- **One simplified mesh.** Every model's triangles in one mesh, simplified
  until the surface is a pixel off at that distance on 1080 lines at 45
  degrees, with one draw a surface left. A texture that repeats within that
  pixel is drawn as its mean in linear light, and surfaces that are then alike
  become one; a larger texture is kept, the same picture the models draw with,
  so no atlas is made and none is held. A cutout's triangles go in as they
  are.
- **A picture from every side** (`ae3d.impostor`, above), where the mesh still
  has a triangle for fewer than 16 of the pixels it covers: leaves, nets,
  lattices. `hlod.picture_of(s)` is the impostor, its model made with
  `impostor.model` and given to `hlod.group` last. Its shadows are cast by the
  simplified mesh where there is one.

`bake_far --from` prints the triangles, draws and error of each, and the
distance where the error is a pixel. `hlod.bake(models, distance)` does the
same in a program for models it makes; `hlod.reduce` gives the mesh alone.
Models baked about the origin and drawn elsewhere, or many times, are given
their common parent as `hlod.group`'s second argument.

`hlod.load` returns null, with the reason in `hlod.last_error`, for a missing
file or one of another version, and `hlod.group` null where there is nothing
to change to; the models are then drawn as they are.

**What it does not do.** Instanced models are left out, as they have distance
levels of their own. A stand-in does not change with its models: one that is
moved, broken, repainted or lit otherwise needs
`lodgroup.pin(g, 0)` or another bake. Vertex colours and ground layers are
merged but not written to a file. OpenGL draws the mesh and passes over the
picture.

`benchmarks/bench_far_stand.ae` draws 24 halls both ways in turns, with the draws
and milliseconds of each. `tests/test_hlod.ae` holds the merged mesh to its models, the choice, the
files, and a drive at 80 m/s across the change in sun, under cloud and in fog.

### The crowd sorted on the device

On Vulkan a crowd's per-frame sort into its tiers is a compute pass. The
simulation keeps its columns -- a figure's position, yaw, phase and tint
-- and hands them to the device as eight floats a figure
(`device_crowd_update`); `crowd_sort_vk.comp` runs one thread a figure:
its distance to the camera on the ground, dropped past the cull, its tier
by the near and mid bands, its instance matrix from its yaw and the
tier's model's scale (the same matrix the CPU path builds), packed with
its colour and phase into that tier's stream, and counted into the tier's
draw command -- a workgroup at a time, so half a million figures are two
thousand atomics and not half a million. Every model that draws a tier
-- a body and its clothes, the fifteen parts of a modular character --
is a part with an indirect command of its own, its own index count over
the tier's instances, the sort's count copied into each. The tiers' models
(`device_crowd_bind`; two can share a tier, a body and its clothes) draw
by those counts through `vkCmdDrawIndexedIndirect`, the shadow pass too
over the same streams with the depth proxy's index count, and nothing
about the sort comes back to the CPU: no matrix is built, sorted or
uploaded there. The renderer records the fill and the sort at the frame's
start, before the shadow pass, once per crowd however many models draw
its tiers, with the barriers between last frame's reads, the reset of the
commands, the dispatch, the copy of the counts to the shadow commands and
the draws. `device_crowd_count` reads the counts of the last frame the
device finished, for a diagnostic. OpenGL 4.1 has no compute and keeps the
CPU sort (`crowd_tiers`); `device_crowd_new` returns null there.

The near tier's lit draw takes only the figures that can be in the frame
(#498). The renderer passes the sort its camera's eye, front and the half
angle of the cone through the frustum's corners. A near figure whose
sphere -- its near mesh's bounds measured from its feet, and a quarter
more for a walk's swing -- lies outside that cone is not written into the
second near stream the lit draws read. The near tier's shadow draws and
the rays still take the whole band, so a figure behind the camera casts
into the frame as it did. `device_crowd_seen` reads how many were in view.
In zombie_city at 20,000 figures (a fixed 1/30 s tick, 600 frames, the
best of five runs alternating with the tree before, 720p, RTX 4070 Ti):
with a 28 m near band, 1,275 + 1,600 of 2,211 + 2,371 near figures are in
view, and the opaque pass falls from 45.2 to 29.7 ms (15.7 to 20.6 fps);
at the default band (12 m at that count), from 26.3 to 18.5 ms (22.5 to
27.1 fps). The shadow pass, 18 ms either way, is then the frame's
largest; the crowd casts there by its far mesh, 168 triangles a figure.
The frame the cone draws differs from the tree before's by what the tree
before differs from itself run to run (mean 0.11 and 0.09 of 255, both
along the lit windows' edges).

### The cluster cut

On Vulkan a big mesh is drawn at the detail its distance needs (#536), the
way Nanite draws one (Karis, "Nanite: A Deep Dive", 2021). When a model of
8,192 triangles or more is added, `ae3d.clusterlod` cuts its mesh into
clusters of at most 128 triangles over 128 vertices, groups them by the
edges they share, simplifies each group to half -- the vertices it shares
with other groups held, so neighbours still meet -- and cuts the result
again, level after level, down to a single cluster: a graph of every
detail the mesh can be drawn at. A cluster carries the error of the group
that made it and of the group it was simplified into, each the furthest
the surface moved, measured against the triangles it came from. A view
draws a cluster where its own error, projected, is under a pixel and its
parent's is over: siblings compare the same two numbers, so a group is
drawn whole or its parents are, and the surface has no cracks. Pieces too
small to simplify -- a facade's stone trim is hundreds of little boxes --
go whole once the error allows their size. The graph is built once a mesh
and shared by every model of it; the zombie's body (26,636 triangles)
takes 0.21 s on an M1 Pro.

A frame never waits for a graph. It is built on the job pool's workers, or
read there from `ae3d_clusters` when an earlier run built it, and the mesh is
drawn whole until it is ready. Only the first frame waits: for the graphs of
the models added before it, all the workers building them side by side. A
model removed or given another mesh meanwhile drops what was being built.

Each frame `ae3d.vkclusterlod` cuts the graph on the device, recorded right
after the crowds' sort so it has run before the scene pass reads it: a
compute thread an instance's cluster keeps it where its error and its
sphere say, and counts its triangles into its instance's command for its
material; a scan lays the commands end to end; a third pass writes the
kept clusters' triangles into the frame's index buffer as the mesh's own
vertex indices. The scene's own pipelines then draw the mesh's vertex
buffer over those indices, one `vkCmdDrawIndexedIndirect` of every
instance's command for a material, so the lighting, the motion vectors and
the passes after are what they were. In zombie_city the stone trim of the
15 nearest blocks draws 36,194 of its 217,860 triangles, and the scene and
shadow passes fall from 109.18 to 108.64 ms on an M1 Pro at 2560 by 1440
(the city is bound by its pixels there, not its triangles); the frame is
the same but for the horde's animation, which differs run to run.

A crowd's near tier is cut too, figure by figure, since its figures are
where a crowd's triangles are. The cut runs over the figures the crowd's
sort kept for the tier, as many as it counted on the device, and writes
each index as the figure's slot in the tier's stream above the mesh's
vertex; the crowd's vertex shader in its pulling variant
(`crowd_pull_vk.vert`) reads the vertex, its skin and the figure from
storage, so the whole tier, however many figures and at whatever detail
each, is one draw. In zombie_city each of the horde's 400 figures is
30,364 triangles up close and every one within 600 m is drawn by the near
tier; cut, the horde and the trim draw 380,703 triangles a frame, and the
scene and shadow passes fall from 109.17 to 53.56 ms on the M1 Pro at 2560
by 1440 (8.8 to 17.1 fps).

`AE3D_CLUSTERS=auto|on|off` (`core.CLUSTERS_*`, `renderer_set_clusters`)
picks it: `auto`, the default, wherever the device has `multiDrawIndirect`
and `drawIndirectFirstInstance`. A model given distance levels of
its own is drawn by those (#1978). A skinned mesh outside a crowd, a crowd's
far tiers, a stream of points or a model with a program of its own is
drawn whole, as is a mesh once it is edited, and the shadow pass draws
every mesh whole (a crowd casts by its far mesh, as before). OpenGL 4.1
has no compute and draws every mesh whole. `AE3D_PERF=1` says what the
last frame's cut kept (`perf cut`).

### Vulkan submission counts

With `AE3D_PERF=1`, each `perf submissions` line gives the mean number of
draws, pipeline binds and material binds per measured frame. The depth
line counts replays separately. Opaque, grass and other draws add up to
the scene draw count before rounding. Material binds count changes in
the material set, so plain depth draws can have none. Compare the same
camera and simulation tick with `AE3D_PREPASS=0` and `AE3D_PREPASS=1`
alongside the GPU stage times.

### Light and the frame

The scene is drawn as light, into half floats (RGBA16F on both backends),
and becomes a picture once, in the composite: the frame's exposure, the
bloom, the ACES curve (Narkowicz's fit), the exact sRGB encoding and half
a step of dither so a dark gradient is grain and not bands. Everything
before it works in light: the multisample resolve weighs each sample by
how bright it shows (Karis), so a lamp at an edge does not alias as hard
as one sample would; the reflection adds two percent of a lamp, not of
white; the temporal pass clamps in the same weighting. FXAA, when it is
on, runs after the composite over what shows.

The bloom is a pyramid of the frame's light (Jimenez, "Next Generation
Post Processing in Call of Duty", 2014), on both backends: from half the
scene's size, halved down to six levels, each a 13-tap filter of the one
above; the first takes only the light past the threshold
(`engine.set_post`'s, in light at the frame's exposure, eased in over a
knee half its width) and averages its taps by brightness, so one fiery
pixel does not flicker its glow. Back up, each level is its own and a tent
of the coarser one's sum, the six averaged at the top: a lamp's halo and
the haze round it at once, carrying the light past the threshold and no
more. The composite adds it, by the intensity, before the curve. The
critique (`tools/critique_scene`) holds it to what a bloom does: the ring of
cells round the street's lights is 17% lighter with it, and half again as
many cells burn bright. Colour textures are stored
sRGB and sampled as light, data textures (normal maps, masks, the pose
bank, the clouds' noise) as their bytes. A cutout material's colour
(glTF MASK, `model_set_cutout`) keeps its cover with distance: on Vulkan
its mips are made on the CPU (`vktexture.texture_create_cutout`), each
texel's alpha the share of the full size's texels under it that the cutout
keeps, and its colour theirs, with none of the holes' in it. Where a texel
is a pixel or more the alpha is held to the one cutoff, as ever. Where the
picture is drawn smaller each pixel has a level of its own to be under
(`cut_away` in `ae3d.shaders.lit`; C. Wyman, M. McGuire, "Hashed Alpha
Testing", I3D 2017), so a card a fifth of which is leaf keeps a fifth of
its pixels at any distance, and a crown of such cards is a grey mass the
size it should be (#1362, #1353). The level comes from interleaved gradient
noise over the screen, moved on a step for each plane of the model, so
cards behind one another are thinned at different pixels. It turns each
frame where the temporal pass or DLSS folds the frames together, which makes
the greys smooth, and holds still otherwise, where a far card is a fine
grain. The depth prepass keeps the pixels the lit draw does, and the shadow
maps and the pick pass keep the same share, the shadow maps' holding still.
A surface that blends keeps the one cutoff.

A card with lines 3 texels wide every 16 (19 % kept), 2 m square, at 640
by 360, and what it kept of the pixels the whole card covers, before and
after (`tests/test_cutout_far`):

| Distance | 4 m | 8 m | 16 m | 32 m to 512 m |
|---|---|---|---|---|
| each level's alpha scaled to the cutoff | 0.19 | 0.11 | 0.01 | 1 |
| a level for each pixel | 0.19 | 0.19 | 0.19 | 0.18 to 0.19 |

![Crowns of cutout cards from near to far, each level's alpha scaled to the cutoff on the left and a level for each pixel on the right](images/cutouts-far.png)

`benchmarks/bench_cutout.ae`'s wood pays 0.1 ms for it in the scene pass and
0.05 in the shadows (RTX 4070 Ti, 2560 by 1440). `tests/test_cutout_mips`
holds the levels. The levels are made on
the CPU, each colour byte from light through a 4,096-cell table whose
cells are narrower than sRGB's nearest two byte bounds, so a byte is the
cell's or the next: the bytes `pow` gave, 4 ms a 1024-texel card, not
13 (#1443). A texture's copies and mips go into the upload batch a mesh's
go into, submitted ahead of the next frame, not a submit and a wait each:
48 textures of 1024 texels waited on the queue 49 times and now never do
(`tests/test_start_uploads`). An instance stream's first upload goes the
same way, so a mesh, a texture or an emitter that first appears in the
middle of a run does not hold a frame (#1731). Colours given as they should
look -- the clear colour, the fog, the sky, the overcast -- are taken
back through the curve to the light that shows as them
(`core.display_radiance`), so a fog of mid grey still shows mid grey at an
exposure of one. A capture channel passes through the composite
untouched: the surfaces' own numbers. `tests/test_hdr` holds both
backends to these, the curve's numbers against the frame's pixels.

### The sky's light

The sky lights the scene (#655), as bright as it is drawn and from the
directions it is in. Each frame, before the scene, the sky is drawn into an
octahedral map (256 texels a side, half floats, a texel of gutter round each
level so a filtered read at a fold is still the sky) without the sun's and
the moon's discs -- the key light is them -- and halved down its mips; from
it, on the device, two things the lit shader reads:

- the irradiance onto every normal, a 16-texel octahedral map, every texel
  of the capture's 16-texel mip weighed by the cosine and by the solid angle
  it covers (`dA / |q|^3` on the octahedron), so a surface takes the light of
  the whole sky over it and none of what is under it;
- the reflections, the capture prefiltered by GGX into six roughness levels,
  48 samples a texel read from the mip whose texels cover each sample's share
  of the lobe (filtered importance sampling), scaled by the split-sum table
  `ae3d.skylight` makes at start (Karis).

A surface's indirect light is its albedo over pi times the irradiance, by
`(1 - F)` and its metalness, and its F0 times the reflection; the occlusion,
baked and by ray, scales this term alone.

A sky that moves a little at a time -- clouding over, the hour going by, the
clouds carried on -- is captured over eight frames on Vulkan (#1953), as UE5's
sky light with its real time capture is: six bands of the march, cut so that
each has as much sky in it, then the mips, the irradiance and the levels, all of
the one sky the first band was drawn from. The light is made beside the one
shown, which goes to it by even steps over the next eight frames, so no frame
pays for a whole capture and none shows a step. A sky that is another is
captured whole in its frame, as the first is: another picture or kind of sky, a
clock that was set, a value gone by more than a hundredth of itself in one
frame. Once the sky stands, its light is the one captured whole, to the bit. One
camera a frame brings the light on, the window's, or a view's where no window is
drawn: a mirror's view adds no capture of its own. `tests/test_clouds` holds all
of it. OpenGL captures whole.

A scene with no sky of its own is
surrounded by its clear colour: a white matte surface under a flat sky shows
the sky's colour, and a black glossy one four percent of it
(`tests/test_sky_light`, both backends). A material that turns image-based
lighting off keeps the diffuse and loses the reflections.

### An environment map in place of the sky (#869)

`engine.set_environment(e, "studio.hdr", intensity)` (or `AE3D_ENV=studio.hdr`
with `AE3D_ENV_INTENSITY=2` on any program) lights the scene from a picture
instead of the sky model: a product, a model viewer or an interior has no sky,
and a render is matched against reference lighting. An empty path goes back
to the sky; a file that does not load leaves the sky (or the map before) in
place and `engine.environment_error()` says why.

The map is an equirectangular (latitude-longitude) Radiance `.hdr` (RGBE, flat
or run-length, the four mirror orientations of its resolution line) or OpenEXR
(`ae3d.envimage`, from the formats' descriptions, no library): scanline files,
HALF or FLOAT, R G B (A) or a lone Y, compression NONE, RLE, ZIPS, ZIP or PIZ
(`ae3d.exrpiz`, what Poly Haven's EXRs are), lines in any order and any data
window. PXR24, B44, B44A, DWAA, DWAB, tiled, deep and multipart files are
refused by name, and so is a map that is not twice as wide as it is tall (a cube
cross, a mirror ball; the error names its size). It is placed as a painted sky
is: the top row is the zenith and the middle column looks along +x. Its light
is the engine's radiance times `intensity`: 1 is the file's own values, and
exposure handles the rest.

The map can be turned about up: `engine.set_environment_yaw(e, degrees)` (or
`AE3D_ENV_YAW=degrees`; `engine.set_environment_look(e, intensity, degrees)` sets
the scale and the turn together). Yaw is in the sense the camera's yaw turns, so
a feature of the picture at some azimuth is seen that many degrees on from it, a
whole turn is no turn, and 0 is the map as placed above. It is one float
(radians) of `env_capture`, so turning the map, like changing its scale, remakes
the capture and its filters once (about 1-2 ms on the M6) and does not read the
file again.

To show the same map behind the scene, use
`engine.set_environment_backdrop(e, true, 1.0, 0.0)` or set
`AE3D_ENV_BACKDROP=1`. The last two arguments are a brightness multiplier
(0 to 64, `AE3D_BACKDROP_GAIN`) and a mip level (0 to 16,
`AE3D_BACKDROP_MIP`). A larger level softens the background. Both affect
only the background. Illumination and reflections keep their original
detail. The camera sees the same yaw and intensity as the lighting before
that extra multiplier, with HDR values preserved through compositing.

This uses the existing sky draw at far depth and the uploaded map's mip
chain. Disabling it or clearing the map restores the original sky and
clouds. By default a map only supplies lighting.

### Two maps mixed by a share (#2151, Vulkan)

A room lit by two sets of lamps is baked twice, once with all of them lit and
once with a few. As lamps go out its light goes from the one to the other:

```ae
engine.set_environment(e, "room_all.hdr", 1.0)
engine.set_environment_second(e, "room_few.hdr", 1.0)   // read here, once
...
engine.set_environment_mix(e, share)                    // 0 the first, 1 the second
```

Light adds up, so `(1 - share) A + share B` is what the two sets give together
and no approximation. The same serves the hours of a day each baked as a map, or
a door that opens on a lit yard. The diffuse light, the reflections, what a
mirror's ray that leaves the scene sees and the backdrop all take the same share;
a share of 0 is the first map's picture.

The share may be set every frame. It reads no file: the frame it changes in
remakes the capture and its filters, as a change of intensity does, and one that
stands costs nothing. The global illumination's probes learn a moving share every
eighth of the way and once more when it stands, since learning it whole takes all
their rays in one frame. The first map's yaw turns both; each has its own
intensity. A second map that does not load leaves the one before and
`engine.environment_error()` says why; an empty path lets it go. On any program:
`AE3D_ENV=a.hdr AE3D_ENV2=b.hdr AE3D_ENV_MIX=0.5`.

Surfaces baked with the same two sets of lamps are the program's own: two
textures mixed by the same share, in light and not in display values, stay in
step with it.

### Cast shadows from a panorama

For a panorama with one dominant sun, opt in with

```ae
engine.set_environment_sun(e, "daylight.exr", 1.0, 16.0, 2.0)
```

For an external file use `AE3D_ENV=daylight.hdr AE3D_ENV_SUN=16 AE3D_ENV_RADIUS=2`.
A positive `AE3D_ENV_SUN` selects extraction. The default radius is two degrees.

The last three values are the map gain, a linear luminance threshold
before gain, and a search radius in degrees (greater than 0 and at most
10). Choose a threshold above the sky around the sun and below the disc.
The brightest pixel locates the search, so a brighter reflection or a
studio lamp can become the key instead. Use `engine.set_environment` for
a diffuse sky or to restore the scene's own key.

The engine integrates the RGB above the threshold within that angle,
weighting pixels by solid angle. It uses the result as one directional
light. The remaining map lights the sky probes and reflections. The camera
keeps the original panorama. A second texture holds the residual light,
normally at most 1024 by 512. The lighting texture can use the original
size if downsampling cannot allocate its buffer. Rotation and gain update
both parts without decoding the file again. The search radius does not
set the width of a shadow's penumbra.

As with a regular map, a call before startup queues the path. During
rendering a failed load or a peak below the threshold returns false and
leaves the current light and map in place.

Run `./build.sh examples/environment_studio.ae && ./build/environment_studio`.
Use 1 for lighting only, 2 for a sharp backdrop, 3 for a soft backdrop,
4 to rotate the environment by 45 degrees, 5 for the outdoor sun,
6 for the workshop, O for a camera orbit, P to pause the light and
material animation, and R to reset the camera. The Vulkan chrome sample
uses a box-projected local reflection probe and refreshes two faces per
frame. The other samples reflect the filtered sky. The included workshop
is 1K. Pass a higher-resolution HDR file via `AE3D_ENV` for a sharper
background. This does not change the resolution of the reflection probes.

The map is the scene's **Environment** component's too (Nic, 875-7): the fields
`environment map` (a path; empty is the sky), `environment intensity` and
`environment yaw` (degrees, -360 to 360) are the engine's own, so the scene
file (`view.environment`: `image`, `intensity`, `yaw`, each written only when it
differs from none, 1 and 0), the editor's Scene panel (a Browse for the file),
`component.get`/`component.set` over the agent channel and a save game carry them
with no other change. Setting the path reads the file; the intensity and the yaw
never do. A path that does not load is refused and the field keeps the map that
lights the scene; a scene file that names no map puts the sky back.

It takes the place of the sky's capture and nothing after it: one quoted pass,
`ae3d.shaders.envmap.env_capture`, writes the 256-texel octahedral capture from
the map (a mip of the map chosen by its width, so a small sun spreads over the
texels it belongs to instead of aliasing), once when the map is set rather
than every frame, and the mips, the irradiance, the GGX-prefiltered reflections,
the split-sum table, the probes' sky and the water's reflection are the sky's
own path unchanged, so a frame costs what it always did. The map is the light
only: the sky model is still what is drawn behind the scene, the key light is
the program's own, and no ground albedo is laid under the horizon (the map has
its own ground). The map is held as half floats, so a texel's light is held to
65504.

The screen's occlusion (`engine.set_ssao`) is found before the scene, from
the last frame's depth, into an occlusion map: the positions rebuilt with
this frame's matrices, which is the last frame's geometry moved rigidly by
the camera's step, so each sample still lands on the image it was drawn in;
beside each pixel's occlusion, the depth it was found at. A surface reads
the map where it was last frame (its motion vector's other end) and takes
it only if the depth there is its own -- a corner just come round, a figure
just stepped aside, a pane of glass in front of what was there are not
occluded by what the map says -- and the occlusion darkens its sky's light
and nothing else: a lamp shining into a corner shines into it. It shows
from the second frame on, as the temporal pass's history does.

How much is hidden is counted, not guessed. A pixel looks along one slice of
the hemisphere over it, eight samples to each side, and marks what each fills
of the slice in a word of 32 sectors that weigh the same in the sky's light
(ground-truth ambient occlusion, Jimenez et al. 2016, with the visibility
bitmask of Therrien et al. 2023). The samples a thing gives count once, so
the ground under a body held close over it goes as dark as it should: at the
edge of a car's floor 50 mm up, where the rays take 79 % of the shown light,
the screen's pass takes 67 %; it took 8 %. The depth does not say how thick a
thing is: it is taken to be as deep as it is wide in the slice, half a metre at
the most (a sixth of the reach where that is more), and that deep where one of
its sides is not in sight. So a suspension arm near the lens is an arm and not
a wall (#2149): the ground between three bars 2 to 4 cm thick, a metre from the
eye, keeps 0.89 of the sky's light, where rays leave it 0.92 and the pass, with
things as deep as the reach is wide, left it 0.39. Looked straight down on, a
thing shows its top alone and mostly stands on what is under it, so it is taken
to be deeper than wide, up to ten times and the more the wider it is: the foot
of a barrier a metre high seen from an aerial has 0.76 of the light, where rays
leave 0.59. The slice is another at each pixel and counts by how much of
the normal lies in it, and the scene's shader reads the map through a 3 by
3 tent that keeps to the surface; under the temporal pass or the vendor's
upscaler it is another at each frame too.

On Vulkan the map is half the frame's size each way (#2116): each of its
texels is the occlusion of the frame's pixel at its corner, with the same
samples, and a pass of its own smooths it over the three by three texels
round each that are of its surface (within 5 % of its depth) before the
scene reads it. A quarter of the pixels: at 2560x1440 on an M1 Pro the
pass and its smoothing are 0.70 ms where the full-size pass was 2.1, and
over a plate covering 45 % of the frame occlusion adds 2.7 ms to the scene
where it added 4.4 (1.9 where it added 3.5 without the depth prepass). Its
grain, a pixel's at full size, is two pixels' at half: the smoothing is what
keeps it from showing. Against the full-size pass over boxes on the ground
and a wall, the half-size one differs by a tenth of what the occlusion
itself changes (a mean of 0.3 of 255 against 3.2). What it cannot find is what the
frame does not show: the underside of a high floor, a wall behind the camera.
Those are the rays' to find.

![A car's floor held over the ground: the pass as it was, as it is, and the rays](images/contact-occlusion.png)

The sky drawn from the sun is light, not a colour: by day it is Preetham,
Shirley and Smits' analytic sky, its luminance and colour in each direction
from the sun's height and the air's turbidity (`renderer_set_sky_turbidity`,
2.5 a clear day), at `core.SKY_PHOTOMETRIC` of the engine's radiance a
candela a square metre -- the scale at which an 18% grey card under the
noon sun shows mid-grey at an exposure of one. The sun is the same day's:
the clear-sky beam of the ESRA model through the air mass at its height
(`core.sun_light`, which `light_sun` and the hour's sun take their strength
from). At the day's noon, the sun 66 degrees up, the sky gives 0.547 onto
the ground and the sun 1.77, three and a quarter to one, the sky's light
two and a half times bluer than red, the same on both renderers to the
third place. Low down the daylight hands over to the dusk gradient the sky
had, where the analytic model is weakest; the night keeps a moon's light a
game needs.

Its colour is held to a daylight's: from the CIE daylight locus, where
measured skylight lies, to 0.005 over it in y, the greener side a clear blue
sky is on. The model's own fit falls 0.011 under the locus near the horizon,
which showed as a mauve band over every far hill (#1718).

### The probes' light

`engine.set_gi(e, mode)`, or `AE3D_GI=auto|rt|sky|off` on any program, picks
the light that is not straight from a light (#537): `core.GI_RT`, the
probes', the sky's light and every bounce of it, traced; `GI_SKY`, the sky's
light alone, above; `GI_OFF`, none, the direct light only. `GI_AUTO`, the
default, is the probes on a GPU that offers them and the sky's light
elsewhere: on OpenGL, on a device without `VK_KHR_ray_query` or without the
extended storage formats, and on a software rasterizer, which would trace a
frame's probes in seconds. `engine.gi(e)` says what is in effect.

The probes (Majercik et al., "Dynamic Diffuse Global Illumination with
Ray-Traced Irradiance Fields", 2019) stand in two cascades round the
camera, 32 by 8 by 32 each, 2 m and 8 m apart
(`renderer_set_gi_probes`), each at its cell's centre, so a floor or a wall
at a whole number of metres does not run through a row of them. A probe's
slot is its world cell modulo the grid: the grid scrolls with the camera by
whole cells and what a probe has learned stays where it learned it; a probe
come to a new cell starts over and counts as off until it has traced.

Use `engine.set_gi_update_interval(e, frames)` before startup or at runtime
to spread a Vulkan probe sweep over 1 to 16 frames. The default is 4.
The setter returns false for values outside this range and leaves the
last request intact. Read that request with `engine.gi_update_interval(e)`.
Longer sweeps reduce the steady ray budget and increase the delay before
a probe sees a change. The setting does not enable GI on its own.

When the clear colour lights a scene, an abrupt change in any channel
can refresh the whole probe grid on the next frame. The change in linear
radiance must exceed both 0.05 and half the brighter value. A gradual
fade keeps the normal sweep budget. Changing the clear colour behind a
sky texture or an environment map leaves that lighting alone.

In Night Line, press **G** to cycle through 4, 8, 16 and 1 or launch with
`AE3D_GI_INTERVAL` set to any supported value.

By default each frame a quarter of the probes trace 128 rays each, spherical Fibonacci
directions turned by a rotation of the frame's, through the frame's
acceleration structure (`ae3d.vkddgi`, a compute pass after the sky's
capture and before the scene). The structure holds every static mesh shown
when the probes are on, not only what casts a shadow -- a floor that casts
none still bounces the light that falls on it -- each instance's mask
saying which it is, and the crowd's figures by their pose frames and the
skinned figures as they are posed. A ray that meets nothing brings the
sky's light back from its sharpest level. One that meets a surface reads
its triangle by the instance's record -- the device addresses of its
vertices and indices, its materials' colour by their textures' mean light,
less what a metal mirrors, and its glow -- and lights it as the scene
shader lights a diffuse surface: its glow, the directional lights and the
frame's lamps through rays of their own toward each, and the probes' own
light of the frame before at that point, so the light bounces on, a bounce
a frame. A ray that meets a back is a probe inside something.

The rays are folded into each probe's two octahedra, a texel of gutter
round each: its irradiance, 6 texels a side, half floats (`RGBA16F`), every
ray by its cosine to the texel's direction; and its distances, 14 a side,
the mean and the mean square (`RG16F`), by the cosine to the fiftieth. A
texel keeps 97% of what it had, all of it new when the probe has just come
to its cell. A probe a quarter of whose rays met backs is off, and moves
out through the nearest back; one nearer a face than 15% of its spacing
moves toward the open side, never past its cell's 45%.

Light that changes at a stroke is learned at once, not eased into: the next
frame traces every probe and keeps none of what it held. A new environment
map, or the map turned or brightened (#1168), does it; so does the
directional light (#1155) when its radiance halves or doubles, is put out or
lit, or the sun turns more than 30 degrees, in one frame. A time of day
turning the sun a fraction of a degree a frame, or a cloud dimming it a
little, eases in as before. Cut to night, the probes were the day's light for
hundreds of frames, and the agent's explanation of a model the night left
dark read it as lit.

The lit shader reads the eight probes round a point, at the point moved off
the surface toward its normal and the eye: trilinear, each weighed by
whether it faces the surface and whether, by its distances, it can see it
(Chebyshev), small weights crushed. The near cascade blends into the far
one over its last cell, the far one into the sky's light over its own. The
result is the irradiance the sky's light was, so the rest of the shading --
the occlusion on it, the reflections -- is as it was.

The reflections take the probes too (#1372). Without them a glossy surface
reflects the open sky wherever it stands: screen and baked occlusion cannot
see a roof metres up, so a grandstand's steel underside, a garaged car or a
shutter shone as pale as the sky. The same probes, weighed the same way,
are read about the reflection and straight up (its luminance alone, which
every texel of a probe carries in its alpha, so it is no reading of its own),
and the sky is reflected as far as they see it: the larger of the two over
the open sky's irradiance the same ways. Straight up, a roof's underside;
about the reflection, a garage's walls; and the floor, which the sky's map has
as sky, is never over a point, so a surface in the open keeps its sky whole.
Frostbite's
specular occlusion by roughness (Lagarde and de Rousiers, "Moving
Frostbite to Physically Based Rendering", 2014, section 4.10) turns that
into how much of the sky a lobe keeps, a mirror losing it where its ray
meets the roof and a rough surface by its lobe; what is lost is the
probes' mean radiance about the reflection, the roof's own light, not
black. A polished steel block's top reads 199 in the open and 46 in a
garage, against 187 with the sky's light alone
(`tests/test_specular_occlusion.ae`); zombie_street's frame costs 0.03 ms
more of the GPU, within its rounds' spread. SSR and reflection captures
(#1322) draw the roof's actual picture over it where they reach.

A probe with nothing within its reach -- the box one and a half cells out
each way, where the surfaces it can light are -- is asleep, and a probe
inside something is off: neither is read by the shading, and each traces
one ray in four, spread over the sphere, enough to see geometry come near
or to find its way out. A probe that wakes keeps where it stands and has
its texels replaced whole at its next turn. In the city a little over half
the probes are asleep or inside buildings (301,424 rays a frame against
524,288 all awake); in the narrow street three quarters sleep over the
roofs (220,256). `AE3D_PERF=1` says how they stand (`perf gi probes_on=...
asleep=... inside=... untraced=... rays_per_frame=...`).

What it costs: 128 rays for each of up to 4,096 probes a frame, and a shadow ray
from each hit toward each directional light and each lamp in reach; the
two atlases and the rays take 8 MiB, 16 MiB and 16 MiB, the state 512 KiB.
`tests/test_gi` (lavapipe) holds the tiers to what they are for: a white
wall over a red floor, lit only by the sun off the floor, takes it red
(158 against 0 on the sky's tier); a sealed room under a grey sky stays
dark inside (3 against the sky tier's 134) and a glowing panel inside it
lights its far wall green; asked about the wall, the engine answers with
the probes' reading (ae3d.agent's explain), not the sky's. The ray suites
run again with the probes on, their crowds and posed figures read by the
probes' rays (`ci.sh`).

Changing a local lamp accelerates irradiance updates near its old and
new influence. Vulkan compares the packed lights, including the key lamp,
and bounds their changed volumes together. The box includes one extra
cell on each side. Two rotating windows of 24 probe updates keep changes
near a window boundary active for a full window. Inside this box, each
update keeps a fraction `min(0.75, 4 / (4 + frames))` of the previous
irradiance. A four-frame sweep keeps half. For equally spaced updates
with weight `h`, the mean age at an update is `frames * h / (1 - h)`
frames in steady state. This caps it at four while the box is active.
The distance
history and the number of rays per frame stay the same. Widely spaced
moving lights can put the space between them in the faster blend too.

### Reflection probes (#1322, Vulkan)

A box of the scene whose surfaces reflect what is seen from a point in it:
a car's paint by a pit building shows the building, a wet floor in a garage
the garage. Without one a surface reflects the sky's light, kept by the
probes' light to what reaches it (above). This is Unity's ReflectionProbe
with box projection, and UE5's box reflection capture:

```aether
id = engine.reflection_probe_add(e, core.vec3(0.0, 1.5, 0.0),          // seen from
                                        core.vec3(-4.0, -0.5, -4.0),           // the box's low corner
                                        core.vec3(3.2, 4.5, 4.0), 0.25)        // its high one, the blend in metres
engine.reflection_probe_recapture(e, id)                                // after what it sees moved
engine.reflection_probe_place(e, id, at, low, high, blend)              // moved: captured again
engine.reflection_probe_remove(e, id)
```

![A mirror floor and a red wall, without and with a probe](images/reflection-probes.png)

*`tests/test_reflection_probes.ae`: a mirror floor and a red wall under a
black sky. Without a probe (left) the floor reflects the sky. With one
(right) it reflects the wall where the wall's mirror image stands, meeting
the wall at its foot.*

A probe is captured when it is placed and when asked again, not every
frame, one probe a frame. The scene is drawn six times from its point (90
degrees, 128 texels square, six of the renderer's views) and the light is
kept from before the screen's reflections, the fog, the temporal pass and
the tonemap. In the next frame the six faces are laid into an octahedral
capture with the sky's layout (`ae3d.shaders.skyprobe`'s `probe_face`),
halved down its mips, and filtered by GGX into the probe's layer of the
maps, one pass a roughness level, by the sky's own filter. The maps are
one image of 8 layers of 6 levels, 128 texels at the first, which every
lit draw reads (world binding 6). A surface in a box reads the probe
box-projected: the ray from the surface to the box's far side, read from
the probe's point (Lagarde and Zanuttini, "Local Image-based Lighting With
Parallax-corrected Cubemaps", SIGGRAPH 2012). Within `blend` metres of
the box's sides the probe fades out, and the probe behind it or the sky
shows through. Boxes are laid smallest first, a small room's box over the
hall's around it. The sky in its faces is drawn without the sun's disc, as
the sky's own capture is: the key light is the sun, and its highlight is the
lit pass's own. Drawn into a face, a sun of a few texels at up to 512 times
the frame's white was spread over the box by the probe's filtered levels, and
a car carried with its probe read white (#1539). For the same reason a light's
highlight in a face is a fully rough surface's (#2070): where a wet road or a
polished floor flashes depends on where the eye is, and a flash taken at the
probe's point would be laid on everything in the box. The light is kept and
spread, as Unreal draws its reflection captures; what the window shows of the
road is not changed. A shader of your own reads it as `eye.wide_lights`.

A probe that moves with what it is about, the car a race follows, is
refreshed: `engine.reflection_probe_set_refresh(e, id, faces)` draws
`faces` of its six a frame, round robin (Unity's realtime probe, time
sliced), into six views of its own, and lays all six each frame. Placed
every frame with the car's position and a box about it,
`engine.reflection_probe_place` then only moves it, and its faces catch up
as they turn. Its point sits inside the car, so its faces would see the car
from within. `core.model_set_render_layer(m, k)` puts the car's pieces on
a layer of their own (0 to 31), and
`engine.reflection_probe_set_hidden_layers(e, id, 1 << k)` leaves that
layer out of the probe's faces while the cars beside it stay in. Any
camera can hide layers the same way (`core.camera_set_hidden_layers`, a
culling mask with the bits the other way round).

Set `AE3D_PROBE_SIZE` before starting Vulkan to choose a square face and
filtered map size. The default is 128 texels per side. Use 64 for distant
or rough reflections and 256 for polished objects. For a close-up of a
mirror with a mostly static scene, try 512. Other values fall back to 128.

Doubling a side quadruples the pixel count of the face targets and
filtered maps. The six mip levels of the eight-layer RGBA16F array alone
take about 5.3 MiB at 256 and 21.3 MiB at 512, before allocation padding.
The intermediate octahedral capture stays at 256 for smaller sizes and
grows to 512 for the largest setting. Its gutter doubles to two texels
per edge, keeping the same normalized coordinates at every resolution.
The number of faces updated per frame is independent of resolution. The renderer reuses one camera and six texture
handles across captures and allocates them only on the first capture.

What it costs: the maps 1.4 MiB and the capture 0.7 MiB, plus the six
face views' targets at 128 texels. In the test's two-model scene on an
RTX 4070 Ti a frame takes 0.34 ms with no refreshed probe, and 0.63, 0.72
and 1.11 ms refreshing 1, 2 and 6 faces a frame. A face is the scene drawn
at 128 texels, so its cost follows the scene's draws. A face is drawn as
a capture, as Unreal's scene captures and HDRP's probe frame settings
draw theirs: no grass, no ray tracing, no skinned figures or crowds, no
model under four texels across (its bounding radius under 0.031 of its
distance), no screen effects (occlusion, screen reflections, the temporal
pass, depth of field, motion blur) and so no depth split for them, and no
shadows unless `engine.reflection_probe_set_shadows(e, id, true)` asks
for the maps. Drawn with everything, a face cost Paddock's race 2.3 ms,
near the window's own frame at 1080p; with the grass and rays left out,
2.15 ms, 1.9 of it the opaque draws. The faces are drawn before the window's frame
sets anything of its own, so a probe's hidden layers never reach the
window's view. A capture is six small scene draws in
the frame it is asked for. In the shading, a pixel reads one texel per
box it is inside, and none outside every box. With the probes' light on,
the clear coat's sky reflection is held to what the probes see of the sky,
as the base's is: a coat under a roof no longer shines as in the open.

### Motion vectors

Beside its colour, every scene draw writes where its pixel's surface was
last frame: a second colour attachment of the scene pass (R16G16, texture
space, this frame's unnudged position less last frame's; multisampled and
resolved by the scene pass on Vulkan, a second draw buffer of the post
framebuffers on OpenGL resolved by a blit), cleared to zero, so a pixel
nothing drew has not moved. Every surface writes it before any branch of
its shader returns, and it is never a mix of two: a vector is a surface's. A
see-through draw writes its own only where it hides more than half of the
pixel, and leaves what is behind it its motion elsewhere: a puff of spray that
hides 2 percent of a wall is not where the wall came from. Many faint puffs one
over another keep the motion of what they hide. A program's own shader says it
the same way, with a `vec4` at location 1 whose last part is 1 or 0; one that
writes a `vec2` there writes it wherever it draws. The vertex stage carries the vertex's clip position now and then:
a model from its own matrix of last frame (`model_frame_done` keeps it at
every frame's end) and the last frame's view-projection, unjittered; a
merged batch or an instance stream, which carries no history, from the
camera's motion alone; a crowd figure -- whose slot in the stream is not
its own from frame to frame, since the sort reorders -- from where its
walk puts it: `model_set_crowd_walk(m, seconds)` names the cycle, and the
figure's previous pose is its phase a frame earlier, its previous
position a frame's travel back, from the pose bank's own travel, the way
its takes walk and as far as the figure is large: along its own +X, or as
`model_set_crowd_forward(m, ahead)` says ((0, 0, 1) for figures that face
+Z, as glTF's do; #2135); an impostor the same; the sky from the camera's turn; a skinned
model from its palette as last frame drew it as well as its matrix
(#639). The skeleton keeps that palette at each frame's end
(`skin.skeleton_frame_done`), and it goes to the shader as each bone's
matrix's top three rows (`prevBoneRows`), so both palettes fit the vertex
stage's uniform budget, which two whole ones were over; on Vulkan the
draw's block is 13,056 bytes, inside the 16,384 every device gives.
Without it, a limb that swung 20 cm in a frame read as still, and the
temporal pass smeared it into a ghost of where it had been. A mesh whose
vertices the program moves (`core.mesh_set_position`: a cloth, a dented
panel, dug ground) goes by them too on Vulkan (#2007): where they were in the
window's last frame is kept from the first of them that moves
(`geometry.mesh_last_places`, 16 bytes a vertex), goes to the device beside
the draw's block in the rows a skeleton's palettes use, and is let go of when
the frame is over. A mesh nobody writes keeps nothing and sends nothing. One
made anew (`mesh_clear`, vertices added) has the motion of its model alone,
since its vertices are not the ones they were; so has one of more than two
million vertices, and every one on OpenGL. What a morph target moves is on the
device alone (`ae3d.vkmorph`, #2017): in a frame a weight changes in, the
vertices are copied as they were before the morph writes them, and that copy
into the rows of each camera drawn, 36 bytes a vertex each time; a face that
holds its expression copies nothing. Capture channel 3 (`engine.set_capture_channel(e, 3)`,
`AE3D_CAPTURE=3`) draws the vector in pixels, a hundred either way across
the byte and 128 for still, and `tests/test_velocity` holds it against the
camera's own projection to the pixel. On Vulkan `vkframe.velocity_texture`
is the resolved target, which is what an upscaler is handed (#324).

With MSAA a pixel on an outline holds samples of two surfaces, and a render
pass resolves them by their mean, which is the motion of neither: a post that
stands before a far wall was looked for halfway between the two as the camera
passed. In a frame whose vectors something reads (the temporal pass, the
upscaler over time, DLSS, motion blur) a Vulkan frame's vectors are resolved
by a pass of their own instead, each pixel's that of its nearest sample
(`motion_resolve` in `ae3d.shaders.resolve`, #2078), as its depth is: 0.1 ms
more at 2560x1440 with four samples on an RTX 4070 Ti. OpenGL keeps the mean.

### Render scale

`engine.set_render_scale(e, scale)` (0.25..1; `AE3D_RENDER_SCALE=50` for
half) draws the scene at that fraction of the window's size: on both
backends the scene's own targets -- its colour, depth and motion vectors,
and the camera depth, the reflection and the temporal textures over them
-- are made at the scaled size and every pass but the composite runs at
it, and the composite draws the result to the window at the window's
size, which is the upscale. The answer is the scale adopted (clamped), so
a program stepping down a quality ladder knows which rung it got. An
upscaler that knows more than a bilinear sample -- DLSS (#324) -- sits
where the composite samples, handed the scene's colour, depth and motion
vectors at the scaled size and asked for the window's. The two that are tied to
no vendor are the spatial upscaler and the upscaler over time below.

### The spatial upscaler

`engine.set_upscaler(e, UPSCALER_SPATIAL, sharpness)`, or `AE3D_UPSCALER=1`
with `AE3D_UPSCALE_SHARPNESS=50` (hundredths), chooses how a scene drawn below
the window's size is made the window's. `UPSCALER_BILINEAR` (the default) is
the composite's bilinear sampling, as the render scale above always was, and it
stays as the fallback: a scale of 1, DLSS (which makes the frame's size
itself), a capture channel (data, not light) or a pass that would not build
leave the composite as it was. It is not tied to a vendor or a device: two
quoted passes (`ae3d.shaders.upscale`, one source for Vulkan's SPIR-V, OpenGL's
GLSL and the MSL) run wherever the scene does, which is what MoltenVK, an Intel
N100's iGPU and a Pi 5 get, none of which have DLSS (#867, #823 item 2).

The passes run after the temporal pass and before the bloom and the composite,
so the bloom, the haze and the tone curve work at the frame's size and see the
upscaled picture:

- **`easu`**, the upscale. For the output pixel's place in the scene, the 12
  texels about the four nearest (a 4x4 block without its corners) give the
  luma's gradient at each of the four by central differences; their outer
  products weighed by the place's bilinear weights are one 2x2 structure tensor,
  whose dominant eigenvector is the direction across an edge and whose
  coherence, gated by the gradient's size, is how much of an edge it is. The
  twelve are weighed by a Catmull-Rom cubic of their distance, measured in a
  metric stretched across the edge (so the kernel is narrow across it: sharp)
  and shrunk along it (so it reaches along it and the staircase is averaged
  away), and the sum is held to the range of the four nearest texels so the
  cubic's negative lobes cannot ring.
- **`rcas`**, the sharpen (skipped at a sharpness of 0). Each pixel's luma
  against its cross of four: out = (c - l (n + e + s + w)) / (1 - 4 l), with l
  the largest lobe (0.2 at a sharpness of 1) the pixel can take without leaving
  the range its five set, widened by a tenth of it above and a quarter below
  and never below zero light. Both limits are linear in l, so it is solved and
  not iterated: a flat area is not sharpened, a step edge gets the overshoot
  the limits allow, a lone bright pixel is not blown up. The pixel's light is
  scaled as its luma moved, so it keeps its hue, and a neighbour counts as no
  brighter than white (once exposed) or than four times the pixel's light,
  whichever is more: grey road beside a small red lamp stays grey, and is no
  darker than beside a white line.

Both work on the square root of the light, the perceptual space a hand-written
upscaler asks a linear frame to be put in: the scene is HDR (a sun is a hundred
times a shadow) and filtering light directly makes a bright edge a staircase
once it is tone-mapped. The root keeps the range and has an exact inverse, the
square. The sharpen alone needs the frame's exposure, to know where white is.

The algorithm's *shape* is the published description of FSR 1 (AMD's
FidelityFX Super Resolution 1: an edge-adaptive upscale over a twelve-texel
footprint, then a contrast-adaptive sharpen over a cross of five). The code is
written from that description and is this repository's own: the tensor, the
cubic, the metric's two factors and the sharpen's closed-form lobe limit are
not AMD's arithmetic, and none of the FidelityFX source (MIT licensed) was read
to write it. (If the FidelityFX source is consulted later, it is MIT licensed:
say so here.)

Two frame-size, scene-format targets hold the two passes' output, made the
first frame they run (a scene that never asks allocates nothing) and with the
frame. Views (several cameras) are drawn at their own size and never scaled, so
they never take the upscaler; they take the scene's post settings otherwise, as
the bloom and FXAA do.

Measured by `tests/test_backend_parity` on a sphere and a cube at half scale
(mean distance of the frame from the scene drawn at the full size, hundredths
of a step of 255): bilinear 124, edge-adaptive 67 at one sample, 113 and 65 at
4x, on both backends; the backends agree to the byte at one sample.
`tests/test_gpu_upscale` runs the two on the CPU over pictures with known
answers (a disk at half size against the full one, an aliased disk, a HDR
scene 0.4 to 120, a flat area, a lone bright pixel, a black ground beside a
bright edge), each with negative controls.

### The upscaler over time

`engine.set_upscaler(e, UPSCALER_TEMPORAL, sharpness)`, or `AE3D_UPSCALER=2`,
makes the window's picture of a smaller scene from many frames in place of one
(#2028). It is the engine's own and tied to no vendor: one quoted pass
(`ae3d.shaders.upscaletime`) of plain arithmetic with one colour output, on any
Vulkan device that draws the scene, MoltenVK's among them. It is off until a
program asks for it; no preset turns it on, and one that draws below the
window's size leaves it where it was asked for.

```
engine.set_render_scale(e, 0.5)
engine.set_upscaler(e, engine.UPSCALER_TEMPORAL, 0.5)
engine.upscaler_in_force(e)           // "over time", or what draws and why
```

It draws where the scene is smaller than the window and DLSS is off, in the
temporal pass's place: it does what that pass does as well, so `set_taa` changes
nothing while it draws. Where a device cannot read the scene's depth or motion
vectors, or the pass cannot be made, the spatial one draws and
`upscaler_in_force` says why; on OpenGL that is always so.

Each frame:

- **The scene is drawn a fraction of a texel aside**, the places of Halton's
  sequence (2, 3) in turn, 8 s^2 of them for a frame s times the scene's size (32
  at half, 18 at two thirds), and its textures are sampled one mip finer than
  the window's density.
- **This frame's light at a pixel** is the nine texels about it, each weighed by
  exp(-3 d^2) of its true distance d in pixels of the window, the nudge taken
  out, and what it is worth is those weights added up. The frames together are
  so one mean of every texel that fell near the pixel, as sharp as the window's
  size allows, where a curve through the scene's own texels stays as wide as
  they are however many frames are added. One frame leaves gaps between its
  texels, though, and so do few: a pixel is given that curve (Catmull-Rom's) as
  far as its history is short of four texels on every pixel, 16 frames at half
  the size, and what is known of it is then as much as of its neighbours. With
  the nearest texels alone, every edge of a followed car was a comb: a pixel a
  texel fell on had this frame's light, the next one last frame's.
- **The history** is read where the pixel's surface was, by the motion vector of
  the nearest surface of the nine, and the two are averaged by what each is
  worth, up to 31 frames. The history is held to the range of the nine's
  colours. Each read between pixels blurs it a little: of a detail four pixels
  wide, the finest a scene of half the size holds, half a pixel off costs 0.116.
  A history counts for no more frames than cost that much together, so a pan is
  made of the last few frames where the picture moves by parts of a pixel, and
  of all of them where it stands or moves by whole ones.
- **Uncovered ground.** Beside its light the history holds the depth of what it
  saw and how many frames are in it, in the one half float of the alpha. Where
  that depth is nearer than this frame's surface could have been, what stood in
  front has gone, and its frames are given up by as much of a texel as the two
  surfaces parted. A thing that goes with the camera, as a followed car does,
  keeps its own.
- **Thin things.** A wire a quarter of a texel wide is drawn in one frame of
  four. Where the history holds a surface in front of all nine texels, with
  farther ones on both sides of it, that stands still in the world, it was
  missed and has not gone: its light is kept and this frame averaged in, over 15
  frames at the most.
- **A small network, where a pixel moves** (#2001). Read between its pixels, a
  history is a blurred one, and how far to trust it is a guess the rules above
  make alike for every picture. A network of sixteen numbers in, two layers of
  sixteen and three out (`ae3d.neural`, 595 weights in `ae3d.upscaleweights`) is
  told the same evidence and leans from them for that pixel: towards this frame
  or the history, towards the nearest texels or the curve, and how much the
  history keeps that this frame shows no colour for. The four pixels a device
  draws together lean by one mean, or a leaning edge is a comb. It makes no
  colour: the pixel is still a mean of what the two hold, so it cannot put in the
  picture what was not there. Where a pixel stands still it is not asked, and the
  picture is the rules' to the byte: the mean of the nudge's round is the light
  over the pixel's own square already.

The network is plain arithmetic in the same pass, with no extension and no
vendor's library: the same on an NVIDIA, AMD or Intel card and, by MoltenVK, on a
Mac. It is on wherever the upscaler over time draws.
`engine.set_upscaler_learned(e, false)`, or `AE3D_UPSCALER_LEARNED=0`, leaves the
rules alone. `tools/train_upscaler.ae` makes the weights on the CPU in six minutes,
from 1200 drawings it makes up: shapes at random, striped, checked, spotted or
plain, that turn and go past each other. No picture of any game or test is in
them. Half the size on Vulkan,
the mean distance from the picture of many samples in steps of 255
(`tests/test_upscale_time`):

| | bilinear | the rules | with the network |
|---|---|---|---|
| standing still | 4.38 | 1.40 | 1.40 |
| followed at 27 m/s | 4.27 | 3.73 | 3.07 |
| panning at 3.6 m/s | 4.26 | 2.95 | 2.34 |

`examples/race_track` at 1920x1080 from 960x540 on an RTX 4070 Ti, the mean of 490
frames, runs back to back: the passes after the scene less the tone curve take
0.02 ms bilinear, 0.20 by the rules, 0.45 with the network and 0.69 with DLSS at
its performance mode. The same frame of it at 100 percent, in that order, a car
followed (above) and the road's edge going by (below):

![A followed car and a road's edge, four ways](images/upscale-learned.png)

The parts are the ones the published description of FSR 2 names (AMD's
FidelityFX SDK manual, "Super Resolution Temporal"): the sequence that grows
with the scale, the mip bias, the nearest depth's motion vector, the depth test
for what was uncovered, thin features kept, the history held to a box in YCoCg,
and a sharpen after. The code is written from that description and is this
repository's own; none of the FidelityFX source (MIT licensed) was read to write
it. It differs in what it is made of: a Gaussian over nine texels where FSR 2
has Lanczos over twenty-five; one pass and one history where it has several
of each; thin features told by depth where it tells
them by contrast; and no mask by which a program marks what has no motion
vector.

A program that asks for it below the window's size before `engine.run` is drawn
without MSAA, as with DLSS: it is the antialiasing too, and a texel's mean of
four samples is a picture already blurred. `AE3D_MSAA` stands over that, and one
that turns to it while it runs keeps the samples it has, with a softer picture.

So what it does **not** know: a thin line that differs from the ground in light
and not in depth (paint on a road) is held to the nine texels, and flickers more
than DLSS leaves it; smoke, rain and glass write no motion vectors, and are held
by the nine's range alone. And in a pan by parts of a pixel it has few frames to
go by: a row of straight edges between two strong lights is then drawn better by
the spatial one, which turns its filter along them (0.065 from the full-size
picture against 0.099, of white's root). A wheel that turns fast, and the edge of
a shadow that goes along with a car, keep a little unevenness: a turning thing's
history is a bend out of place, and a shadow has no motion vector of its own.

It holds two window-size, scene-format targets while it draws, and a third for
the sharpen (`rcas` above, skipped at a sharpness of 0). A program's own pass
before the tone curve is handed the light with that state in its alpha when the
sharpness is 0. By reading, a pixel of the window costs 9 reads of the light, 10
of depth and motion and 6 of the history, 4 more where a thin thing is kept. On an
RTX 4070 Ti, 2560x1440 from 1280x720 in `examples/race_track`, the passes after
the scene take 0.18 to 0.24 ms with its sharpen, where the spatial upscaler's
two take 0.18 to 0.20 and the bilinear picture 0.01.

A quarter of the window's pixels, standing still (above) and panning at 3.6 m/s
(below): bilinear, the spatial upscaler, the one over time, and the picture of
many samples it is held to:

![Four pictures of a grid of cubes, still and panning](images/upscale-over-time.png)

A car followed as it gathers speed, from a quarter of the pixels, enlarged:
the nearest texels alone, the curve while the history is short, and the scene
drawn at the window's size with the temporal pass:

![The back of a car and its turning wheel, three ways](images/upscale-moving-car.png)

`tests/test_gpu_upscale_time` runs the pass on the CPU over pictures with known
answers (a still disc, stripes finer than a texel, a wall that passes, ground
uncovered, a followed block, a cut, a wire), and `tests/test_upscale_time` draws
a scene at half the size, still, panning and cut, against the same view drawn at
the window's own size over many frames.

### Depth of field

`engine.set_depth_of_field(e, on, focus, aperture, max_radius)`, or
`AE3D_DOF=1` with `AE3D_DOF_FOCUS`, `AE3D_DOF_APERTURE` and `AE3D_DOF_MAX`
(#870, #823 item 4). Off by default, and off the frame is what it was, byte
for byte. `focus` is the distance (the scene's units, from the lens along its
axis) at which the picture is sharp; the disc of confusion at view depth z is
`aperture (z - focus) / z` pixels: nothing at the focus, growing to `aperture`
at infinity and without bound toward the lens, held to `max_radius`. Both are
in pixels of a 1080-line frame and scaled by the frame's height, so a frame of
any size is blurred as much of itself. Nothing drawn (a sky) is infinitely far.

Depth of field is an authored look, so it is on the scene's **Rendering**
component beside the bloom and TAA: `depth of field`, `dof focus distance`
(scene units, planar depth), `dof aperture` and `dof max blur` (pixels of a
1080-line frame). They are the engine's own fields, so the editor's Scene
panel, `component.get` and `component.set` over the agent channel, a save
game and the scene file all carry them, and a program calling
`engine.set_depth_of_field` and the panel edit one value. A component or scene
file writes only what differs from the defaults (off, 10, 12, 16), so every
earlier file loads with it off. The upscaler and the render scale are the
device's, not the scene's, and are not on the component.

Two passes at half the scene's size (`ae3d.shaders.dof`, quoted, with the MSL),
then a composite that mixes them in beside the bloom:

- **`dof_coc`**: each target texel's light (a 2x2 mean) and, in its alpha, the
  signed disc of the scene's depth there, fetched exactly (no sampler's
  filter) at the four texels of the scene it covers, the disc farthest from
  focus kept. The view depth is `1 / w` of the depth taken back through the
  camera's inverse, whatever the dialect's clip depth, so it is the planar
  distance and not the radial.
- **`dof_gather`**: 48 taps on a golden-angle spiral out to `max_radius`, the
  spiral turned at each texel by an interleaved-gradient noise of the texel
  (the occlusion's `dither`, counted from the same corner on both renderers;
  #881), so the blur of a wide disc is grain rather than the spiral's own
  pattern repeated at every texel, each tap weighed by how far its own disc reaches this texel (scatter as gather): a
  near thing's blur spreads over the sharp ground behind it, up to its disc,
  and the far ground's does not spread over what is in focus (a far tap is
  weighed by the texel's own radius). The alpha is how much of the texel is
  blurred light: its own radius, or the share of the taps a near disc of the
  widest radius met would cover, whichever is more. The spiral is turned the
  same way in the picture on both renderers (OpenGL's rows run up, Vulkan's
  down), which is what makes them agree to the byte at one sample.
- **The composite**: with `dof_on`, the screen's light is moved toward the
  blurred by its alpha *after* the bloom is added, as `radiance + (blurred -
  screen) * alpha`, so the bloom is neither blurred twice nor dropped. With it
  off the composite computes what it did: `tests/test_backend_parity` holds the
  frame before and after a toggle identical, and `frames_against` holds every
  existing frame identical to main's.

It reads the scene's depth, so the depth is made the way the reflection's and
the occlusion's are (a frame drawn in two halves with the depth resolved
between them on Vulkan, copied on OpenGL). A view (several cameras) draws it
with the engine's settings over its own camera's depth; a capture channel is
data and is not blurred. The engine's settings are not part of a scene file.

`tests/test_gpu_dof` runs the passes on the CPU over pictures with known
answers, among them an edge under a disc wider than the gather reaches, whose
rows must differ (the spiral turned) and average to an even disc's blur of it
within 0.015 (0.008 turned; unturned, 32 taps were 0.029 out and 48 0.026);
`tests/test_backend_parity` draws a ball in focus with a sphere near
and a box far (both blurred, the ball not; focused on the box, the box is the
one least changed) on both backends: 0 of 147,456 channels differ at one
sample, 1.4% at 4x (the depth at silhouettes differs by a sample).

### Motion blur

`engine.set_motion_blur(e, on, shutter, max_px, samples)`, or
`AE3D_MOTION_BLUR=1` with `AE3D_MOTION_BLUR_SHUTTER`, `AE3D_MOTION_BLUR_MAX`
and `AE3D_MOTION_BLUR_SAMPLES` (#1273), on Vulkan. Off by default, and off the
frame is what it was, byte for byte. What moves across the frame streaks along
its motion as film exposes it: the camera's own motion and every thing's,
from the motion vectors the scene pass already writes for the temporal pass.

- **`shutter`** is the share of the frame the shutter is open: 0.5 (the
  default) is a film camera's 180 degrees, 1 the whole frame. The streak is
  the frame's motion times it, so it shortens as the frame rate climbs, as a
  camera's does. `engine.set_motion_blur_time(e, seconds)` (or
  `AE3D_MOTION_BLUR_TIME`) opens the shutter for a fixed time instead: a
  streak is the thing's speed times `seconds`, as UE scales its motion blur to
  a target frame rate, so the streaks are as long at 144 frames a second as at
  30, even where the time is longer than the frame; 0 goes back to the share.
  For a 180-degree look at 30 frames a second whatever the frame rate, 1/60.
- **`max_px`** is the longest streak, in pixels of a 1080-line frame (40 by
  default), scaled by the frame's height like depth of field's.
- **`samples`** is the taps each pixel takes along it (8 by default, 1 to
  64).

- **`engine.set_motion_blur_camera(e, share)`** (or
  `AE3D_MOTION_BLUR_CAMERA`, #2130) is how much of the camera's own motion
  streaks, 1 (all of it) by default. At 0 a still thing is sharp in any pan,
  turn or zoom, and a moving one streaks by its way through the world: for a
  view that pans to be read, a map or a yard seen from above. Between, that
  share of it. What rides with the camera (a hand, a cockpit) moves through the
  world too, so leave it at 1 for a first-person view.

They are on the scene's **Rendering** component beside depth of field:
`motion blur`, `motion blur shutter`, `motion blur max`, `motion blur samples`,
`motion blur time` and `motion blur camera`; the scene file and a view carry them as depth of
field's are carried.

A wheel at racing speed turns more than half its spokes' spacing in a frame,
and the motion vector its matrix gives a spoke's point is the chord the short
way round, not its arc. The streaks at the tyre's edge then run along its
tangent, out over whatever is beside it, and the spokes, whose chords cross,
stay nearly sharp (#1417). `core.model_set_still_spin(m, axis)` leaves a
model's spin about `axis` (its own frame, through its origin) out of its
motion vectors and keeps its travel and any other turn. Each frame, the
relative motion is split into a twist about the axis and the rest, and
last frame's matrix is taken forward by the twist. The game then draws its
rim spin-blurred at speed, as GT and Forza do. `car.set_wheel_still_spin(c,
true)` does it for a car's wheels, about their axles. `tests/test_motion_blur`
spins a cube 2.5 radians a frame in place: 3250 pixels blur, and with its spin
left out the frame is the one drawn with no motion blur, byte for byte; moving
as well, it blurs by its travel alone.

It runs after the temporal pass (or DLSS) and before a program's own pass and
the composite, in the scene's light, so a bright streak is bright and the
tone curve is applied once. Its quoted passes (`ae3d.shaders.motionblur`,
with the MSL), the reconstruction filter of McGuire et al. (I3D 2012) in its
tile form (Guertin et al., HPG 2014) with Jimenez's weights (SIGGRAPH 2014):

- **`mb_own`**: only where the camera's share is under 1, the motion vectors
  with the rest of the camera's motion taken off. What a still point there
  would have moved comes from the depth and the two frames' cameras. The
  passes after it read these vectors in place of the scene's, so the tiles and
  the gather agree.
- **`mb_tile_rows`**, **`mb_tiles`**: for each tile of 20 pixels, its longest
  streak and its shortest, along each row of the tile and then down its
  rows. One pass a tile ran a fragment a tile, too few to keep the GPU busy,
  each walking 400 pixels: 1.4 ms of a 1080p frame, against 0.16 for the two.
- **`mb_neighbour`**: the longest of the nine tiles about each, and the
  shortest. A pixel can be streaked over by a thing a tile away.
- **`mb_prepare`**: each pixel's half streak and its view depth, packed, so a
  tap is two fetches.
- **`mb_gather`**: `samples` taps both ways along the neighbourhood's longest
  streak, turned at each pixel by an interleaved-gradient noise. A tap stands
  for its stretch of the streak and is weighed by the share of the exposure
  the pixel sees it for: a tap in front of the pixel (or on its surface) by
  its own streak, so a fast near thing smears over what is behind it; one
  behind by the pixel's own, so a thing moving off uncovers the ground. What
  the taps leave is the pixel's own light. A pixel whose neighbourhood moves
  less than half a pixel is fetched exactly, which is what makes a still
  frame byte-identical; where the shortest streak about it is nine tenths of
  the longest (a camera turning), the taps are averaged with no depth to
  weigh.

It reads the scene's depth, which is resolved for it as for the occlusion. A
capture channel is data and is not blurred. The overlay is drawn after the
composite and is never blurred; a cockpit, or a held thing, that moves with
the camera writes no motion and stays sharp. There is no per-object opt-out:
the motion vectors are two half floats with no room for a mark, and
widening them would cost every frame with the temporal pass or DLSS on.

Measured on the dev GPU (Apple M1 Pro, 4x MSAA) at 1920x1080 with the camera
moving through a field of boxes against a still sky, most of the frame
streaking: 0.44 ms with 8 taps, 0.56 with 12 and 0.69 with 16, of which the
tiles are 0.16. Where nothing else reads the depth (no temporal pass, no
occlusion, reflection or depth of field), resolving it costs the scene pass
0.17 ms more. A still frame costs the tiles and a pass that copies.

`tests/test_gpu_motion_blur` runs the passes on the CPU over pictures with
known answers: a streak in pixels, the depth back through the camera's
inverse, a still frame to the bit, the tiles' longest and shortest, a near
block crossing a far ground at 16 pixels a frame under a 180-degree shutter
whose edges ramp over 8 pixels, within one, with its middle and the ground
away from it their own light, and a pan whose step ramps over the streak by
the even average. `tests/test_motion_blur` draws a cube sliding 21 pixels a
frame on Vulkan: off its edge is sharp; under a 180-degree shutter its edge
ramps over half its motion (9.8 px, by the curve's coverage in linear light
with the tone curve undone), under 360 degrees over the whole (20.5), held to
the longest asked for, and a still frame is the frame without it, byte for
byte, as is the frame after it is turned off.

### Ray-traced shadows

`engine.set_ray_shadows(e, on)`, or `AE3D_RAYS=1`, on Vulkan where the
device has `VK_KHR_ray_query` (`engine.ray_query(e)` says): a ray from
every lit surface toward the sun through the scene's acceleration
structure, in the shadow map's place for the static scene. Every static
mesh gets a bottom-level structure at upload, from the same vertex and
index buffers the draws use; each frame the renderer adds the traced
models -- the ones that cast, drawn on their own or through a matrix
stream -- with their matrices, and the top-level structure is built
from them before any pass, in a ring of two. The scene fragment's
ray-query variant (`lit_rq_quoted.frag`, written with quote: `lit_rq_pixel`; GLSL 4.60, SPIR-V 1.4, the
structure at binding 4 of the world's set) traces one opaque ray, first hit, from a
little off the surface: lit, or the shadow's share of the light, exact
at any distance and with no map's texel to fit the world into. What the
structure does not hold -- a point stream, a crowd not in the rays, a
skinned figure past the rays' budget -- stays in the shadow map, which is
drawn with those alone while the rays are on, and the two shadows
combine, the darker winning; where the rays hold everything that casts,
the key light's cascades are not drawn at all (the frame's shadow stage is
the crowd's sort and the structure's build, and any lamp's own faces). Off,
or on a device that does not trace, nothing changes;
`AE3D_NO_RAYS=1` keeps the extensions off. `tests/test_ray_shadows`
holds the rays' shadow to the map's -- the same ground shaded to the
same depth, the same edge -- and past the edge, a ray's ground fully lit
where a map's filtered edge is still part way.

The ray toward the sun is the sun's alone: it is traced where the key
light (the scene block's light 0) is directional. A lamp as the key light
is shadowed by its own cube, and the clustered lamps by their own rays
(below). Before #1661 the sun's ray was traced for a lamp key too, along
a shadow direction nothing sets for a lamp, (0, 0, 0). Every such ray was
NaN, and on an RTX 4070 Ti the traversal hung until Windows reset the GPU
(a TDR, the device lost). Paddock's view repro (a ground plane, a lamp
key, shadows by ray, 300 frames) lost the device in 6 of 10 runs, and in
every run when the frames waited on the device between them; now none in
7, nor with the waits. `tests/test_ray_shadows` holds a lamp-keyed frame
by ray to the map path's, under the lamp and behind the ball.

A cut-out surface (an alpha-tested material, `material.cutout`) casts
its holes by ray as it does in the map. Its instance goes into the
structure as not opaque, so the shadow ray stops at each of its
triangles, and the shader confirms the hit only where the texture keeps
the texel. That texel is read from the cut-outs' table (`ae3d.vkcuts`,
binding 5 of the world's set): each cut triangle's UVs, and the
texture's coverage packed one bit a texel at the mip level nearest
512 (`vktexture`), so no texture binding is added to a shader already
at Metal's sixteen. Shadows switched off on the backend cast none by
ray either, as by map; the sky's occlusion by ray is not a shadow and
still traces, as the screen-space pass it stands in for draws with the
shadows off (the scene block's `rays` is 2 then: occlusion alone).
`tests/test_ray_occlusion` runs with the shadows off. `tests/test_alpha_mask` holds the rays' cut
shadow to half the whole card's, as the map's is.
The probes' rays (`ae3d.vkddgi`) read the same table (binding 11 of
their set), so a hedge of leaf cards lets the sky's light and its bounces
through its holes in the global illumination as in its shadow (#1432).
In `tests/test_gi`, a sealed room's wall made a half-cut leaf card lights
the far wall to 0.123 from the probes, against 0.049 with the card solid
and 0.217 with the wall gone; traced as solid, it was 0.021.

For a CPU-sorted crowd, call `crowd.pose_bank_rays(model)` on each
opaque matrix stream after adding it to the scene and before drawing.
It builds the posed meshes once and returns false if the device or
bank cannot support them. A model's removal releases its structures.
Keep the bank immutable while registered. Register again after changing
the mesh or replacing the bank; distance levels may come and go. A level
with no skin ([crowds.md](crowds.md#drawn-by-its-clusters)) is traced by its own
mesh.

The CPU streams use their current instance matrices and wrapped animation
phases for directional shadows. The renderer keeps all registered tiers
in the map if their combined count exceeds a finite figure budget or
a device-sorted crowd shares that budget. Zero means unlimited.
The first measured frame with both traced shadows and cascades prints
up to eight `perf rays kept_by` entries under `AE3D_PERF=1`.

Run `examples/gltf_crowd.ae` with `AE3D_API=vulkan`, `AE3D_RAYS=1`
and `AE3D_PERF=1`. The default fox uses the device sort. For a CPU
comparison use `AE3D_GPU_CROWD=0` and switch `AE3D_RAYBUDGET` between
300 and 299. With 300 figures the lower budget retains the cascades.
The example keeps multipart figures in the map so every part can cast.

A crowd sorted on the device goes into the rays too:
`crowd.device_crowd_rays(dc, far, bank)` skins the far tier's mesh (a
hundred and sixty-eight triangles) at every frame of the pose bank on
the CPU, once, into a bottom-level structure each, and from then on the
sort's compute pass writes a ray instance for every figure it keeps
that is drawn as a mesh -- where it stands, turned as it walks, the
structure of the frame its walk is at -- straight into the frame's
instance buffer, after the static scene's. The impostors past the far
tier are left out (a card's shadow is not worth a ray), and so is any
figure past the shadow map's distance, which is as far as the map ever
shadowed. The buffer is sized before the sort from what the last frames
wrote back -- the count the sort reaches, kept in a host-visible word,
with a quarter's margin and a floor of four thousand -- and its room is
zeroed first so a slot the sort does not fill is an inactive instance;
the top-level build then takes the whole room, since the instance count
cannot come from the device on hardware without indirect builds.
`tests/test_ray_shadows` stands a device-sorted figure beside the ball
and checks the ground it shades by ray against the map's shadow of it.
The near band goes in as the mesh it is drawn with:
`crowd.device_crowd_rays_near(dc, near, bank)` bakes the near tier's mesh
at every frame of the bank the same way, and the sort points a near
figure's instance at those, at the near tier's scale, where the far mesh
stood in for it before -- a zombie beside the camera threw a
hundred-and-sixty-eight-triangle shadow. The structures are built to be
compacted and copied into the size they need (a build sizes a structure
for the worst its triangles could take), and the posed vertices are let
go once built: the city's zombie, 26,636 triangles at 48 frames with its
far mesh, takes 35 MB of structures a figure (94 MB uncompacted with the
posed vertices kept). `tests/test_ray_shadows` draws a figure near the
camera as a quad twice the width of its far mesh: with the far mesh
standing in, its shadow by ray is 1,760 pixels off the map's 4,251; with
the near structures, 1 pixel. A crowd none of whose models casts writes
nothing into the rays, as it draws nothing into the map.
Measured in the city (`AE3D_NEAR=3 AE3D_NOPROPS=1 AE3D_SEPN=4`, the
device sort drawing every part whole): at 400 figures nothing changes;
at half a million the frame goes from 78 to 63 fps with the whole visible
horde in the rays -- that scene packs a thousand figures a square metre,
so a shadow ray crosses hundreds of overlapping structures, a density no
game scene has -- and 20,000 at a 28 m near band stays at 110.

A skinned figure -- a player, anything drawn by its own skeleton -- is
posed into the rays each frame (`engine.set_ray_skinned(e, n)`, 32 by
default, 0 leaves them to the map): the nearest within the shadow
distance, each skinned on the device by a compute pass
(`skin_vk.comp`, a thread a vertex) from its bind pose and the palette
its draw is posed by, into a buffer its bottom-level structure is then
refitted from, every figure in one build call, and built afresh every
sixteen frames (the figures taking turns) so a pose far from the one the
tree was built in does not loosen it. Its instance takes the model's
matrix as the draw does. `tests/test_ray_shadows` stands a slab on two
bones with its top carried twenty metres sideways, and reads each shadow
as what the slab's casting darkens (the frame against the same frame with
it casting nothing): its shadow by ray has the footprint of its shadow in
the map to within eight pixels -- measured at 0 of 635 -- and lies 295
pixels from the upright slab's, so the pose traced is the one drawn;
posed again, the ray's shadow follows (0 pixels off); and with the slab,
the ball and the ground all in the rays the map is not drawn. In the
street, posing the zombie and its clothes (30,364 triangles) costs the
device 0.12 ms a frame (0.30 against 0.18 ms of the frame's shadow stage,
the median of three runs each at 720p) and the CPU 0.02 ms; with the
rays on it used to cast no shadow from the key lamp at all, since a lamp
the rays cover has no map and the figure was in neither. A figure whose
palette has not changed since it was last posed keeps its structure and
costs its instance alone. In `street_drive`, measured with the thirteen
bystanders it had before 2026-12-29 (26 skinned models), they are all in the rays at the default budget and the map is
not drawn: the device's frame is 2.28 ms, against 2.29 ms with them left to
the map (`AE3D_RAY_SKINNED=0`), their shadows now the rays' like the
street's.

The sun has a size: `engine.set_sun_size(e, degrees)`, the angle its
disc subtends (`AE3D_SUN_SIZE=n` in tenths of a degree; the real sun is
about half a degree, and zero, the default, is a point sun and a hard
edge). The sky draws its disc that size, the real sun's where none is set. With a size, a lit pixel traces four rays into the cone the disc
subtends, on a spiral turned by a per-pixel noise and by the frame's
jitter, and takes the blocked share: a shadow sharp where it meets what
casts it and soft where the caster stands far off, the way shadows are,
since a far caster covers the disc only partly. A still frame shows the
penumbra as a fine grain; under the temporal pass the frames' taps fold
into a smooth one. `tests/test_ray_shadows` holds a twenty-degree sun to
half-lighting the ball's hard edge while the shadow's middle stays as
dark and the far ground as lit, and a point sun to the hard edge again;
`AE3D_RAY_DUMP=<dir>` writes both frames. The four rays cost about a
millisecond of scene time in the city at 720p (3.4 to 4.5 ms with 400
figures); the shadow map's penumbra is untouched, since only what the
rays shadow takes the size.

Under a temporal pass (TAA or DLSS) a lit pixel traces one ray a frame
instead of four (#1430), as UE5 traces a directional light's source
angle and leaves the average to its denoiser. Each frame's ray falls on
another ring of the disc, the rings stratified and jittered by a second
per-pixel noise turned on the plastic number, so the frames the pass folds
cover the whole disc. The soft sun then costs about what a point sun does:
in `examples/race_track` at 720p the real sun's size added 0.037 ms of
scene time with four rays and adds 0.003 ms with one. `tests/test_ray_shadows`
holds the folded frame to the same half-lit edge as four rays
(`renderer_sun_rays` says which is in force); `AE3D_RAY_DUMP` writes it as
`ray_soft_taa.png`.

Occlusion by ray: `engine.set_ray_occlusion(e, on)`, or `AE3D_RAY_AO=1`,
with the rays and the occlusion (`engine.set_ssao`) both on. It is the share
of the sky a point does not see, from the scene itself, with no screen
edge or hidden surface for a depth-based estimate to miss, and it darkens the
sky's light alone. The rays go into the hemisphere by the cosine of their
angle to the surface and stop at the occlusion's reach. They start a hand's
breadth out, since a crowd figure is drawn from its near mesh and traced
against its far one, a few centimetres apart, and a ray from the skin found the
proxy. A surface's own bake (its map's or its mesh's) and the rays measure
the same thing, so the darker of the two counts, not their product (#1908).

Over a depth prepass the rays are a pass of their own (`ae3d.shaders.hemisphere`,
#2038): one ray a pixel whatever is drawn over what, made a picture as
[a noisy signal of the screen's](#a-noisy-signal-of-the-screens-2028) is, and
kept in the occlusion map beside what the screen finds. The screen's own pass
is drawn too, with a radius that ends where the rays begin, so a contact nearer
than a hand is not lost. What reads the map, and what does not:

- What the prepass draws reads it: the opaque surfaces, and the cut-outs, whose
  holes are holes in the prepass as well, so a leaf, a fence or a card of hair
  reads what was found at the depth that is its own.
- A surface that is blended over others is in no depth, so it traces its own
  ray in the scene's shader as before, four pixels to a share. Particles ask
  for none.
- A surface the prepass leaves out reads nothing where the map's depth is not
  its own, and has the sky it would have with no occlusion.

Where there is no prepass, in a second view, and where a vendor's denoiser asks
for each pixel's own ray, the scene's shader traces them: four for every
four pixels, those the device draws together, two by two and of
one triangle. Each traces one of the four and takes the mean of all
(`quad_mean`, after Penner, GPU Pro 2, 2011), where four a pixel cost three
times as much (#1931). The screen's pass is not drawn then, a still frame shows
the grain, and the temporal pass folds it smooth.
`tests/test_ray_occlusion` stands a wall on a plane under a sun
from straight above: the ground at its foot goes darker by ray, the open
ground and the wall's top do not, and off again the screen-space pass is
back. What the pass of its own costs is told
[where its picture is made](#a-noisy-signal-of-the-screens-2028).

A clustered fill light marked with `light_set_shadows(lamp, false)` casts
neither a mapped nor a traced shadow. A finite ray budget ranks lamps
intersecting the view grid by luminance attenuated at the camera, breaking
ties in registration order. A lamp outside the budget uses its own map
where available and otherwise contributes unshadowed light. On the map path each lamp the budget
holds has a cube of maps of its own ([The lamps' own
shadows](#the-lamps-own-shadows)); by ray, each selected
point light that reaches a pixel casts one ray from the surface to a spot
on the lamp's face (`engine.set_lamp_size`, the face's width in metres,
twelve centimetres unless set), stopped sixty centimetres short of the
light so the fitting it hangs from -- the head, the arm -- does not
shadow the whole street with a grain. The spot turns by the golden angle
every frame (`rayFrame`; the projection's jitter was tried for this and is
a fraction of a pixel, which turned nothing), so the temporal pass folds
the frames into the lamp's penumbra. Of the lamps that reach a place, the
first eight are shared by the four pixels a device draws together, two rays a
pixel for them all, as the occlusion's are (#1931); from the ninth on each
pixel sends its own, and with a denoiser it sends one to every lamp.
`tests/test_ray_shadows` stands ten lamps round a ball and asks for ten
shadows as dark as one another. It puts the sun out and a lamp over the
ground beside the ball: the ground past the ball goes from 598 with the ball
casting nothing to 403, on the map path and by ray alike, and the ground
under the lamp stays lit on both. The city runs with the
rays on where the device traces, a light under every lamp head its tiles
place (twenty-one lamps; the nearest fifteen light a frame), the wet road's
reflection (`engine.set_ssr`), the occlusion by ray and the temporal pass:
400 figures 139 fps, 20,000 at a 28 m near band 54 (113 with the map alone,
`AE3D_RAYS=0`).

With the rays holding the skinned figures and the near band (#492), the
city draws no map at all (0 of 590 frames at 400 figures and at 20,000).
At 400 figures the frame stays at the display's 144 fps and the device's
time falls from 6.60 to 6.43 ms; at 20,000 with a 28 m near band it goes
from 18.4 to 19.05 fps, the device's time from 54.2 to 52.4 ms: the
near band traced as the figures drawn there costs the opaque pass less
than their stand-ins did. (The median of three runs
each, alternating with the tree before, at 720p on an RTX 4070 Ti. The
139 and 54 fps this page gave before were measured on 18 September;
the city has changed since -- at 20,000 its 28 m near band now holds
some 4,500 figures drawn whole, 137 million triangles a frame -- and on the same
machine the tree before this change draws it at 144 and 18.4, #498.)
The scene parity check (#494) then found the horde missing from the lamps'
own shadows on Vulkan -- a crowd sorted on the device was bounded by one
figure at the origin -- and put it there: at 20,000 the frame is 17.5 fps,
the lamps beyond the rays' reach each drawing the horde into their faces
(the shadow stage 9.6 ms, from 2.3), until each lamp's faces draw only the
figures within its reach (#505). At 400 it stays at 144.

Where the frame traces, the lamps' faces now leave a crowd out (#498).
Within the shadow distance the shader takes the ray over the cube, and
the rays hold the crowd; past it a crowd casts nothing, as it casts
nothing past it from the moon. The faces keep everything else -- the
buildings, the skinned figures, the point streams -- so a lamp past the
shadow distance still throws the street's shadows. The perf line's
`sorts`, `rays` and `maps` split the shadow stage and found it: the sorts
0.03 ms, the structure's build 0.2, the maps 9 to 13 -- the horde drawn
into every face of every lamp. At 20,000 figures and the default near
band (a fixed 1/30 s tick, 400 frames, the best of three runs
alternating with the tree before), the shadow stage falls from 9.6 to
0.4 ms and the frame from 32.9 to 48.1 fps, and the frame drawn is the
tree before's to within what that tree differs from itself run to run
(mean 0.161 against 0.159 of 255). On the map path (`AE3D_RAYS=0`) the
horde still goes into every face, which #505 is about.

What is left for the rays to do next: reflections by ray (#323).

### A noisy signal of the screen's (#2028)

A ray or two a pixel are right on the whole and grain by the pixel. What makes a
picture of them is one module, and it knows nothing of what they found: up to
three numbers of 0 to 1 a pixel, and in the alpha how far off the surface is.
`ae3d.shaders.signal` has its passes, `ae3d.vksignal` its images, and
`ae3d.vkframe`'s `settle` draws them. The occlusion by ray is the first that
goes through it.

1. **Gathered over the frames.** A pixel's history is looked for at two places:
   where a thing that stands still in the world was a frame ago, and where the
   motion vector of what was drawn there last frame says it came from. The
   second is asked first where the two are more than a pixel apart, so a wheel,
   a hand and a cockpit that goes with the eye keep theirs, and only where what
   was drawn there was as far off as this surface: ground bared by a thing that
   has passed did not come from where that did. A place counts if the surface
   there was as far off as this one. How many frames a history has
   is kept in it, 31 at the most, and a frame weighs one over that.
2. **Held to what is so.** The five by five pixels round one, those of its
   surface, are twenty five throws of this frame's. Where what the history says
   of the same five by five lies outside the range they leave for their mean
   (Wilson's interval, 19 times in 20), widened by what a history of so few
   frames is itself unsure of, it is moved to that range, gives way to this
   frame's mean and counts for less by how far out it was, so a shadow
   that has gone is gone in a few frames and not in thirty.
3. **Spread over the surface**, twice, the second time half as wide: eight
   places on a disc on the surface round the pixel, each counted by how many
   frames it holds and by how little it lies off the surface's plane. The disc
   is 30 pixels of a picture 1080 high for a pixel with one frame and shrinks as
   the root of how many it has, as the noise does. Where the signal says that
   what it found was near, the disc is no wider than half the way to it, so a
   contact stays sharp.

What is gathered is never what was spread, so nothing grows softer from frame to
frame. It follows the published descriptions of spatiotemporal variance-guided
filtering (Schied et al., HPG 2017) and of recurrent blurs (Zhdanov, "ReBLUR",
Ray Tracing Gems II, 2021). `tests/test_gpu_signal` runs it on the CPU over
surfaces whose answer is known. Three stages of a frame's cost are its own
(`AE3D_PERF=1`): the rays, the history and the filter.

![The side of a body passing at 18 m/s: rays in the scene's shader, the settled signal, and the same body standing there](images/occlusion-moving.png)

`tests/test_ray_occlusion_moving` drives a body of a car's size past at 0.3 m a
frame, 1920x1080 with no antialiasing, and compares one frame with the mean of
64 of it standing there, in steps of 255. On its side a pixel is off by 1.2
where the scene's shader left 12.0. The ground within half a metre behind it is
off by 7.2 a pixel, where it was 9.6, but all to the dark side: a soft trail that
is not solved (#2092).

| 1920x1080, RTX 4070 Ti, GPU ms | That scene | `examples/atrium` |
|---|---|---|
| `occlusion_rays` | 0.065 | 0.09 |
| `signal_history` | 0.205 | 0.33 |
| `signal_filter` | 0.220 | 0.41 |

The atrium's whole scene goes from 2.12 to 3.15 ms with them.

The images take 71 MB at that size, and are made only when a signal is asked
for.

### DLSS

NVIDIA's DLSS, through Streamline, on Vulkan: `engine.set_dlss(e, mode)`
before `engine.run`, or `AE3D_DLSS=n` (1 performance, 2 balanced, 3
quality, 4 ultra performance, 6 DLAA; ultra quality is not offered by the
current DLSS). The scene is drawn at the render size the mode wants --
the render scale above, with the scene's textures sampled a mip finer by
`log2(scale)`, so the detail the frame's pixels deserve is in the samples
DLSS reconstructs from, and with no multisampling, since a resolved sample
has none of that detail left -- and DLSS makes the frame from the scene's
colour, its resolved depth and its motion vectors, in the temporal pass's
place, with the same nudged projection (more phases: eight times the
square of the scale). The colour it is handed is the scene's light, so it
is told the buffers are HDR; the composite tones what it wrote.

How it is wired (`native/dlss/streamline.cpp`, C++ against the SDK's headers,
behind the C surface of `native/dlss/streamline.h`): the Streamline runtime is
loaded before Vulkan starts and its interposer stands in for the Vulkan
loader, so the instance and the device made through it carry what DLSS
needs; each frame the camera's matrices (column-major here, row-major and
row-vector there: the same sixteen floats), the jitter in render pixels
and the motion vectors' scale (texture space, and the other way round:
from where a pixel is to where it was) go in as constants, the four
images are tagged, and the evaluation is recorded between the scene's
passes and the composite. The runtime -- `sl.interposer.dll`,
`sl.common.dll`, `sl.dlss.dll`, `nvngx_dlss.dll` and `NvLowLatencyVk.dll`
on Windows -- is NVIDIA's and not
shipped here: build with `AE3D_STREAMLINE_ROOT` naming the SDK
(github.com/NVIDIA-RTX/Streamline; the C++ shim is compiled only then,
a stub otherwise, so every other machine builds the same), and put the
five runtime files from the SDK's `bin/x64` beside the program or in
`AE3D_STREAMLINE`. The denoiser below takes two more. The other plugins of the
SDK are not asked for, and those lying there can say things at the start that
have nothing to do with the program.

Streamline retires frame resources through Vulkan presentation. Use a
hidden window for unattended DLSS rendering. A surface-less backend
keeps DLSS unavailable and retains the engine's regular scaling path.
The hardware test presents to a hidden window and reads back each mode.
Run the same executable separately with `AE3D_DLSS_TEST_OFFSCREEN=1`
to check the fallback and shutdown without a surface, and with
`AE3D_DLSS_TEST_LATENCY=1` for [low latency](#low-latency), whose part of the
runtime is loaded for a program that asks for it alone. Its last line names the
parts it skipped.

Performance and Ultra Performance request transformer preset K. On the
tested RTX 4070 Ti, the NGX 310.9 defaults for both modes generated two
first-use layout errors on internal images. Preset K passed Vulkan
synchronization validation.
Streamline 2.14.16 still reports three unsupported Vulkan command hooks
during startup. AE3D disables SDK state tracking and rebinds its own state.

DLSS uses a texture mip bias of `log2(render width / display width) - 1`.
At reduced resolution it applies the upscaler sharpness setting after
reconstruction. The default of 0.5 uses one full-size RGBA16F target.
Use `engine.set_upscaler(e, 0, 0.0)` to skip this pass and its allocation.
DLAA skips the pass at native resolution.

Where DLSS is not built in, not there or not for the card, the program is told why,
draws as before, and the temporal pass stands in for the multisampling
that was turned off for it. `tests/test_dlss` skips there; on an RTX it
holds the performance mode's frame, from half the pixels, to more than
the composite's own scaling of them and to within a fifth of the native
frame's sharpness. It also switches directly to Quality and DLAA and
checks both modes against native mean RGB.

With DLSS active, `engine.render_scale(e)` reports the scale selected by
the runtime. A call to `engine.set_render_scale` records a fallback
without changing the active resolution. Disabling DLSS or rejecting a
frame restores that scale for the next frame. The output image stays
alive until the submitted commands have finished.

What it buys depends on where the frame's cost is: `zombie_city` at
1080p with half a million figures, vertex-bound, goes from 73 fps under
the temporal pass to 76 at quality and 84 at performance; a scene bound
by its pixels gains by the render scale.

### The denoiser

A reflection by ray is one ray along the mirror's way, so a floor at roughness
0.3 reflects as sharply as a polished one (#1643). The right ray is one of the
surface's lobe, another each frame, and one ray of a lobe is noise until
something folds many of them. `engine.set_denoiser(e, true)` before
`engine.run`, or `AE3D_DENOISE=1`, asks for that something (#1998):

```
engine.set_denoiser(e, true)          // what the machine offers, or nothing
engine.denoiser_available(e)          // whether to put it in a menu
engine.denoiser_name(e)               // what it is here, "" where nothing is
engine.denoiser_refused(e)            // why it is not on, in words
engine.denoising(e)                   // whether the frames are made by it yet
engine.camera_cut(e)                  // the next frame is another place
```

A game asks for denoising and not for a product: which card, which driver and
which files is the runtime's to say, and what it says is in
`engine.denoiser_refused`. Where there is none the frame is the frame it was,
with the temporal pass in place of the multisampling left out for it.
`engine.set_dlss` is as it was. Under a DLSS mode the denoiser runs at that
mode's render size; with no mode asked for, at the frame's own.

Today there is one behind it, NVIDIA's DLSS Ray Reconstruction. It needs
Vulkan with ray queries (without them it runs, and has no ray to clean), an
RTX card and driver that offer it, a program with a window (as DLSS), one
sample a pixel, and `sl.dlss_d.dll` and `nvngx_dlssd.dll` beside DLSS's five
files. Those two are loaded for a program that asks before the start and for no
other, one with DLSS or low latency alone included; asked for later, it is
refused and says so. Another, the engine's own, would take the same pictures in
the temporal pass's place.

A device that draws into fewer than six colours at once has no denoiser, and
its shaders have no guides to write (`ae3d.spirvcut` takes those outputs out of
the SPIR-V as its module is made). `AE3D_COLOURS=4` has any device do as one of
those.

What it does to the frame while it is on:

- The lit shader sends a ray of each surface's lobe (the GGX distribution of
  the normals seen, Heitz 2018), a clear coat's too. The rays to the sun's
  disc and for the occlusion are as many as under DLSS, but each pixel draws
  its own from white noise: a pattern four pixels share is detail to a
  denoiser, and stays. For the same reason it sends a ray to every lamp that
  reaches it, where four pixels share them otherwise.
- The window's scene is drawn with four pictures beside its colour, the
  *guides*: the diffuse albedo, the specular albedo (what the surface returns
  of an even light at this angle, as the split sum has it, its coat over it),
  the way the reflecting surface faces with its roughness, and how far the
  reflection's ray went. They are linear, at the render size and one sample a
  pixel. Hooks, wet ground, coats and impostors write what they are shaded
  with; water writes itself over the ground under it by how much of it hides.
- Blended things (glass, smoke, streaks) keep the guides of what is behind
  them: a guide is one surface, and theirs is the one that stays.
- Smoke in a mirror is part of the light the denoiser folds, not of a layer
  over it. Each ray of a lobe goes through more or less of it by chance, so
  its share is noise as the hit's is; and it moves as the reflection moves,
  not as the mirror does. Its distance is the ray's when it hides more than
  half of what is behind it.
- The projection's nudges are 32 at the least, which the denoiser asks for.

Off, none of it is there: no picture is held, no pipeline made, and the lit
shader is the same SPIR-V with one specialization constant off, which the
driver folds away. A capture channel and the views a program draws beside the
window are drawn as ever.

Turning it on makes each of the scene's pipelines a second time, for the
passes with the guides. They are made on the job pool's threads, half of them
at most, while the frames go on as they were; the first frame that finds all
of them there is the denoiser's (`engine.denoising(e)`). Those of a model that is
hidden are among them, so that showing it changes nothing. A material that comes
later brings pipelines of its own, and the frames go back to what they are
without it until those are made too. A driver that has made them before has
them in its cache, and the wait is a few frames.
`engine.camera_cut(e)` is for a cut to another camera or a player put
somewhere else: DLSS, the denoiser, the temporal pass and the fog's grid start
again there, rather than fading the last place out through the new one.

A wrong albedo shows as a wrong colour, and a wrong facing as a smear, so look
at the guides first: `AE3D_GUIDE=1` puts the diffuse albedo in the frame's
place, `2` the specular, `3` the facing (its positive parts) and `4` the
distance (white from a metre on).

`tests/test_denoiser.ae` holds the refusal on any machine;
`tests/test_dlss.ae` holds the denoiser on a card that has it: the scene's
brightness, the guides at known surfaces, a floor and three balls of #1643 for
their grain and how still they stand, and a cut.

### Reflections as rough as the surface

The engine's own filter for the traced reflections, on any Vulkan device that
traces rays (#1643): `engine.set_glossy_reflections(e, true)`, or
`AE3D_GLOSSY=1`. A brushed panel reflects softly, and a wall's foot is sharp in
a satin floor while its top is not.

```
engine.set_ray_reflections(e, 32.0, 0.38)      // what is traced, and up to which roughness
engine.set_glossy_reflections(e, true)         // as soft as the surface is rough
engine.set_reflections_past_reach(e, true)     // on from the start: past 32 m, what the screen shows
engine.glossy_reflections_drawn(e)             // whether the frames are drawn with it yet
engine.glossy_reflections_refused(e)           // why it is not on, in words
```

![The atrium's gold and floor, with one ray down the middle of the lobe and with the lobe filtered](images/glossy-reflections.webp)

*`examples/atrium.ae`: brushed gold at roughness 0.19 and a satin stone floor, as
they are without it (left) and with `AE3D_GLOSSY=1` (right).*

- Each pixel sends one ray somewhere in its surface's lobe, another each frame,
  and what it meets is kept out of the scene's colour. Two passes make a
  picture of that after the opaque draws, before anything blended: `gather`
  folds it into a history, `spread` averages it over a part of the lobe's print
  on the screen, twice, and it is laid over the scene (`ae3d.shaders.glossy`).
- How wide the print is follows from the roughness and from how far the rays
  went, so nothing is set by hand. A polished surface has none, and shows its
  one ray as it is.
- The history is looked for where the thing in the mirror was seen, which is
  not where the surface was, and gives way where this frame's rays leave their
  mean no room for what it says.
- What stands past the reach of the rays is taken from the screen (#1926): a ray
  that met nothing is followed on over what the picture shows, to the horizon,
  from any surface whatever way it lies (`ae3d.shaders.march`), and what it
  meets there goes through the same filter. Without it the reach is a line
  across a wet road, past which it shows the sky and not the buildings under
  it. Over the last 15 percent of the reach the one gives way to the other;
  where the picture does not show what a ray would meet, off its edge or behind
  a nearer thing, it stays the sky's, faded in over the last 8 percent of the
  picture. A thing under two pixels tall over the ground it is seen in is not
  met. `engine.set_reflections_past_reach(e, false)` leaves it out. Its cost is
  in `mirror_history`, and it takes one image more, 17 MB at 1920x1080.
- A lamp far off is met by hardly any of a rough surface's rays, and what each
  brings is so bright that it left a speck. So a pixel sends one more ray, at a
  glowing thing it chooses by what each may give it (#2125): the 64 that give
  the camera's place the most light, by the boxes of the models' materials that
  have an emissive colour (`ae3d.vkglows`, `ae3d.shaders.glows`). That ray and
  the lobe's own share the light between them, so the mean is what it was
  (Veach and Guibas, 1995). A pixel whose lobe no lamp reaches sends none.
  Where nothing glows, or with `engine.set_glow_rays(e, false)`
  (`AE3D_GLOW_RAYS=0`, `quality_glow_rays` for a level), the draws are by the
  [forms](#what-a-surface-leaves-alone-vulkan) of their pipelines without that
  ray's code, for a pixel that sent none paid for the code all the same.
- Of a coat and what is under it, the one that gives the eye the more is
  filtered. The other keeps the ray down the middle of its lobe.
- Blended things (glass, smoke, streaks) are drawn over it as ever; their own
  reflections are what they were. So are those in a view a program draws beside
  the window, in a mirror's picture, in a capture and in a probe: there the
  reflections end where the rays do.
- It reads one sample a pixel. Asked for before `engine.run` it leaves out the
  multisampling the program did not ask for, with the temporal pass in its
  place; a program that asked for multisampling keeps it, and the filter is
  refused.
- A denoiser (above) makes the reflections itself, and this rests while one is
  on. Turning it on makes the scene's pipelines a second time, as there.

| `examples/atrium.ae`, 1920x1080, RTX 4070 Ti, GPU ms, one run after the other | Off | On |
|---|---|---|
| `opaque` | 1.79 | 2.07 |
| `mirror_history` | 0.03 | 0.31 |
| `mirror_filter` | 0 | 0.42 |

About 1 ms in all. The images take 108 MB at that size, and are made only when
it is asked for.

What is left (#2125): a silhouette seen at a grazing angle is beaded, where a
pixel has few beside it that face its way; a bright thing that is no material's
glow, a sunlit sign or the sun in a window, keeps its grain, for only the
lobe's own rays meet it; and a dim lamp that is put out fades from the floor
over a second.

![Lamps along a wet road at night, by the lobe's own rays and with a ray sent at them](images/lamps-in-gloss.webp)

*`benchmarks/bench_rain_rings.ae`, 16 lamps over a wet road in the rain, both
filtered: by the lobe's own rays alone (left) and with one more sent at a lamp
(right). At 1920x1080 on an RTX 4070 Ti it is 0.18 ms dearer with 16 lamps and
0.23 ms with 64: a pixel looks at 8 of the list a frame and at others in the next.*

![A thin post in a wet road, four times as bright: one ray a pixel, and filtered](images/glossy-post.webp)

*A post 8 cm wide in a wet, uneven road, driven up to: cracks that change shape
every frame with one ray a pixel (left), a soft streak filtered (right).*

`tests/test_glossy_reflections.ae` holds the edge's width against the mean of
256 frames of bare rays, a still frame's grain and a moving camera's, and that
post: what it does to a pixel of the road changes by 0.65 levels of 255 from a
frame to the next, and by 2.56 with one ray down the middle.
`tests/test_reflections_past_reach.ae` holds a road beside a lit wall 300 m long,
under rays of 20 m, to the same road under rays that reach the whole wall, row
by row across the reach's end; `tests/test_march.ae` holds where a ray is said
to end to where it does, on ground of every grade and camber, without a device.

#### A wet road beside measured ones (#2133)

![A car driving off in the rain: a pale smear in the road behind it, and its body and tail lamps in it](images/wet-road-car.webp)

*`examples/race_track.ae` in the rain at 100 km/h, drawn brighter here: a wet
road of ours before #2133 (left) and since (right).*

What a post takes of the light a wet road mirrors, 0.2 to 0.5, 0.5 to 1, 1 to 2
and 2 to 4 m before it (`tests/test_wet_road.ae`; the road black, the sky even):

| | 0.2 to 0.5 | 0.5 to 1 | 1 to 2 | 2 to 4 m |
|---|---|---|---|---|
| **From a driver's eye** | | | | |
| Roads as measured | 0.84 | 0.69 | 0.51 | 0.31 |
| Ours, as rough as those, the mean of 64 frames of rays | 0.87 | 0.68 | 0.43 | 0.24 |
| the same, filtered | 0.77 | 0.65 | 0.41 | 0.23 |
| the same, filtered, before #2133 | 0.39 | 0.36 | 0.22 | 0.12 |
| Ours, uneven stones under water, filtered | 0.78 | 0.67 | 0.45 | 0.24 |
| the same before, its bumps a centimetre apart | 0.83 | 0.96 | 0.96 | 0.89 |
| Any of them, one ray down the middle | 1.00 | 1.00 | 1.00 | 1.00 |
| **Looked down on** | | | | |
| Roads as measured | 0.63 | 0.37 | 0.18 | 0.06 |
| Ours, as rough as those, the mean of 64 frames of rays | 0.56 | 0.33 | 0.16 | 0.05 |
| the same, filtered | 0.54 | 0.30 | 0.14 | 0.04 |
| the same, filtered, before #2133 | 0.37 | 0.21 | 0.10 | 0.03 |
| Ours, uneven stones under water, filtered | 0.55 | 0.30 | 0.14 | 0.05 |
| the same before, its bumps a centimetre apart | 0.91 | 0.61 | 0.31 | 0.08 |

- The roads are those of K. Sorensen,
  [Performance of road markings and road surfaces](https://nmfv.dk/wp-content/uploads/2012/03/Performance-of-road-markings-and-road-surfaces.pdf)
  (NMF, 2011), annex C.2.2, pages 74 to 76: the mirroring of eight samples,
  measured dry and wet, all follow facets of one shape, the upper half of an
  ellipsoid an eighth as high as its base is wide, and differ in how much of the
  road has them. The rest of the first row is our own working: that shape is GGX
  with an alpha of 0.25, a roughness of 0.5, and the shares are a sum over
  random facets of it that the eye sees, with water's Fresnel.
- So a real road is no mirror under its water, and a post in it is a dark streak
  from a driver's seat and nearly gone from above. What made ours paler was the
  choice of the rays: one for each facet alike, where the facets that stand up
  to a low eye reflect a third of what the flat ones do. A ray is now taken of
  eight by what it brings the eye (`lobe_way`).
- A road whose pores the rain has filled has films of water over a part of it
  and wet stones between. The one ray a pixel sends is the film's as often as
  the film gives the eye the more, and the stones' otherwise (`wet_lobes`), so
  a road goes from wet stones to standing water without a step.
- A film of water lies on the stones, so the slopes a normal map loses with
  distance are the film's roughness (`film_rough`). It was a perfect mirror from
  where the bumps are too small to be seen. A sealed wet road far off is
  rougher for it, with any reflections; `core.model_set_normal_strength` says
  how steep its bumps are.
- A bump drawn by a normal map lies flat, so one that leans from a low eye is
  drawn as large as one that leans to it. Of real ones the near side of the next
  is in the way. The surroundings are mirrored in the bump the eye sees there
  (`seen_normal`, #2190), found from the map's normal and the eye's height with
  no ray and no texture more. An even sky off water, whose slopes are a
  Gaussian's of 0.14 along an axis, by `tests/test_seen_bumps.ae`:

  | the eye over the road | what such water sends | bumps drawn | by the map's own normals | bumps under a pixel | the same before |
  |---|---|---|---|---|---|
  | 1 degree | 0.43 | 0.41 | 0.78 | 0.39 | 0.24 |
  | 4 | 0.37 | 0.34 | 0.68 | 0.34 | 0.21 |
  | 8 | 0.28 | 0.27 | 0.54 | 0.28 | 0.17 |
  | 15 | 0.17 | 0.17 | 0.31 | 0.18 | 0.11 |
  | 25 | 0.08 | 0.08 | 0.12 | 0.08 | 0.06 |

  The bumps under a pixel are a lobe a quarter as wide, squared, as their slopes'
  variance is by the usual rule: GGX's long tail hides at a graze most of what
  they send. What lights give directly, and a coat, still go by the map's normal.
- How rough a level's hidden bumps are is worked out when its levels are made,
  from the slopes themselves, and kept in the map's alpha (`steep` and `halve`
  in `ae3d.blocks`; the slopes' second moments are those of Olano and Baker,
  LEAN Mapping, 2010). The length of an averaged normal says it too (Toksvig,
  2005), but one step of 255 in it is already a roughness of 0.3, and water
  drew that as dark squares on the road.
- Such a road is traced as before: `set_ray_reflections`'s limit asks how rough
  its water is, not how rough the stones make it.

### Low latency

Where the graphics card is what a frame waits for, the processor runs ahead of
it: a frame's commands stand in a queue behind the one before, and the input
in them was read that much too early. `engine.set_low_latency(e, 1)` before
`engine.run`, or `AE3D_LOW_LATENCY=1`, has the driver say when a frame should
begin instead (#1999): the wait comes before the window's events are read, and
the queue is gone. `2` also keeps the card's clocks up, which helps where the
processor is the slow one and costs power.

```
engine.set_low_latency(e, 1)          // 0 off, 1 on, 2 on and boost; the level in force
engine.low_latency_available(e)       // whether to put it in a menu
engine.low_latency_refused(e)         // why it is not on, in words
engine.latency_ms(e)                  // how old the input is when its picture is done
```

It is asked for as the denoiser is, by what it does. Today it is NVIDIA's
Reflex through Streamline, on Vulkan: `sl.reflex.dll` and `sl.pcl.dll` beside
DLSS's files, loaded for a program that asks before the start and for no
other. The level changes while the game runs. A frame-rate cap
(`engine.set_frame_cap`) is kept by the driver while the frames are held back,
since two waits one after the other are latency again.

`engine.run`'s loop says where in its frame it is: the frame begun, its
simulation done, its commands handed over, its picture shown. A program with a
loop of its own calls `vulkan.turn_begun()` before it reads its input and
`vulkan.turn_simulated()` before it draws; the rest is said for it.

`engine.latency_ms` is the driver's own timing of the last frames, from the
start of the simulation to the end of the card's work. What the display takes
to show it is not in it. `AE3D_LOW_LATENCY=0` times a run without holding
anything back, for the other half of a comparison; a profiled run prints
`profile input_age_ms` at its end.

### Frame generation

Two frames that were drawn, their depth and how each pixel moved between them
are enough to make frames that lie between, and
`engine.set_frame_generation(e, 1)` before `engine.run`, or
`AE3D_FRAME_GENERATION=1`, has one made and shown between each two (#1999).
The picture moves more smoothly and nothing else changes: the world steps and
the input is read as often as before, and a drawn frame is shown after the one
made to go before it, so what the hand does is seen a little later. It is for
a scene drawn often enough to be played already.

```
engine.set_frame_generation(e, 1)     // so many between two; how many it is
engine.frame_generation_available(e)  // whether to put it in a menu
engine.frame_generation_most(e)       // the most the machine makes, once it was on
engine.frame_generation_refused(e)    // why there are none, in words
engine.hold_frame_generation(e, true) // none for now: a menu, a loading screen
engine.fps(e), engine.shown_fps(e)    // drawn, and shown: two numbers
```

It is asked for as the denoiser is, by what it does. Today it is NVIDIA's
Frame Generation through Streamline, on Vulkan: `sl.dlss_g.dll` and
`nvngx_dlssg.dll` beside DLSS's files and low latency's, loaded for a program
that asks before the start and for no other. It runs with DLSS and without.
It wants:

- a presentation that does not wait for the display (`engine.set_present`,
  mailbox or immediate): on Vulkan it takes no vertical sync. Turned to
  vertical sync while it is on, it goes off and says so;
- low latency, which it brings with it at level 1 at the least and gives back
  as it was asked for when it goes;
- the graphics card and Windows' settings to allow it, which is the runtime's
  to say (`frame_generation_refused` tells hardware-accelerated GPU scheduling
  off from a driver too old and a card that does not do it).

The runtime reads the scene's depth, its motion vectors and its camera, the
picture before the interface was drawn over it, and the interface alone, so a
score stays where it is while the scene moves behind it. The interface is the
engine's overlay (`ae3d.hud`); what a program draws into the picture itself is
part of the scene. A cut (`engine.camera_cut`) makes no frame between the two
places. An interface over the whole frame is seen without being told, and
nothing is made under it.

The runtime stands in the swapchain's place, so the swapchain is made again as
it goes on and off, and off there is nothing between the frame and the display
and no image held. Something it cannot use turns it off for good, in words,
and the frames drawn go on. A motion blur whose shutter is a share of the
frame is cut by as many pictures as the frame has become; one given in seconds
is not.

`engine.fps` counts what was drawn, as it always did, and `engine.shown_fps`
the made frames too. Tell a player both or the first. A profiled run prints
`profile drawn_fps` and `shown_fps` at its end.

### Temporal anti-aliasing

`engine.set_taa(e, on)`, or `AE3D_TAA=1`. The projection is nudged a
fraction of a pixel each frame (a Halton sequence over eight frames), so
over frames every pixel sees its surface at eight points within itself,
and a temporal pass folds each frame into a history: each pixel's motion
vector says where its surface was on the screen last frame -- the
camera's motion, the model's, the figure's walk -- and the history read
there is held to the range of colours the pixel's neighbourhood has this
frame, so what the vector does not know of trails no ghost. The history
is clamped and blended with each colour over one plus how bright it shows
(Karis), so a lamp hundreds of times its neighbours does not decide every
pixel it reaches. An edge that was a staircase is a ramp, and the
shading's own aliasing goes with it.
On both backends; the pass runs between the reflection and the composite,
and the two history textures are written in turn.

The history is read with Catmull-Rom's cubic in five bilinear taps
(Jimenez, "Filmic SMAA", SIGGRAPH 2016), not one bilinear tap (#1503): a
moving camera reads it between texels every frame, and each bilinear read
is a small blur the next frame's adds to. Panning a grid of cubes at 3.6
and 9 m/s, the frame kept 0.974 of the same view held still with the
bilinear read and 0.986 and 0.984 with the cubic (`tests/test_taa_detail.ae`).
Held still, the jitter itself keeps 0.94 of the plain frame's detail:
`engine.set_taa_sharpness(e, s)` (0, the default, to 1; `AE3D_TAA_SHARPNESS`
in hundredths) gives it back with the spatial upscaler's sharpen (RCAS)
after the temporal pass at the frame's own size, as FSR 2 and DLSS sharpen
theirs; at 0.5 the still frame has 1.13 of the plain frame's detail. What
it sharpens is what the frame shows, never the history, so it does not
build up frame on frame. Below a render scale of 1 the upscaler's
sharpness stands. Vulkan.

### An exposure that follows the frame

A scene lit for a noon sun and a street lit by lamps want different
exposures, and a figure stepping into a headlight beam wants less than the
street behind it: tuning each scene's lights to one exposure is tuning the
next scene all over again (#378). With `engine.set_eye_adaptation(e, true)`
(`AE3D_EYE=1` for any program) the renderer measures what it drew and the
frame's exposure is steered from it, the way an eye adapts:

- Vulkan meters the current scene after fog and before TAA or DLSS on
  a grid tied to the display size. This keeps reconstructed highlights
  from feeding back into exposure. A custom HDR pass takes precedence.
  On Vulkan a sample's contribution to the near-white share rises
  linearly from zero at 0.75 to full weight at 0.85 linear luminance.
  Other paths measure the composite input. The light before exposure
  and tone mapping is blitted into a half-float texture and mip-chained down
  to 320 texels across (OpenGL: a blit and `glGenerateMipmap`; Vulkan: a
  blit chain after the composite), read back two frames late through a
  ring of buffers, so nothing waits on the frame just drawn; each texel
  then taken through the exposure its frame was drawn at, less the scene's
  compensation (below), and the tone
  curve, for the frame's mean linear luminance as it showed and the share
  of it near white (light averages where shown values do not, so the
  halving is of the light);
- the steering (`ae3d.exposure`, arithmetic a test drives by numbers): part
  of the way toward a mid-grey key (a night street stays night), down half a
  stop for every doubling of the near-white share past 0.2% of the frame,
  up no further than half a stop for each halving under that share (none
  at it, so lamps hold a night street and a sunlit frame's few glints do
  not hold it down, #1435), faster down (0.4 s) than
  up (1.2 s), between two stops under and one and a half over;
- the result, `frameExposure`, scales the scene's light in the composite,
  before the tone curve; the resolve and the temporal pass weigh brightness
  by it too.

What the meter weighs is the whole frame alike unless told otherwise, the
way a camera's average meter reads (#1482). A sunlit garage floor filling a
car's orbit view sets the exposure then, and the car in the shade at the
middle sits three or four stops under. `engine.set_eye_metering(e, mode,
x, y, radius)` weighs the frame about (x, y), across and down it from its
top left in 0..1, with `radius` in frame heights:

| mode | weight | for |
|---|---|---|
| `exposure.METER_AVERAGE` | the whole frame alike (the default) | a street, a square |
| `exposure.METER_CENTER` | a bell, 0.61 at `radius`, 0.14 at twice it | an orbit or chase camera keeping its subject in the middle |
| `exposure.METER_SPOT` | a disc of `radius` | a subject whose place on the screen is known |

The mean and the near-white share are both of the weighted frame, so a
bright surround neither darkens the subject through the mean nor through
its white. The controller still takes the frame only part of the way to
the key (0.3); `engine.set_eye_strength(e, 1.0)` puts what the meter reads
at the key, as a camera's spot meter puts its subject at mid-grey. A frame
of floor at 0.9 round a car at 0.02, by numbers: the average reads 0.84
with 93% near white, the spot on the car 0.02 with none, the
centre-weighted meter (radius 0.1) 0.14 with 13%. On Vulkan, a white plane
under a strong sun with a box in the middle settles at 0.25 on the average
meter; on a spot over the box at full strength the box settles at the key
(0.121) and the frame at 0.73. Vulkan; OpenGL meters the whole frame.

A scene lit by physical light needs an exposure as a camera does: a night
street under its lamps is stops darker than a noon square.
`engine.set_exposure(e, stops)` (the Rendering component's `exposure`,
saved with the scene) draws the frame at 2 to that.

With the adaptation on it is a camera's exposure compensation (#2079): the
frame is drawn that many stops over what the meter settles at, whatever is
in it. The meter reads the frame's light without it, so its key, its budget
of white and its range of stops are of the frame it would have drawn, and
none of them takes the setting back. A meter that sees the bias answers it:
under a covered sky over a quarter of the view, 0.6, 1.2 and 1.8 stops asked
for gave 0.47, 0.46 and 0.46, because the sky's white met the budget each
time, where a grey day under a pale sky is what a photographer adds a stop
for. The sky goes nearer white by it, and the tone curve holds what it can: a
sky settled at 0.57 of white shows at 0.77 a stop up, and keeps its shapes.

The street's chase frame, 240 frames in, drawn at 2560x1440 (a 1280x720
window on a 2x display, M1 Pro); a frame of a simulation stepped by the
clock, so the two renderers' are not the same moment:

| | pixels with a channel at 250 or more | mean |
|---|---|---|
| Vulkan, fixed | 0 | 11.7 |
| Vulkan, adapting | 1,529 | 22.7 |
| OpenGL, fixed | 0 | 7.2 |
| OpenGL, adapting | 530 | 18.6 |

The frame is tone mapped from its light (#656), so at the street's own
exposure nothing clips: the night street sits under the mid-grey key and
the adaptation lifts it until the lamps begin to near white. It costs
nothing a frame can see (Vulkan 19.53 fps against 19.50 without, at that
size). The
meter's buffer is in cached memory: read from the write-combined kind, the
quarter megabyte it is halved the frame rate. `street_drive` and
`zombie_city` run with it; it is off by default, so a scene lit for its
exposure keeps it and a test's pixels do not move under it
(`tests/test_exposure`).

### Volumetric fog

`engine.set_volumetric_fog(e, density, falloff, base, reach, anisotropy,
albedo)` fills the air between the eye and the scene with a participating
medium, on Vulkan (#915). The sun comes through a gap between buildings as a
shaft, a wall's shadow falls through the air, and a street lamp glows in the
mist within its reach. It all happens in the scene's light, after the
screen-space reflections and before TAA and the tone curve, so the fog is
light like any other and the frame's one exposure and curve apply to it.

- **The medium.** `density` is the extinction per metre at and below `base`
  metres up: 0.02 is a light haze, 0.1 a thick fog, 0 turns it off. Above
  `base` it falls by e every 1/`falloff` metres; 0 keeps it alike at every
  height, and 0.5 lays mist in the low ground. `albedo` is the share of what
  it takes out that it scatters. `anisotropy` is the Henyey-Greenstein g:
  0 scatters every way, and 0.9 gathers bright shafts round the sun.
- **The grid.** A froxel grid of 160 by 90 by 64 cells by default covers the view out to
  `reach` metres, its slices spread in log depth from 0.5 m. There are three
  compute passes:
  - **Light:** each cell takes the sun through the shadow cascades, the sky's
    light (the colour of `engine.set_fog`) and the 16 lamps nearest the eye
    that reach the view, with the lit shader's own attenuation, cut at each
    lamp's reach.
  - **Integrate:** each column is integrated front to back, conserving energy
    across a slice (Hillaire 2015).
  - **Apply:** the scene is seen through the column at its depth; past
    `reach`, it is seen through all of the column.
- **Stable.** The cell's sample is jittered along its slice each frame and
  blended with the last frame's at the same world point (reprojected by the
  previous view-projection), nine parts history to one. A still camera's
  frames agree to within the jitter's step. Setting the fog again lets the
  history go.
- **Each view its own air (#1654).** A view (a second camera: a mirror, a
  minimap, a split screen) keeps its own grid, sets and history, swapped in
  with the view's frame state, so its frames never blend into the main
  camera's history nor resize the main grid. Before, one shared grid was
  rebuilt at each view's size and its history mixed two cameras: with a
  half-size mirror rendered before each frame, the main frame ended 84 steps
  of 255 apart from the frame without it (20,174 channels off); now 4, inside
  the jitter's own 5 between runs. 270 frames with the mirror took 1.9 to 2.5 s
  before (three runs) and 1.3 to 1.45 s after, as no grid is rebuilt.
- **Cost.** Measured at 2560×1440 on an M1 Pro: 0.95 ms (post 3.05 ms to
  4.00 ms over 300 frames, unthrottled). The grid is the same at any
  resolution, so only the apply pass grows with the pixels.
- **On OpenGL** the distance fog stands alone. The old per-model
  `volumetric_*` preset, a march inside each material towards the key light,
  is retired: the grid lights all the air once, for every lamp and the sun,
  and with shadows.

Use `engine.set_fog_grid(e, level)` or `AE3D_VFOG_GRID` to set the Vulkan grid.
The Meridian graphics panel and the options example save this as Fog grid.
The setting changes the resolution of the light volume. Density, reach and
the preset's decision to enable fog remain independent.

| Level | Menu | Width ? height ? depth | Three RGBA16F volumes |
| --- | --- | --- | --- |
| 0 | Standard | 160 ? 90 ? 64 | 21.09 MiB |
| 1 | Economy | 96 ? 54 ? 48 | 5.70 MiB |
| 2 | Fine | 224 ? 126 ? 80 | 51.68 MiB |

These sizes exclude alignment, the output image and any retiring grids.
A live change starts fresh history on the next fog pass. The old grid stays
alive through its last GPU use. If allocation fails, rendering continues
on the previous grid. `engine.fog_grid(e)` returns the requested level.
An invalid level selects Standard.

Build `examples/atrium.ae` and run `python scripts/bench_fog.py` on a Vulkan
device with timestamps. It rotates the order over six runs per level, using
the same 1080p rail and an isolated settings directory. The reported time
is for the fog pass alone.

`AE3D_VFOG=n` turns it on in any program at n thousandths a metre, which is
handy for looking at a scene in fog without changing its code.

### Hot air (#1897, Vulkan)

Heat bends light, so what is seen through hot air swims. Three things make it,
together or alone, in one pass (`ae3d.shaders.hotair`) that only runs while one
of them is on:

```aether
engine.set_hot_ground(e, 0.0, 0.5, 0.35)   // ground level, how deep the heat is, how strong
engine.set_mirage(e, 30.0)                 // the ground 30 degrees over the air
slot = engine.haze_slot(e)                 // an exhaust, a vent, a fire
engine.set_hot_source(e, slot, foot, top, 0.12, 1.0, clock)
```

- **Over hot ground.** The heat is whole at the ground and falls by e every
  `height` metres. What is behind wanders by the square root of the length of it
  the eye looks through, so the ground ahead is still and a road's far end
  swims. `ripple` is how far a hundred metres of it makes things wander, in
  thousandths of a radian: 0.1 is what a strong day's air measures, which a long
  lens shows and a wide one does not; 0.3 to 1 is a film's. Nothing seen through
  less than `start` metres (20) moves at all. The ripple belongs to the
  directions it is seen in, not to the screen, so it stays put as the camera
  turns, and it rises and goes with the wind.
  How wide the ripple is belongs to the lens: what crosses the air less than its
  opening apart sways as one. Give it, and one picture has small ripples far off
  and large ones nearer:

  ```ae
  engine.set_hot_ground(e, 0.0, 0.5, 0.35, 20.0, 0.1, 5.0)   // seen through a 0.1 m lens, eddies up to 5 m
  ```

  The share two points' wander has in common then follows the law the wander's
  size comes from (Kolmogorov's spectrum, the tilt over a round opening) within
  0.05: with eddies up to 50 openings it is 0.75 half an opening apart, 0.48 at
  one, 0.25 at two and nothing at ten. Cells under two pixels, a wide lens's far
  ground, bend nothing. Without an opening the ripple is about 14 pixels wide at
  every distance.
- **The mirage.** Under `sqrt(2 (n - 1) dT / T)` of grazing, 7 thousandths of a
  radian at 30 degrees, the hot layer bends a ray back up: the far road shows
  the sky and what stands beyond it upside down, as if wet. It mirrors the
  frame, so what is off the frame is not in it.
- **Sources.** A cylinder from `foot` to `top` in any direction, wider as it
  goes, up to `engine.HAZE_SLOTS` (32) of them. A particle emitter's
  `set_haze` is one.

Nothing nearer than the hot air moves, to the bit: the pass takes the depth
behind each pixel and also what the bent ray would show. It is of the window's
frame; a view keeps the first four sources as upright columns. The ground is
level: over a road that climbs, set its height where the camera looks.
`tests/test_hot_air.ae` holds each of these.

![A straight road through a long lens at 30 degrees over the air](images/hot-road.png)

| added to the frame, ms on an RTX 4070 Ti | 1920x1080 | 2560x1440 |
|---|---|---|
| hot ground and its mirage | 0.09 | 0.08 |
| 8 sources | 0.08 | 0.09 |
| hot ground, its mirage and 32 sources | 0.19 | 0.18 |

### A lens before the eye (#1896, Vulkan)

`ae3d.lens` is a surface right before the camera with water and dirt on it: a
helmet's visor, a windscreen, a camera's glass.

```aether
import ae3d.lens

l = lens.visor(e)                 // or lens.windscreen(e), lens.new(e, metres_across)
lens.set_rain(l, 10.0)            // millimetres an hour; 200 behind another car's wheels
lens.set_dust(l, 0.01)            // dirt a kilometre
lens.set_insects(l, 0.3)          // one in some three kilometres; 0, as it comes, none
lens.splash(l, 0.5, 0.6, 0.02, 40, 0.002)    // a puddle: about there, 40 drops
lens.add_dirt(l, 0.7, 0.3, 0.004, 0.8)       // mud, rubber
lens.wipe(l, 0.0, 0.5, 1.0, 0.42, 0.7)       // a glove, a blade, across a band
lens.clear(l)                     // a tear-off
```

**The water goes as water does.** Rain lands by Marshall and Palmer's count of
drops for the air the pane sweeps, so a few fall on it at rest and it is
sprayed at speed. A drop hangs until gravity, the wind over the pane or the
pull of a corner is harder than its edge holds (Furmidge's balance: 2.3 mm of
radius on clean glass upright and still, a third of that at speed), then runs,
takes in what it meets and washes the dirt under it. The wet line behind it
draws together into a thread that parts into beads, so at speed the glass is
dotted along the wind. The wind is the camera's own speed against the world's; `set_air` states
another, and `set_gusts` how far it strays, which is what sets off the drops
that hang on the edge of letting go.

**No drop is laid by a pattern** (#1946). Up to 4096 are held, each where it
fell, stepped on the CPU and found by the shader in a grid; only what is too
fine to be told apart is a veil by how wet the glass is there. Each has an
outline of its own, since glass holds a drop's edge where it first met it.

**What hangs leans.** Weight and wind pull a drop's top over its foot, steep
ahead and flat behind, and draw it out by as much as they are of what its edge
can hold. The air is stopped at the glass itself, so a small drop sits in slow
air and feels the wind late (Hiemenz's flow, whose layer thins with speed): on
a visor the drops hang straight down at rest, fan out from its middle at 120
km/h, and at 250 stream to its edges. In a corner they are thrown aside with
the driver. It goes over as its edge creeps on the glass, a small drop in a
tenth of a second and one of two millimetres in most of one, so a corner is
seen to take them one after another. `drop_lean_x` and `drop_lean_y` read it.

**What runs is a streak.** At 250 km/h a drop crosses a visor at up to two
metres a second, a third of the glass in one frame at 60 a second. It is drawn
along all of the way it went since the last frame, as thinly as it was there for
less of the time, so its streaks join from frame to frame at any frame rate.

**Each drop shows the scene small and upside down**, by the angle a cap of
water bends a ray at each point of it, read from the frame made a quarter and a
sixteenth its size so a drop does not sparkle. Its rim is dark where the
light no longer gets through. `set_focus` is how far out of focus it is, the
dirt with its water: on a visor, a hand's width from the eye, a crumb is a
soft faint disc and the dust has no grain (#1920). Dirt
hides the picture by its grain and, turned to a low sun, glares. The dust of
the way lands as a film and as crumbs on it, under a millimetre and most of
them small, each smeared along the air. Insects are counted by the kilometre
and come one at a time, half to one and a half times their mean way apart: a
speck where one struck, one to four thin smears drawn out along the air and a
few flecks beyond, each its own; `add_insect` puts one at a place. Water on the
glass loosens dirt and takes it off within a minute or two, a wipe at once.

It is on the window's camera alone, and fixed to it: a driver who turns his
head turns the visor, but a windscreen would stay with the car. A clean lens
is not drawn; one in rain adds 0.07 ms at 1920x1080 and 0.10 at 2560x1440 on an
RTX 4070 Ti, one with half a film of dirt in heavy rain 0.085 and 0.13. On the
CPU its water steps in 0.05 ms a frame in rain at 60 m/s and 0.12 in another
car's spray.
`tests/test_lens.ae` holds the numbers; `AE3D_CAR=formula AE3D_HELMET=1
AE3D_RAIN=10 ./build/race_track` is one to look through.

![Rain on a visor at 114 km/h](images/visor-rain.png)
![The same drops at rest, at 60, 120 and 250 km/h](images/visor-speeds.png)
![Dirt on it against a low sun, and a glove across](images/visor-dirt.png)

#### Drops on glass in the scene (#2100, Vulkan)

The same water lies on a sheet of thin glass that is part of the scene: a car's
low screen seen from inside, a motorbike's, a canopy, a shop's window.

```aether
core.model_thin_glass(screen, 1.52, 0.92, 0.04)
l = lens.on_glass(e, screen)      // null for a mesh that does not tell its ways
lens.set_rain(l, 20.0)
lens.free(l)                      // before the model
```

The mesh lays its U and V once over the sheet, V 0 to 1 from one edge to the
other, and its normals point to the weather. Its size in metres and its ways
come from there and from its model's scale. The air over it is its model's own
speed against the world's wind, and what pulls on the drops is gravity and the
model's own push, so on a screen that leans back they stand while the car does
and go up and over its edge as it drives; `set_air` states another. `wipe`,
`splash`, `add_drop` and the rest are as they are before the eye, places in U
and V.

A pane made as it is, two faces with the same U and V and a cut edge of its own,
has its drops on the outer face alone (#2157). They are drawn once, on the face
turned to the eye, whether or not the engine leaves out those turned away: from
outside where they lie, from inside where the eye's ray, bent into the glass,
comes to them. On a bent pane the outer face is the larger of the two; a flat
one does not tell, `on_glass` gives null, and the caller says which side the
weather is on, in the model's own space:

```aether
l = lens.on_glass_out(e, pane, core.vec3(0.0, 0.3, -1.0))   // roughly is enough
```

A drop is drawn with the glass: a cap of water that leans the glass's normal,
so it glints as the glass does, and bends the eye's ray by Snell's law at the
glass and at its own face: below its middle up to 41 degrees up, which on a
screen looked down through at a road is the sky, and past that nothing leaves
the water, a drop's dark rim (#2114). What it shows is traced along that ray where the device traces rays
(`engine.set_ray_reflections`), so it is the scene the other way up; elsewhere
it is the sky and the reflection probes. A pixel reads the drops only where it
is less than 1.5 mm wide on the glass, fading from 0.8: a pane further off
shows none. A small drop, a few pixels across, takes four
rays a pixel, since its way turns by a good part of the scene from one to the
next.

What is too fine to be told apart is on the sheet as a lens before the eye has
it (#2114): water veils up to a third of the picture behind it with the mean of
the scene, and dirt (`add_dirt`, `set_dust`, `set_insects`, its colour by
`set_dirt_colour`) hides it by its grains and glares against a low sun. Both are
read at any distance, the grains as their mean where a pixel is wider than they
are. They go to the device every fourth step.

`benchmarks/bench_glass_drops` at 1920x1080 on an RTX 4070 Ti, medians, drops
against dry glass: 0.16 ms for a screen of 0.9 by 0.1 m 0.6 m from the eye, 0.63
for a pane that is all of the picture, 0.03 for one 6 m off, and 0.17 for dirt all
over the pane. On the CPU the water steps in 0.1 ms a frame with 4096 drops at
rest and in 0.52 at 60 m/s. `tests/test_glass_drops.ae` holds the rest.

![Rain on a low screen at rest and on a window, a street behind](images/glass-drops.png)

### Mirrors: a second camera on a model's glass (#2119)

`ae3d.mirror` puts a mirror on a model in one call:

```aether
import ae3d.mirror

m = mirror.new(e, glass, mirror.MEDIUM)        // a flat one, on the model's flattest side
door = mirror.new(e, door_glass, mirror.LOW, 1.4)   // one that bulges, 1.4 m round
mirror.aim(door, eyes, behind)                 // turned as a driver turns it: eyes see behind
```

It is the mirror of the window's camera, from any place it goes to. The scene is
drawn a second time, small, from the camera's image behind the glass, with the
glass as the near plane and its edges as the picture's: nothing behind the glass
is in it, and no pixel is drawn beside it. The image of an eye `d` metres before
a glass of radius `R` stands at `d R / (2 d + R)` behind it and is as much nearer
its middle, which is why a door mirror sees so wide.

| Quality | Most lines | Reach | Levels | Shadows | Drawn |
|---|---|---|---|---|---|
| `mirror.LOW` | 128 | 120 m | as if 3 times as far | none | every third frame |
| `mirror.MEDIUM` | 256 | 300 m | as if twice as far | none | every other frame |
| `mirror.HIGH` | 512 | 1000 m | as the window's | its own | every frame |

- The lines are the most it has: it is drawn as large as the glass is on the
  screen, in one of three sizes, each half the last.
- While the glass is out of the picture, hidden, or turned away, nothing is
  drawn. One that a wall hides is still drawn.
- Mirrors drawn every second or third frame take turns, by the order they were
  made in.
- `mirror.set_lines`, `set_reach`, `set_detail`, `set_shadows`, `set_every` and
  `set_hidden_layers` change one part of the cost after the quality.
- The model's texture coordinates are laid anew over the glass, and it shows the
  view's light as its own: a material's colour and pictures are not seen. Let
  the glass be a model of its own, and its housing another.
- A mirror in a mirror shows its last picture there, laid for the window's
  camera and not for the mirror's.

`core.camera_set_shift(cam, x, y)` is what draws a picture through a pane from
one side: the picture moved across its own plane, in halves of its width and
height, as a view camera's lens is.

![A flat mirror and one that bulges, in a room](images/mirrors.webp)

*`examples/mirrors.ae`.*

![Three mirrors in an open car, seen by its driver](images/mirrors-car.webp)

*`AE3D_CAR=formula AE3D_HELMET=1 ./build/race_track`: a flat one on a stalk and
one at each side that bulges, aimed for the eyes in the helmet.*

The card's ms for the whole frame of that drive at 1920x1080, on an RTX 4070 Ti,
the least of five runs taken in turns:

| | None | One | Three |
|---|---|---|---|
| `mirror.LOW` | 1.14 | 1.18 | 1.23 |
| `mirror.MEDIUM` | 1.14 | 1.24 | 1.31 |
| `mirror.HIGH` | 1.14 | 1.58 | 1.70 |

- They are means over the frames, so one drawn every third frame counts a third.
- It is a small scene. What a mirror costs follows what its reach has in it, and
  most of what HIGH adds is its own shadows and levels.
- The processor's frame was 2.1 ms with none and between 1.9 and 2.1 with them,
  which is what one run differs from the next by. The mirrors' own part is 0.03
  ms for the three.
- With no glass in the picture, `examples/mirrors.ae` looking the other way
  (`AE3D_AWAY=1`): 0.44 ms on the card and 1.2 on the processor, with two and
  with none.

`tests/test_mirror.ae` holds where things stand in the glass, flat, bulging and
turned, and how often and how large it is drawn.

### A television signal (#2103, Vulkan)

`ae3d.television` shows the frame as an analogue television signal of the 1950s
to the 1990s carried it: for a game set in those years, a monitor in a room, a
camera on a wall. It is not a filter over a clean frame. The frame is read into
fields, the fields into lines, and the lines go through what a signal went
through.

```aether
import ae3d.television

tv = television.new(television.LINES_625)    // or LINES_525
tv.link = 0.3                                // a poor radio link, 0 whole to 1 gone
engine.set_television(e, tv)                 // a view's: engine.view_set_television
...
engine.set_television(e, null)
television.free(tv)
```

What it does, in the order it is done:

| Step | What | Fields of the `Television` |
|---|---|---|
| camera | two fields a frame, each of the moment it is due at (50 or 59.94 a second), its lines two rows of the raster high; a gain, a knee and a clip at white; a light over white leaves a smear down its column | `gain`, `knee`, `knee_slope`, `smear`, `noise` |
| signal | brightness held to 5 MHz (4.2 for 525 lines) along a line and colour to 1.3, edges sharpened, and in a composite signal the colour on its carrier among the fine detail | `composite`, `bandwidth`, `colour_bandwidth`, `sharpness`, `line_sharpness` |
| link | noise, sparks, torn lines, then the colour and whole fields, all from one number that comes and goes about what is asked | `link`, `held` |
| set | the colour taken off the carrier: fine stripes turn to colour, edges of colour crawl with dots | `colour` |
| tube | both fields' lines, the older's giving way to the newest, so that what moves combs a little and nothing gets darker; the picture 4:3 with the sides black, or the frame's own for a game to draw on | `persistence`, `spot`, `aspect`, `sides` |

The systems' numbers are those of Recommendation ITU-R BT.470-6 (tables 1 and
2): the line and its blanking, the bandwidths, the carrier and its cycles from
line to line, the two colour signals. A line has a sample every quarter of a
cycle of the carrier (922 and 754 across the picture). One thing is short of the
standard: 525 lines' narrower colour signal is 4.3 dB down at 0.6 MHz where it
asks for 6. The rest is a look, chosen by eye: the noise, the smear, the knee,
the sharpening and how a link fails.

A frame that comes slower than the fields do draws both of that moment: at 30
frames a second there is no half frame of motion between the two fields.

**The interface.** What the hud has drawn when `hud.through_signal(o)` is called
goes through the signal, as a station's own graphics did; what it draws after
stays sharp over the picture, as a player's menu should. Pictures shown with
`engine.texture_show` stay over it unless `tv.pictures` is set.

A `Television` is of one picture, the window's or one view's, and runs on real
seconds: a camera goes on while a game is paused. Off, it is no pass, no
pipeline and no image. On, it takes 0.08 ms of an RTX 4070 Ti for the 4:3
picture of a 1920 by 1080 screen.

`tests/test_television.ae` measures it on test charts. `AE3D_TELEVISION=625
AE3D_LINK=30 ./build/race_track` is one to look at.

### Tone mapping

The default ACES fit maps each channel independently. To compare bright
paint and metal under the same lights, switch to
[Khronos PBR Neutral](https://github.com/KhronosGroup/ToneMapping/blob/main/PBR_Neutral/README.md#pbr-neutral-specification).
It subtracts a small neutral offset, scales all three channels together
when highlights compress, and brings intense reflections toward white.

```aether
engine.set_tone_mapper(e, engine.TONE_PBR_NEUTRAL)
curve = engine.tone_mapper(e)
engine.set_tone_mapper(e, engine.TONE_ACES)
```

The switch is a uniform in the existing composite pass. It acts on exposed
linear light before sRGB encoding and colour grading. Raw capture channels
bypass it. No extra render target or shader rebuild is needed.
The scene light stays the same between previews, including the light from
world labels and the sky. The screen HUD is drawn after this transform.

### Colour grading

A grade is the art-directed look of a frame: warm at dawn, cold at night, a
sickly green in a poisoned fog. It is made the way colourists make one. Take
a screenshot, paste the neutral strip beside it, grade both together in an
image tool, and cut the strip back out. On both renderers (#1118):

- `grade.write_strip(grade.neutral(32), "neutral.png")` writes the neutral
  strip: 1024 by 32, thirty-two squares side by side. Blue rises from square
  to square, red rises to the right inside each square and green rises down.
- `engine.load_grade(e, path)` reads a strip PNG of any size n (n² wide by n
  high, n from 2 to 64) or an Adobe/Resolve `.cube` file (`LUT_3D_SIZE`, a
  domain of 0 to 1). It returns a handle, or 0 after printing why.
  `engine.add_grade(e, table)` takes a table a program made with
  `ae3d.grade` instead.
- `grade.cdl(size, slope, offset, power, saturation)` builds a table with
  the [ASC CDL forward transform](https://opencolorio.readthedocs.io/en/stable/api/transforms.html#PyOpenColorIO.CDLTransform).
  The three vectors provide RGB parameters. Each channel is multiplied
  by its slope, offset, clamped to [0, 1] and raised to its power.
  Saturation mixes the result away from its Rec. 709 luma. Values are
  clamped again when stored as bytes. This operates on display colours.
  The neutral slope and power are (1, 1, 1), the neutral offset is
  (0, 0, 0), and saturation 1 preserves colour. Saturation 0 gives grey.
  Build each look once and pass it to `engine.add_grade` for reuse.
  Try **G** in `examples/atrium.ae` to cycle through the four looks,
  including while paused. `AE3D_LOOK=2` starts with the cool look.
- `engine.set_grade(e, a, b, t)` grades the frame by `a`, `t` of the way (0
  to 1) toward `b`. A day's look moves with `t` over the hour, from dawn's
  grade to noon's. `b` 0 is `a` alone, and `a` 0 is no grade.
  `engine.free_grade` lets one go.

The table is a 3D texture read by tetrahedra in the composite, the usual way
to read a grade: each cell of the lattice is cut into six about its grey
diagonal, and a colour is a mean of the four corners of its own sixth. A grey
therefore meets only the two greys beside it. A trilinear read mixes in all
eight corners, colours among them, and tinted the greys between a film
table's points by up to 2 of 255 (#2047). The lookup
happens on the colour the pixel shows: after exposure, tone mapping and sRGB
encoding, and before the grain, FXAA, and the program's own after-tone-map
pass. A grade authored on a screenshot therefore applies exactly as
authored. The lattice's points are the texels' centres, 0 and 1 the first and
the last, and the neutral table returns every colour
within half an 8-bit step. The cost is two texture taps a pixel for each
table: two of the lines between the four corners are edges of the lattice,
along which the texture's own filter is exact.
`grade.lookup(table, colour)` is the same lookup on the CPU, for colouring a
HUD to match or checking a table.

`AE3D_GRADE=look.cube` grades any program by a file, to judge a look on a
real scene without changing its code.

### Billboards

`model_set_billboard(m, mode)` turns a point-instanced model's mesh to the
eye at every point: upright (mode 1), spun about the world's up alone, so
a streak of rain stays a streak; or full (mode 2), tipped to face the eye
as well, for a flake or a mote; or a streak (mode 3), which the next
section is about. The weather's particles are a quad with a soft disc for a
texture, drawn as streaks.

### Streaks: points drawn as the lines they cross (#1905)

A drop at 9 m/s is not seen as a drop: the eye and the shutter hold it for
long enough to be a line (K. Garg and S. K. Nayar, "Vision and Rain", 2007).
`model_set_streak(m, streak, rest, nearest)` draws a point-instanced model's
points so. `streak` is one vector, the way a point goes past the camera while
the shutter is open, in metres: its own velocity less the camera's, times the
shutter's time (`model_set_streak_past` takes the three and gives each view its
own, [Drift](#drift-points-that-travel-by-themselves-1961)). The length and the slant of every streak on the screen follow
from it, each at its own place: beside a camera at speed they lie along the
road, ahead of it they spread from the point it drives at, and one coming
straight at the eye is a dot. The model's scale is how wide it is drawn: `x`
far off, so that it does not break up there, and `y`, its own width, close to;
between them two pixels and a third of a 1080 line picture, through whatever
lens: 0.0025 of its distance at 60 degrees and 0.0002 at 5.

![Rain from inside a helmet at 113 km/h, the visor wet](images/rain-streaks.png)

A longer streak is the same drop's light over more of the picture, so it is
fainter (Garg and Nayar: a drop `w` wide that goes at `v` past a shutter open
for `T` hides `w / (v T)` of what is behind it). `rest` is the length whose
opacity is the model's; one `n` times as long has an nth of it, whether the
shutter was open longer or the camera goes faster (#2123). So a longer shutter
has longer, paler lines and no more light for it. A line shorter than `rest` is
no whiter than the model says, so a very short shutter does lose light: the
weather's rain has a `rest` of 8 cm, which a hard rain crosses in about 1/110 s.
A streak goes down to 0.04 of the opacity, and to 0.1 where it is
under a pixel wide, which is where most of them are; past that nobody would see
it, so there are as many fewer, and the pixels covered, which are the cost, stop
growing with the speed.

**The lens.** With depth of field on (`engine.set_depth_of_field`), a streak
before or behind the distance in focus is as wide as the disc a point there is
spread over, and its light over as much more of the picture (#2123): through a
long lens set on something far off, the drops a few metres before it are a faint
veil and not white spikes. The passes of the depth of field cannot do it, since
what blends is not in the depth they read. The disc is not held to `max_radius`,
which is there for those passes' cost. A view has no depth of field, and its
streaks are sharp; OpenGL's are too.

![A storm before and after #2123 and #2101: standing, at 234 km/h, and through 5 degrees](images/rain-through-a-lens.webp)

Nothing is drawn nearer the eye than `nearest` metres: a streak is gone there
and whole at twice it. For a place that is dry inside, a car's cabin, a tent
or a porch, `core.dry_box_set(k, centre, turn, half)` holds up to four turned
boxes no streak is drawn in: the part of it outside is kept. Set it each
frame for one that moves; `dry_box_clear(k)` takes it away. What stands over the
rain keeps it off by itself
([Shelter](#shelter-no-rain-under-a-roof-and-splashes-on-it-2003-2004)): the boxes
are for what no model says, a cabin whose windows are seen through.

The weather does all of this itself, for every kind. It takes the camera's
velocity from where the eye was a step ago (a jump of more than 20 m/s in one
step is a cut, and gives no streak), and a view's from its own camera
(`core.eye_watched`, which a program may use for its own):

```aether
weather.set(w, weather.RAIN, 0.8)
weather.set_shutter(w, 1.0 / 48.0)                    // a film camera's; 1/18 s is the default
weather.set_nearest(w, 0.8)                           // metres; 0.5 is the default
weather.set_opacity(w, 0.7)                           // paler at every length; 1 is the default
weather.set_dry_box(w, 0, cabin_middle, turn, half)   // the cabin
```

60,000 drops, the transparent stage on an RTX 4070 Ti, against the upright
half metre lines drawn before, which followed no camera:

| | Before | At rest | At 42 m/s |
|---|---|---|---|
| 1920x1080 | 0.46 ms | 0.50 ms | 0.58 ms |
| 2560x1440 | 0.62 ms | 0.67 ms | 0.80 ms |
| Pixels lit, 1920x1080 | 322,000 | 323,000 | 370,000 |

`tests/test_streaks.ae` holds the lengths, the directions, the light, the
nearest and the boxes to their numbers, `tests/test_weather.ae` the streak at
rest and at 42 m/s. OpenGL draws the streaks and the boxes too, but every
point of them: it has no instance number to choose by.

### Drift: points that travel by themselves (#1961)

Rain, snow, dust, embers off a fire, a shoal, pollen: things alike that fill
the air and go one way. Moving each on the processor and sending the lot every
frame is most of what a rain costs there, and nobody follows one drop. A
point-instanced model with a drift is sent once, and its vertex shader works
out where each point is:

```aether
// Once: each point where it begins, a share of the box each way, 0 to 1.
core.model_set_instance_positions(m, shares, 100000)

// Each frame: the box round the eye and how far everything has gone.
gone = core.v3_add(gone, core.v3_mul(velocity, delta))
core.model_set_drift(m, core.v3_sub(eye, half), size, gone, 0.0, clock)
core.model_set_instances_shown(m, count)
```

A point that leaves the box comes in at the other side, and one that went
through it from top to bottom comes in at a place of its own, so a column of
drops is not seen to fall twice. The box may ride with the eye: the points
stand in the world, and the box only says which of them there are. `gone` is
the way summed step by step, not a velocity by the clock, so a wind that turns
or a rain that hardens moves a point by no more than the step it blows. With a
`sway` above 0 each also sways to the sides in its own time, as a flake does.

`model_set_instances_shown` draws the first so many of the stream and leaves it
as it is, so a rain that gathers sends nothing either; it is a point stream's
alone, and copies of a mesh are all drawn. The bounds are the
box's, whatever the count. `model_drift_point(m, k)` is where point `k` is, the
shader's own sum on the processor, for a program that asks; `model_clear_drift`
leaves the points where the stream says. The weather's rain, a hundred thousand
drops, went from 3.4 ms of the processor a frame to 0.002.

A mirror's camera, a drone's or the other half of a split screen may look where
the window's box does not reach. `model_set_drift_ride(m, true, ahead)` puts the
box about each camera that draws it, its middle `ahead` metres before that
camera's eye: the same stream, still sent once, and only the three rows of the
box differ from one camera to the next. Two cameras near each other see the same
drops, since the points stand in the world. What is read back is of the
window's box. `model_set_streak_past(m, going, eye, shutter, rest, nearest)` does
the same for the streaks: it is `model_set_streak` from the points' velocity and
the camera's, so that a view draws its own, by the way its camera went since it
was last drawn. The weather asks for both. A reflection probe's faces have the
box and take the streaks as they are given. OpenGL draws every camera's from
the box and the streak as given, which the weather sets by the window's camera.

### Shelter: no rain under a roof, and splashes on it (#2003, #2004)

Rain and snow stop at the first solid thing on their way: a roof, a bridge, a
tunnel, the ground. Where the rain comes down there are splashes. The weather
does both by itself, on every view:

```aether
weather.set(w, weather.RAIN, 1.0)
weather.set_splashes(w, 0.5)       // half as many; 0 for none
weather.set_sheltered(w, false)    // through the roofs again, and no splashes
engine.set_shelter_size(e, 1024)   // a finer map; 512 as it starts, 0 for none
engine.set_shelter_limit(e, 9)     // the most whole tiles it may grow to; 16 as it starts
```

Any point-instanced model whose points fall one way may ask the same, ash or
sparks from above:

```aether
core.model_set_sheltered(m, velocity, shutter)    // again whenever they change
core.model_set_shelters(awning, core.SHELTERS_YES)  // seen through, and keeps it off all the same
core.set_crown_share(0.1)                         // a denser wood: a tenth falls through; 0.25 as it starts
```

The scene is seen once along the way the things fall, from above, into a small
depth map (`ae3d.shelter`), and the vertex shader reads it where it places a
point: one past the first surface there is not drawn, and a streak ends on it.
A drop's path is along the map's way, so it is over one texel all the way down.
The map is made of tiles, each for one way and one place, of the world and not of
a camera: a mirror beside the eye reads the eye's, a drone far off has one of its
own, and so has snow that falls beside rain.

There are as many tiles as are asked for (#2013). The map starts with room for
four and grows to nine and sixteen, `set_shelter_limit` at the most:

| Room for | Memory at 512 texels a tile, both layers |
|---|---|
| 4 tiles, as it starts | 8 MB |
| 9 | 18 MB |
| 16, the most | 32 MB |

Past that the views share it by how tall their pictures are beside the window's:
one half as tall has a tile of half the side, one a quarter as tall a quarter.
Past that the smallest view goes without, and what falls in it falls through
roofs. A tile is never taken from a view as large, so nothing is placed again
while nothing moves. One camera reads twelve at the most.
`engine.shelter_stats(e).without` counts what was asked for and not had.

A tile is good for 10 m of the eye's way from its middle and for a degree of the
rain's. The next one is placed before the eye needs it, by how the eye went and
the wind turned in the last two frames, and drawn a part a frame, eight parts at
the most and never less than 64 draws, while the eye goes on with the one it has
(#2010). So past 2,048 things drawn one by one, a third of which shed the water,
an eye at 42 m/s has at the most 384 of them drawn into the map in any frame,
where a frame every 18 m drew all of them, twice over (`tests/test_shelter.ae`).
An eye that jumps has its tile drawn whole in the frame it is there. At 300 m/s
there is one frame for it and it is whole all the same.

A tile has two layers, as a lamp's faces have. What stands still is drawn into the
one when the tile is placed, and when something in it has changed, at most every
eighth frame; a tile of more than 64 draws has that done beside it too, a part a
frame. A thing that begins to move is gone from where it stood after two frames,
or after those parts. The layer that is read is a copy with what moves drawn over
it. So in a frame where nothing moves nothing is drawn, and with nothing asking
there is no map, no gathering and no pass. The passes and the pipelines are the
lamps' own; the way it is drawn does not depend on the shadows, on or off, by map
or by ray.

| What | Kept off by it |
|---|---|
| Opaque or glass, one piece (a building, a car, the ground) | yes |
| The same with no shadow (`model_set_casts_shadow`) | by the faces it turns to the sky, so a dome round the scene is no roof |
| Water (`core.DRAW_WATER`: `ae3d.water`, `ae3d.shallow`), seen through or not | yes, at its surface: a sea's with the waves of this frame, a shallow's as its heights were last sent |
| A tree in the wind (`SWAY_TREE`) | all but a share of it, `core.set_crown_share` |
| A figure, with a skeleton or of a crowd (a pose bank, `core.model_crowded`) | by a box about each joint, the 32 nearest the eye within 40 m |
| Grass in the wind, points, a crowd's pictures (`model_set_impostor`) or one on fixed routes (`crowd.device_crowd_routes`) | no |
| Anything else seen through (`BLEND_ALPHA`) | no; `SHELTERS_YES` |
| Anything a program says `SHELTERS_NO` of | no |

**Under a tree** a share of the rain falls as if there were no crown and the rest
is not there (#2011). Rutter's canopies let a tenth to four tenths of it through
their gaps (Agricultural Meteorology 9, 1971); the setting is one number for every
tree, a quarter. Which drops are through is drawn by lot, drop by drop, and holds
all the way down, so no part of the crown has a hole in it and there is no
pattern. A tile with a tree in it has a second beside it with the crowns, and a
scene with none has none. What drips from the leaves later is not drawn.

**A figure** is as many boxes as it has joints with flesh on them
(`ae3d.bodyboxes`), each at least a texel wide, so a head and shoulders are in the
map at any size of it. They are drawn over what stands still in every frame, one
instanced draw a tile, and nothing is skinned for them. `SHELTERS_YES` has the
mesh itself instead, as it is posed.

A crowd's copies are figures too (#2214), and share the 32. Each has its boxes
where the bank has its joints at its own phase, the two frames beside it mixed as
the vertex shader mixes them. Nothing is read back: the copies are the program's
own instances, or the columns it gives a crowd sorted on the device
(`crowd.device_crowd_update`), read once a camera a frame. A body and what it
wears over the same copies are one figure. A crowd on fixed routes is worked out
on the device alone, and rain still falls through it. `SHELTERS_YES` changes
nothing for a crowd.

**A sea** is drawn into the map by its own vertex shader, so a drop ends on the
wave that is there: a draw and a copy of the tile in every frame it is over.

A texel is the edge's error: under the weather's rain, 150 m across, 0.3 m at
512. Snow in a wind is asked for along 45 degrees at the flattest, as it is
carried in under an eave; dust goes round everything and asks nothing. The dry
boxes keep on as they did.

![One picture many times over, and seven of many sizes with rings](images/splashes-apart.webp)

**Splashes.** `core.model_set_splashes(m, life)` draws the points of a drift that
asks for shelter where what falls comes down: each is a place on the surface the
map holds for `life` seconds, then another, so all of them are seen and none is
under a roof. It is worked out from the numbers the drift is sent by, and nothing
else is sent. On a slope they stand on the slope: the place is taken between the
four texels round it, and they stand square to it. A drop that only glances off a
surface does not break up on it, so they get fewer as it slopes to the rain's own
way and there are none on a steep wall: none where under three tenths of the
drop's speed goes into it, all of them from seven tenths (Mundo, Sommerfeld and Tropea
1995) (#2166). The weather's are five a second on a square metre for each
millimetre an hour, 12,800 at once in hard rain, and one lasts a tenth of a
second; they are out to some 25 m before the eye and thin out towards that, and
past it the ground has the rings (below). They have the drops' seed, clock, rate and
way. One is not where one drop that was seen came down: the drops drawn stand for thousands each and are spread through
90 m, and a splash for each would be two or three a second on a square metre. Of
the drops that fall about one in thirteen has one (J. S. Marshall and W. Palmer,
"The distribution of raindrops with size", 1948). None is drawn less than two
pixels and a third of 1080 lines wide, and there are as many fewer. There are
none of snow or dust, and the wet ground is not changed by where they fall.

No two next to each other are alike (#2101). Each has one of seven pictures,
half of them mirrored: a whole crown, a leaning one, a low rim, a few thrown
droplets, since on a wet rough road few drops make the crown of the photographs.
Most are small and few large, as the drops are: half of them are under 0.57 of
the size given. Where water stands, from a ground film of 0.7 up
(`weather.give_ground`), a share of them are rings that open on it, lying flat.
The model's flipbook is the sheet, its last frame the ring
(`core.model_set_flipbook`).

`core.model_set_splashes_past(m, eye, shutter, rings)` is the camera's own way,
as for the streaks: each is drawn out by as far as the ground goes past while the
shutter is open and is as much fainter. A camera that stands sees crowns, one
that walks sees them smeared, and one at 100 km/h and more sees next to none, view
by view. The weather does it by itself.

```aether
weather.set_splash_look(w, 0.05, 0.03, 0.4)   // a large one's width and height, metres, and its opacity
core.model_set_soaks(lawn, true)              // grass, sand, gravel: no splash on it
```

`model_set_soaks` says that a model takes the water in. It keeps the rain off
what is under it as before; there are splashes only where something else is the
first thing under the sky. While a scene has any such model the splashes have a
second tile of the map, its texels the first's, drawn without them.

A ground whose layers are several surfaces in one mesh says it of each (#2141):

```aether
core.model_set_layer_soaks(ground, 1, true)   // its grass takes the water in, its asphalt does not
```

A layer never told does as its model. Where layers meet, a drop splashes if those
that shed the water have at least half of the weight there. The weights run
evenly over a triangle, so that border is a straight line across each one it
goes through: `ae3d.soaking` cuts the mesh along it once, and again when the mesh
or its weights are written, and the second tile is drawn from the part that
sheds. No shader is asked and no other pass draws it. The heights by which
`model_set_layer_blend` sharpens a border in the picture are not in it: they move
it by a stone or a tuft. A mesh posed by bones or by morph targets goes by its
model alone. `tests/test_soaking.ae`, `tests/test_splashes.ae`.

![Heavy rain on one ground of asphalt and grass: above, splashes on both; below, its grass told to take the water in, on the asphalt alone](images/layers-soak.webp)

**Rings.** Water that lies on a surface (`engine.set_wetness`, what a
material's porosity leaves of it) is ringed by the rain (#2012): the weather
says how much comes down (`core.rain_rings_set(rate, seconds)`, millimetres an
hour, for a program with no weather), and the lit shader leans the film's normal
by a ring for each drop seen to splash, 128 a second on a square metre at 25 mm
an hour, each a packet of the slowest waves there are on water: 1.7 cm long, at
0.22 m/s. A pixel shows what the mean of the waves under it is, and the
rest of their slope is roughness, so nothing sparkles and a road's mirror is
broken up all the way, past where a ring is a pixel wide. None in the dry boxes,
and none under a roof only where the ground there is not wet. Vulkan. Past some
8 m a ring is under a pixel and only the roughness is left. The sun and the
lamps' own light spread by it everywhere; a lamp seen in a traced mirror does
where the mirror is drawn as rough as its surface (`engine.set_glossy_reflections`).
`tests/test_rain_rings.ae` holds the slope shown and the roughness left to one
whole at any distance and slant.

![Lamps in standing water, still and in rain of 25 mm an hour](images/rain-rings.png)

**Water that stands.** Those rings are all there is on a road's film. Where water
stands deeper, rain raises longer waves too, 2 to 6 cm, which last and cross one
another (#2201). A surface says how deep it is:

```aether
core.material_set_water_depth(puddle, 0.009)   // metres; 0, the default, says nothing
core.model_set_water_depth(m, 0.009)           // of every material of a model
```

| Rain, mm an hour | No depth stated, far off | 3.5 mm | 9 mm | Deep |
|---|---|---|---|---|
| 10 | 0.14 | 0.25 | 0.34 | 0.39 |
| 25 | 0.17 | 0.28 | 0.38 | 0.44 |
| 50 | 0.20 | 0.31 | 0.42 | 0.49 |

*How rough the water is once its waves are too small to be seen: the fourth root
of their mean square slope.* The deep column is Craeye, Sobieski and Bliven's fit
to measured ring waves (1997), as Balasubramaniam and Ruf quote it (Remote Sensing
of Environment 239, 2020); their own paper was not read. The thin ones are worked
out and not measured: the fit, less what the bed's drag takes of each wave after
linear wave theory, over clean water. Dirt or oil on it would leave more.

As the rings, a pixel shows what it can of the waves and has the rest as
roughness. They come and go with the rain, so a puddle is a mirror again when it
stops, with nothing for the game to do but the depth. State the depth or a
roughness that has the rain in it (`material_set_wet_roughness`), not both. A
depth wets nothing: the scene's wetness, a game's own or the weather's, does.
`tests/test_pool_waves.ae` holds the waves to that table and looks for any of them
that comes again.

`engine.shelter_stats(e)` counts the tiles, how often one was placed, its still
layer drawn and copied, the draws that took, and what moves drawn over it.
`tests/test_shelter.ae`
holds the tiles to their numbers, `tests/test_shelter_drawn.ae` the drop under a
roof, a moving one, a view's and the still frame, `tests/test_splashes.ae` where
the splashes stand. OpenGL has no map: what falls falls through, and there are no
splashes.

### Text in the world

Name tags, damage numbers, signs and labels are asked for the way the HUD's
text is, every frame, from the HUD (`engine.hud(e)`), with a place in the scene
instead of a place on the screen (#871):

```
hud.world_text(h, x, y, z, 0.4, "Grunt", hud.rgba(1.0, 1.0, 1.0, 1.0))          // faces the camera
hud.world_text_fixed(h, x, y, z, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.5, "EXIT", c)  // lies along right and up
hud.world_text_upright(h, x, y, z, 0.4, "Oak", c)                               // turns about the world's up only
hud.world_text_depth(h, false)                                                  // the runs after it are over everything
hud.world_text_pixels(h, true)                                                  // their sizes in screen pixels
hud.world_text_outline(h, hud.rgba(0.0, 0.0, 0.0, 1.0), 2.0)                    // outlined, 2 of the size's units wide
hud.world_text_shadow(h, hud.rgba(0.0, 0.0, 0.0, 0.6), 2.0)                     // shadowed, 2 down and right
```

The size is the em in the world's units, so a label shrinks with distance as
the thing it names does; the text is centred on the point both ways. A
`world_text` run faces the camera it is drawn from (its axes are the camera's,
so it is parallel to the picture) -- the window's, or a view's: a view draws
the world text from its own camera. A `world_text_upright` run turns to the
camera about the world's up (+y) only, its lines level and its tops up however
high or low the camera is: a sign on a post. A `world_text_fixed` run lies in
the plane its two axes make, drawn from both sides and mirrored from behind.

After `world_text_pixels(h, true)` the size is the em in pixels on the screen,
so a name tag is as readable far away as near. Its scale is found at each
draw, from that draw's camera and the height of the frame as it is shown (the
window's, or a view's; the render scale does not change it): twice the point's
clip w over the projection's vertical scale and the height is the world a
pixel spans there. It holds under an orthographic camera too.

`world_text_outline(h, colour, width)` draws a run of the same glyphs under the
text in `colour`, its edge lowered in the field by `width` (the HUD's
`text_outlined` rule, and its limit: about 0.08 of the em); `world_text_shadow(h,
colour, offset)` a run moved `offset` right and down along the text's own axes.
Both are in the size's units, so a share of the em at any size, and each is a
run (and a draw) of its own, before the text. Like `world_text_depth`, the
pixels, outline and shadow switches hold for the runs after them until the
frame's `hud.clear`. For world text, each RGB channel through 1 is a display value.
Above 1, it multiplies the linear light of display white before bloom
and tone mapping. For example, `hud.rgba(3.0, 0.4, 0.1, 0.75)` triples
red's white radiance and keeps green, blue and coverage unchanged.
The screen HUD continues to use display colours. `hud.clear` forgets the
runs each frame. The renderer accepts 512 runs per frame and warns once
when it drops additional runs.

Vulkan builds its ray scene from models. World text is a separate draw
after those models, so it can appear in a screen-space reflection while
the ray-traced reflection shows only the underlying sign. This also
applies to fixed labels. Raising their brightness affects bloom but
does not add the glyphs to the ray scene.

For a permanent sign, build a model once with `loader.lettering(path, text, em)`.
The arguments are a TrueType file, one UTF-8 line and the size of an em in
world units. The mesh faces +Z, centred on its advance width and line height.
Apply a material and instance the model like any other static prop. See
[Night Line](../examples/night_line.ae) for a station name shared by four signs.

The loader follows the [TrueType non-zero winding rule](https://learn.microsoft.com/en-us/typography/opentype/spec/ttch01)
and uses pair kerning. It does not shape complex scripts or substitute fonts.
Blank lines, missing glyphs and unsupported contours (including crossings
inside a tessellation band) return `null`. Check `loader.last_error()` or
use the live text pass as a fallback. Keep changing labels in the live pass
to avoid rebuilding meshes and ray acceleration structures.

It is `ae3d.worldtext` (the runs and their vertices, one quad a glyph, laid out
by `ae3d.glyphs` from the HUD's own atlas at 64 px to the em) drawn by one
quoted pair, `ae3d.shaders.lettering` (docs/aether_quote_design.md section 11),
on Vulkan and OpenGL: after the scene's transparent surfaces, in the scene
pass, depth-tested against the scene's and not written, blended by the glyph's
coverage (the atlas's distance against the outline, one pixel wide by the
field's change over a pixel, so it is sharp at any size and angle). It writes
the scene's motion vector, so the temporal pass follows it, and it goes through
what follows the scene as the scene's light does: the upscaler, depth of field,
the bloom and the tone curve. Three things follow from that:

- Text writes no depth, as the water and the glass do not, so depth of field
  blurs it by the depth under it, not its own, and the pick pass does not see it
  (text is not picked: the click lands on what is behind).
- The atlas is read at one level, as the HUD reads it: mips would make the two
  APIs' frames differ by the driver's mip filter. Far away and small, a pixel
  spans many of the atlas's texels, and a field read at one point a pixel
  finds a stroke one frame and the gap beside it the next: the label shimmered
  as the camera moved (#892). Where a pixel spans more than a texel the shader
  reads the field over the pixel's footprint on the atlas instead (`dFdx` and
  `dFdy` of the atlas place), a grid of up to 4 by 4 reads, each a pixel's
  share of the width wide, and covers the pixel by their mean, faded in from
  one texel a pixel to two. The grid is symmetric about the pixel's centre, so
  OpenGL's y running up turns it into itself and the two renderers agree.
  `test_world_text` moves the camera a fifth of a unit a frame past a label 5
  and one 9 pixels to the em and holds the coverage of every frame (read in the
  scene's light) to 2% of its mean and of the frame before: read a point a
  pixel they were 4.2% and 6.7% (the far one) and 1.9% and 3.6%, now 1.3% and
  1.5%, 0.74% and 0.76%, on both renderers, the two renderers' frames the same
  to the channel. A label sized in pixels does not shrink, and does not
  shimmer.
- With nothing asked for nothing runs: the frame is the frame it was.

What a frame pays (`benchmarks/bench_world_text`, 1280x720, 24 spheres, an
M6, labels of eight glyphs drawn over everything): 100 labels cost about 50 to
110 us of a frame's wall time and 12 to 22 us of its GPU scene pass on each
renderer, 500 labels about 250 to 330 and 60 to 160. The runs are laid out on
the CPU each frame (a label is a few hundred nanoseconds) and drawn one draw
a run, with no state changes between.

### A model cut by a plane

`core.model_set_clip(m, normal, distance, noise, noise_scale)` cuts a model
by a plane in its bind space -- a skinned model's pose before it was skinned,
any other model's own space (#545): nothing on the side the normal points to
is drawn, in the scene, in the depth the scene keeps for the occlusion, the
reflections and the water, or in any shadow, cascade or lamp. A severed limb
is the figure twice, the body cut by the plane and the loose copy by the same
plane turned round (`-normal`, `-distance`), each with its cap. The cut is
on the body, so it bends with it: a bent column cut down its middle keeps
half of itself, on both renderers to the pixel. `noise` metres of value noise
at `noise_scale` cells a metre wander the cut for a ragged edge; the same
words of GLSL run in the scene's fragment shader and the depth one, so the
edge and its shadow agree. Every vertex shader hands its fragments the vertex
before skinning (`BindPos`). A cut model draws on its own (no merged draw,
cast or lit), and on Vulkan its shadow is the map's even with ray-traced
shadows on, since a ray would meet the whole mesh. `tests/test_skinned_render`
and `tests/test_shadows` hold it on both renderers; on zombie_city's 20,000
the depth shader's cut costs nothing measurable (shadow pass 0.31 ms, as
recorded).

The plane is infinite, so on a figure it took whatever lay past it: past an
upper-arm cut, 3,803 of 6,182 vertices were not the arm (#556).
`core.model_clip_joint(m, joint)` keeps the cut to the vertices that hang off
the named joints, and `skin.skeleton_clip_limb(s, m, bone)` names a bone and
every bone below it. Each vertex shader hands its fragments the share of the
vertex's skin weight on those joints (`ClipLimb`), and the plane cuts only
where that is past one half, so the cut's edge across the body follows the
limb's own weighting. `model_set_clip_detached(m, true)` is the loose copy:
everything off the joints is gone too, so with the plane turned round only
the limb is drawn, and the two draw the body once between them. The joints go
to the shaders as three words of 32 bits (96, a skin's most). With none
named, or on a model that is not skinned, the cut is the whole model's, as it
was. `tests/test_skinned_render` cuts its column down the middle kept to the
top five bones on both renderers. It keeps 72% of the column (half without
the joints), the loose copy draws the rest within one pixel, and naming every
joint is the plain cut to the channel. `tests/test_shadows` shows that a
sphere skinned in two halves, cut the same way, still throws three quarters
of its shadow.

### Marks: an outline, and a model seen through walls (#1117, Vulkan)

Strategy and builder games outline the building hovered or the unit
picked, and show a unit's silhouette while something stands in front of it.

- `core.model_set_outline(m, rgba, width_px)` draws an outline `width_px`
  pixels wide (up to `core.OUTLINE_MOST`, 8) round the model, of `rgba`
  laid over the frame by its alpha; `model_clear_outline(m)` takes it away.
- `core.model_set_xray(m, rgba)` draws the model's silhouette in `rgba`
  where something stands in front of it; `model_clear_xray(m)`.

The marked models -- up to eight a frame, the first the renderer meets --
are drawn whole a second time, ahead of the scene pass, by the pick pass's
pipelines into a target of their own (`ae3d.vkpick`'s marks: each pixel the
model's id and its depth). Over the shown frame, after the tone curve and
FXAA, so a mark is exactly the colour given and as sharp as the screen, one
full-screen pass (`ae3d.shaders.marks`) lays them: a pixel that is not a
marked model's, with that model within its width (sixteen directions at a
third, two thirds and the whole of the width), is its outline; a marked
model's pixel deeper than the scene's resolved depth there is its x-ray. An
outline goes round the whole model, what stands in front of it included,
and an x-ray asks the frame for its depth. A frame with nothing marked draws
nothing of this, and a program that never marks a model never looks for one.
OpenGL draws no marks. `tests/test_outline.ae` measures both on Vulkan (and
on lavapipe with validation): a 3-pixel outline is 3 pixels past the card's
edge, the card's own pixels and the black away from it untouched; a card
behind a wall is yellow where the wall hides it and drawn as itself in front.

### Occluders seen through: a fade and a section (#1115)

In a top-down, isometric or third-person view, a wall or a roof between the
camera and what it looks at should thin instead of popping, and a building
can be cut at a storey to show its rooms. Both are how the camera sees the
model: its shadow, and what it hides from the lights, stay whole.

- `core.model_set_fade(m, amount)`, 0 whole to 1 gone: the model stays
  opaque and drops `amount` of its pixels by a screen-door of interleaved
  gradient noise over the screen, so it needs no sorting and hides what is
  behind it as far as it is drawn. Where the temporal pass is on, the pattern
  turns each frame by the golden ratio's fraction and the frames fold into an
  even veil; without it the pattern holds still rather than crawl. Ease the
  amount over a few frames for a fade. A pick goes through the pixels it
  drops, so a faded-out wall does not catch the pointer.
- `core.model_set_section(m, normal, distance, cap)`: nothing on the side
  `normal` points to, past `distance` from the origin, in the world, is drawn,
  and the model's inside shows through the cut as a flat cap of colour `cap`:
  its back faces, drawn while the model is cut and shaded matte as a surface
  facing the plane, so the cut reads as solid. `core.model_clear_section(m)`
  puts it back. The model's mesh should be closed for the cap to cover the cut.

Both ride the cut's block with the gore cut's plane (`Cut`), in the lit
pixel shaders (Vulkan and OpenGL, the ray-query one too) and the pick one; a
faded or sectioned model draws on its own and outside the depth prepass, as a
cut model does. The camera's depth, which the occlusion, the reflections and
the water read, is the lit pass's own, so it is cut and faded with it.
`tests/test_fade_section.ae` measures both on Vulkan: half faded, 50% of a
wall's pixels show what is behind it, every 8 by 6 block of them between 46%
and 54%; a box cut at its middle shows its green cap where its lid was, and
its sides below the plane.

### Wounds

`core.model_set_wound(m, index, centre, radii, rotation)` puts a wound on a
model (#543): an ellipsoid in its bind space, up to 32 with the splats
(`core.MAX_WOUNDS`), the way Left 4 Dead 2 cut its zombies (Vlachos, GDC
2010). Inside it the skin is drawn cut down through layers -- blood at the
rim, then fat, muscle and bone, each from the share of the wound's radius it
starts at (`model_set_wound_layer`) -- and inside `model_set_wound_core` of
the radius it is a hole, in the scene, its depth and every shadow alike; the
game fills the cavity with a wound mesh on the bone. The wounds go to the
shaders as three vec4s each (centre, radii, rotation), already 32-bit
floats: `glUniform4fv` on OpenGL, one copy into the block on Vulkan, whose
block grew to 10,384 bytes. A wounded model draws on its own and keeps the
shadow map, as a cut one does. `tests/test_skinned_render` holds the hole and
the blood on both renderers, and `tests/test_shadows` the hole a wound
through the sphere puts in its shadow.

### Splats

`core.model_set_splat(m, index, centre, radii, rotation, opacity)` is blood
on the skin (#546): an ellipsoid of the model's bind space, in the same 32
slots as the wounds, laid over whatever surface it covers in the outermost
wound layer's colour, its edge ragged by value noise, carried by the skin as
it moves. No hole and no layers: a splat is on the skin. `opacity` fades an
old one. `tests/test_skinned_render` holds it on both renderers: blood where
the splat is, nothing holed, none at opacity 0, and still there with the
column bent.

### Damage masks

A damage mask (#544) keeps a model's hits in its UV space, past the 32
wounds and splats it draws as ellipsoids: soaked blood, bruising, burning
and a spare channel. These are the four channels of a texture laid over the
model's second UV set, or its first when it has none.

- **Enabling.** `core.model_enable_damage(m, size)` bakes a position map:
  every triangle is rasterised into the mask's grid in UV space, each
  texel keeping the bind-space point its centre lies on, then grown two
  texels so a filtered read at a seam finds damage on both sides.
- **A hit.** `core.model_damage_splat(m, centre, radius, channel, amount)`
  is a pass over that map on the CPU. Each texel whose surface lies within
  the radius of a bind-space point gains damage: full to two thirds of the
  radius, thinning past it, with an edge ragged by value noise. Because it
  is written in bind space, it stays on the skin however the figure moves.
  `model_damage_fade` scales a channel (a bruise by the day), and
  `model_clear_damage` empties the mask.
- **Drawing.** The scene shader draws each channel's colour over the
  surface by its value and the channel's strength
  (`model_set_damage_colour`).
- **The second UV set.** `mesh_set_uv1`, read from glTF's TEXCOORD_1, is
  carried in the mesh's second stream, three vec4s a vertex: joints,
  weights, then the UV set, the vertex's colour (RGBA8 in one float's
  bytes) and a spare float (the alignment the compute skinning reads). The
  stream is a mesh's whether or not a skeleton poses it: a static mesh with
  a second UV set or colours draws through the pipelines that read it, its
  vertices unposed (#1125, Vulkan). A vertex without one reads (-1, -1)
  and the shader takes the first set. Give a figure whose first UVs are mirrored or
  tiled a second set: a mask over overlapping UVs puts two places in one
  texel.
- **Sending it.** OpenGL writes a changed mask with `glTexSubImage2D`.
  Vulkan copies it into its texture in the frame's command buffer, before
  the passes, behind barriers that order it after the reads of the frames
  in flight, with no wait on the device. It is bound at binding 9 of the
  scene's set.

**For a horde** (#560), `core.damage_atlas_new(page, cell)` makes one page
cut into cells, and `core.model_enable_damage_in(m, atlas)` gives a model a
cell instead of a texture of its own. The renderers write a changed cell
into its square of the page and read the page through the cell's rectangle
(`damageRect`). The read is clamped half a texel inside the cell
(`damageClamp`) so filtering never takes a neighbour's. The page is made
when its first cell is drawn and goes with the last model drawing from it.

This matters on Vulkan. A mask apiece is a texture and a descriptor set
apiece, and the renderer has 256 of each: in `tests/test_damage`, 300 damaged
figures with masks of their own show their blood on 253, and as cells of
one 2048 x 2048 page (64-texel cells, 1,024 of them) they show it on all
300, on both renderers. The first frame copies all 300 cells in; the
staging list a frame slot keeps for in-frame texture writes now grows as
needed.

There is no render target: the position map makes a hit a loop over
texels, the same texels on both renderers. On a 256 x 256 mask a hit costs
0.22 ms of CPU and the bake 0.7 ms for 512 triangles, once.

`tests/test_damage.ae` checks the following:
- **On the CPU:** a 0.5 m splat reaches 205 texels (201 for the disc),
  full at its centre and none far off; fading by half leaves 0.498, and
  clearing leaves none.
- **On screen:** 339 blood pixels where the splat was put, 682 after a
  second one, none faded, identical on both renderers.
- **The second UV set:** on a skinned grid whose first UVs mirror its left
  half onto its right, a splat on the right draws 517 blood pixels there and
  none on the left (517 there too without the second set), and the blood
  moves with the skin. The same grid with no skeleton draws 587 on the
  right and none on the left (Vulkan).
- **Validation:** none under the Khronos layer with synchronisation
  validation.

### Liquid on animated surfaces

Build `examples/atrium.ae` and run `AE3D_INK=1 AE3D_CINEMATIC=1 ./build/atrium`
for Meridian's rotating ceramic study. The pigment starts turquoise and ages
to cobalt. Press **P** to pause or **C** to switch to manual camera control.

Use `ae3d.surfaceflow` for local rain, sweat and pigment on a mesh with
non-overlapping UVs. It uses the second UV set when present. A film
occupies the model's mask slot. Binding fails if another effect owns it.
For a crowd, `surfaceflow.bind_in(film, coat, page)` allocates one cell
in a damage atlas whose cell size matches the film.

```aether
film = surfaceflow.create(64)
if !surfaceflow.bind(film, coat) {
    surfaceflow.destroy(film)
    return
}
core.model_set_porosity(coat, 0.9)
```

After animation, update the world transform and sample the current pose.
Here the last argument to `follow` is null for open sky. To model shelter,
pass a pointer to one visibility byte per texel, from 0 under cover to
255 in the open. A film replaces global rain on that model.

```aether
core.model_update_matrix(coat)
if surfaceflow.follow(film, coat, null) {
    if hit {
        surfaceflow.splash(film, contact, 0.08, surfaceflow.BLOOD, 1.0)
    }
    if surfaceflow.advance(film, dt, rain, exertion, 0.6, 0.04) {
        surfaceflow.publish(film, coat, 20.0)
    }
}
```

- Contact and radius use world coordinates in metres. Rain and exertion
  supply up to one unit per second. Rain scales with the upward component
  of each posed triangle's normal and its visibility.
- Adhesion ranges from 0 for free flow to 1 for a stationary stain. A step
  moves liquid at most one texel downhill. Split long frames into steps
  of 1/12 second or less for close views. Disconnected mesh islands cannot
  exchange liquid. Leave a gutter between unrelated chart edges.
  `follow` returns false when no texel falls inside the UV chart.
- A drying rate of 0.04 removes a unit in 25 seconds without new input.
  Runoff can pool above one unit. The last argument to `publish` sets the
  age in seconds at which the pigment reaches its darkest colour. Packing
  updates the renderer only when the displayed bytes change.
- Recreate the film when topology or UVs change. Free it with
  `surfaceflow.destroy(film)`. The model retains the last packed image
  until `core.model_disable_damage(coat)` or model destruction. Release
  the atlas after its models.

The simulation runs on the CPU. For distant figures, use
`surfaceflow.slot(frame, lane, count, budget)` for lanes 0 through
`budget - 1`. Skip negative results and accumulate elapsed time per
figure. A budget of 20 revisits each of 100 figures every five frames.
`benchmarks/bench_surface_flow.ae` measures pose sampling, simulation and
packing on 100 single-joint panels, excluding allocation, upload and drawing.

### Particles

`ae3d.particles` is an emitter (#546): blood spraying from a hit and
dripping from a wound, dust, sparks, debris. `particles.emitter(e, capacity)`
puts one in the engine -- its model and its fixed step -- and the game sets
where it is (`set_position`), the cone it throws into (`set_direction`, an
axis and a half angle), the speeds and lifetimes it picks between, gravity,
drag (the share of its speed a particle loses a second), the size at birth
and at death (the fade), the colour, and a rate a second; `burst(em, n)`
throws `n` at once. A particle lands where its step's move meets the static
world -- the physics' static colliders, by a ray along the move -- or a
ground height the game gives (`set_ground`), and `on_land(em, listener,
context)` hears where and the surface's normal there, which is where a game
puts its stain. Moved by the mean of a step's two velocities, a particle
thrown up tops out where v^2/2g says (to 0.01%). The emitter has its own
generator, seeded by the game, so the same emitter throws the same
particles on every run. Drawn as the weather's particles are: a quad turned
to the eye at every point instance, a soft disc for a texture, in the
emitter's colour. A point carries its colour in its own record of the
stream, and `model_set_instance_color` used to write it into the colour
buffer, which a point stream never reads. Every particle drew white until
#557. A blood colour (0.32, 0.02, 0.02) now draws (89, 17, 17) on both
renderers. `tests/test_particles.ae` holds the flight, the landings on a
plane and on a box, the lifetime, the rate, the cone, the seed and the
colour. `tests/test_instance_streams` checks that a point recoloured on its
own is drawn in its new colour.

What a fire needs of them (#728): `set_blend(em, mode)` draws an emitter's
particles cut to their texture's shape (`core.BLEND_OPAQUE`, the default;
the cut is the material's `cutout`, #711), mixed with what is behind them by
their alpha (`BLEND_ALPHA`: smoke) or added to it (`BLEND_ADD`: flames and
embers, which only brighten where they cross; `SRC_ALPHA, ONE` on both
renderers). `set_texture(em, path, columns, rows)` gives them a texture, as
a flipbook of frames played over each particle's life. `add_color_key(em,
t, r, g, b, a)` gives a colour and an alpha at share `t` of a life, up to
eight, blended between; `set_spin(em, low, high)` turns each particle about
the way it faces at a rate it is born with. A point carries its alpha, its
life gone and its turn in its record of the stream, twelve floats now
(`core.model_set_instance_extras`), and a model of any mesh can take a
blend (`core.model_set_blend`) or a flipbook (`core.model_set_flipbook`).
`tests/test_particles_drawn.ae` draws, on both renderers alike, a flipbook
mostly its first frame a quarter through its life and mostly its second
three quarters through, two added particles at one place 531 bright
against one's 384, and a blended one at alpha 0.5 at 243 against 384.

A blended soft particle is lit as a cloud, not as a surface (#1957): by the
sun and the lamps from any side alike, under the shadow that lies where it
is, and by the sky and the ground under it from every side: thin smoke takes the
mean of all of it, and thick smoke somewhat more of the sky's on its top and of the
ground's on its underside, which over the whole of a ball is the same light
(#2165). So in a sky the same all round white smoke, one puff or a bank of them,
is as bright as the sky, and spray under a covered one about as bright as the sky
low behind it, not the white bank it was while it took what a level surface does
(`tests/test_spray_sky.ae`). In a wet scene it holds no film of water and
mirrors nothing, and it asks for no occlusion rays. Drops, flakes and motes
that must keep their edges take the same light with
`core.model_set_airborne(m, true)`, but the sky's from above alone; the
weather's do.

![Spray behind cars in rain: before, separate white balls; now one mist no brighter than the sky low behind it](images/spray-one-mist.webp)

And by what of the sun gets through it (#1334, `ae3d.vksmoke`). Each particle
turned to the eye is a ball, as thick at a pixel as its picture covers there: the
sun has come through the rest of that ball, and through all the smoke between it
and the sun, before what is seen of it. So a cloud has a bright side and a dark
one, its near puffs stand in the shade of those before them, and the ground, the
grass and whatever else is lit under it are in its shade. Light goes on through
smoke mostly the way it came, so with the sun behind it a cloud glows at its thin
edges.

It sends on as much as it takes in (#2177): over all the ways a white puff can be
looked at it is a quarter as bright as a wall that faces the light, by as much as it
hides. Light sent on once is all there is in a haze. What is sent on again and again
needs smoke all round the place, so it goes by how thick the bank is along the
light, before the place and behind it, which the grids hold too: a bank of many thin
puffs is as bright on its lit side as the thick thing it is, 0.4 of a wall's under a
sun at 30 degrees. Lamps are sent on by the same rule through the puff's own ball
alone, so a puff in a headlight's beam has a bright side and glows against the
lamp; what other smoke stops of a lamp is in no grid. Flakes and drops, which keep
their edges (`core.model_set_soft` below 0), are lit as before.
`tests/test_smoke_energy.ae` adds it up and holds it to photons counted through
banks 0.1 to 8 deep, and `tests/test_smoke_drawn.ae` holds what is drawn to them, a
ball and a bank of 1,400 puffs. A wide flat bank with the sun high over
it is the one shape left too dark, by up to a half (#2188): nothing leaves such a
bank by its sides, and the smoke is not asked how wide it is.

What stands before a place is one read of a grid. Each frame the particles are
shared out among three grids of 64 cells a side, one in another before the eye, of
0.5, 2 and 8 m a cell, whose third axis is the way to the sun; then what each cell
stops is summed down its column. A particle stops as much as its
picture hides at that place in its flipbook, keeps all of it wherever it stands
between the cells, and is spread over no less than a cell and a half, so
the shade does not jump from cell to cell as smoke drifts. The cost goes by the
particles, not by the picture or by how deep they lie over one another.

It is there whenever there is such smoke and the key light is the sun, and costs
nothing otherwise. `engine.set_smoke_light(e, false)`, or `AE3D_SMOKE_LIGHT=0`,
turns it off. Water is in its shade as the ground is. Particles born and moved on
the device (`gpu(true)`) are in it too, read where they are drawn from: up to 16
such clouds a frame, and up to 5,120 points of each, picked evenly, where there are
more. Of the processor's own, some 4,100 stand for all of them.

What it does not do: a cloud the device moves is in no mirror's rays; a lamp is not
dimmed by the smoke before a puff; past the widest grid, 512 m a side, there is no
shade; and OpenGL lights smoke evenly.

![A plume of smoke with the sun low on the right and with the sun behind it, lit evenly on the left and by what gets through it on the right](images/smoke-light.webp)

`tests/test_smoke_light.ae` stands a ball of smoke over the ground under a sun at
45 degrees: lit evenly its two sides are 86 and 89 of 255, and by what gets
through 72 and 64; the ground in its shade goes from 108 to 62, and none beside it.
From 42 m the shade is laid in cells four times as wide and has as many square
metres of dark ground in it, 1.03 against 0.95.

It is shaded once for each block of 2 by 2 pixels (#1959), where the device
has shading rates (`VK_KHR_fragment_shading_rate`). The light, the cover the
particle's picture gives and its fade where it meets a surface are one value a
block, so a puff's own rim is in steps of a block. What stands before it is
tested and what is behind it blended at every pixel, so a pole in front of a
cloud keeps its edge. A block across an edge of a pole fades by what is behind the
pole; where a puff touches the pole itself, up to a block of the pole beside
its outline fades by that too. `core.model_set_shade_size(m, 1)`
shades a model at every pixel, 4 once for 4 by 4; `AE3D_NO_COARSE=1` turns
blocks off. 228 puffs over one another at 1920 by 1080 on an RTX 4070 Ti went
from 17.8 ms, wet and with every ray on, to 3.7, and shaded a pixel at a time
they take 11.5; the two pictures are 2 of 255 apart at the most. The path costs
an opaque pixel 2 to 6 percent of its pass too (#2060).

Many clouds one over another are drawn into a target of half the picture's size
and laid over it once (#1959, `ae3d.cloudruns`, `ae3d.shaders.cloudlay`), as
UE5's separate translucency and Unity's off-screen particles are. A puff then
costs a quarter of the pixels, and one sample in place of the picture's four.
What keeps the picture:

- **Edges.** The small target has a depth of its own, of each four pixels the
  nearest and the farthest by turns, as a chessboard, and each of the picture's
  samples takes the four small pixels about it that lie as deep as it does. A
  wire a pixel wide before a cloud stays a wire, and the cloud goes on up to it.
- **Order.** What is see-through and overlaps such clouds on the screen, a pane
  or a flame, is drawn before or after them as it was: the clouds between two of
  those are one run, at most four runs a frame. What is beside them ends none.
- **Light.** What a cloud gives and what it lets through are kept apart until
  the lay, so the picture is no lighter and no darker.
- **Motion.** A pixel has the motion of a puff that hides more than half of what
  is behind it, and else what is behind it keeps its own, as without.

By itself it is done where it pays: where the clouds of a run would fill the
picture three times over. `vulkan.renderer_set_small_clouds(r, mode)` asks for it
never (`SMALL_CLOUDS_NEVER`) or always (`SMALL_CLOUDS_ALWAYS`), and
`renderer_small_clouds_laid(r)` is how many runs the last frame laid. It is for
clouds shaded by blocks (`core.model_set_shade_size` 2 or 4, what a soft cloud
has by itself) under a camera with perspective; the pipelines are made while
frames go on, and until they are the clouds are drawn into the picture as before.

A view that is seen small, a mirror or a map, can state a coarser block for its
clouds: `engine.engine_view_set_cloud_blocks(e, view, 4)` shades them once for 4
by 4 of its pixels, whatever the models ask, and 0 goes back to theirs.

A CPU emitter moves its particles in the fixed step and writes them to its
model once a frame, after the last of them (#1962), so a frame that holds three
steps writes once, a burst thrown in a step among them. The particles are where
a write after every step leaves them, to the bit. An emitter with none alive
writes nothing. `particles.writes(em)` counts it. A storm's emitters went from
2.9 to 3.2 ms of the processor a frame to 1.2.

A mesh instance has an opacity of its own too (#1390):
`core.model_set_instance_alpha(m, i, a)`, or `model_set_instance_extras`'
alpha, which before kept an alpha for points alone. Each instance of an
alpha-blended model is drawn that much of the material's alpha, as UE5's
and Unity's instanced decals carry a per-instance fade and Unity's
Skidmarks a segment's intensity: one model for a skid mark fading along its
length, not one model a shade. It rides in the float after the instance's
colour, so the 80-byte instance record does not grow. A crowd's figures
carry their walk's phase there, so a stream with phases refuses an
opacity. The draw tells the lit shader which it has (`instance_colour` 2).
`tests/test_instance_opacity.ae`, Vulkan: five dark strips over a ground
reading 211, all about 35 with no opacity set; given 0.2 to 1.0 they read
200, 185, 161, 119 and 36, the last as dark as before.

Or an opacity at each end (#2087): `core.model_set_instance_alpha_ends(m, i,
first, last)`, `first` where the instance's picture has V 0 and `last` where
it has V 1, evenly between. Pieces laid end to end, each beginning with the
opacity the one before it ended with, show no joint. It is sent in the same
float, so the record does not grow and nothing else is bound; one stream may
hold copies of both kinds.

`ae3d.groundmarks` is made of it: what a thing pressed on the ground leaves
as it goes, a sliding tyre's rubber, a dragged crate's scrape, a sledge's
runners.

```aether,fragment
m = groundmarks.marks_new(e, 4096, "")        // at most 4096 pieces, the oldest laid over
left = groundmarks.line(m, 0.24)              // a line 24 cm across
groundmarks.press(left, at, normal, dark)     // each step it touches, 0 to 1
groundmarks.lift(left)                        // it goes out to nothing
```

![Two tyres' marks through the same slides: on the left a quad a step, each one opacity, cut square at its ends; on the right the same in ae3d.groundmarks, coming in and going out](images/ground-marks.jpg)

Its points lie every 0.3 m of the way, not one a step, so the same slide
leaves the same mark at any frame rate, and a mark comes in from nothing and
goes out to nothing. The pieces are flat and straight; where a line bends,
two of them meet at an angle, 4 mm open at the outer edge of a 24 cm line on
a bend of 9 m radius.

The engine's fire (#738). `set_fire(em, kelvin)` makes each particle a
flame simulated by `ae3d.flames`: a small 2D fluid (Stam's stable fluids,
with vorticity confinement, Fedkiw et al.) run once at load, a puff of hot
gas fed at the grid's foot and let go, baked into a 4 by 4 flipbook of
64 by 128 frames in about 25 ms. A frame's red is the flame's heat; the
shader glows it as a black body at that share of `kelvin`, as bright as
the fourth power of it (`core.model_set_fire`), so a flame's core is
yellow-white and its rags red, and colour keys' red cools it over a life.
Its frames blend into each other rather than stepping, its quads are twice
as tall as wide and stand on their point (`core.model_set_billboard_lift`).
`set_smoke(em)` plays a puff on its own (`flames.bake_puff(name, seed)`: 16
square frames, dense as it is born, soft all round, thinned to nothing by the
last), as wide to the eye as three quarters of its frame, so the size a particle is
given is about the size it is seen at (#2164), one of four in turn (`flames.bake_puffs`, `particles.set_books`) so the
same lump does not stand again and again along a trail (#1949), and a soft,
blended surface is lit as a cloud: the same with the sun
behind it as in front (#1554). `set_trail(em, true)` spreads a step's births
along the way the emitter went in it, so smoke off a car at 60 m/s is a trail,
not a bead a metre (CPU emitters only). It holds however the emitter is moved:
placed once a frame, from where its object is drawn, the frame's fixed steps
share its way out between them. `set_area(em, radius)` births
particles over a disc (a fire across its logs), `set_stretch(em, seconds)`
draws them along their flight as it shows on screen (sparks), `set_glow(em,
brightness)` makes them glow, and `set_light(em, kelvin, power, range,
lift)` gives the fire a point light of the black body's colour flickering
about its power on the emitter's own clock. A blended emitter keeps its
texture's soft rim: `set_blend` cuts only opaque particles. `set_soft(em,
metres)` fades blended particles out near what the scene drew behind them,
from the scene's depth, by the gap along the view or three times the gap
straight out from the surface behind, whichever is less, so a low camera sees no
line where a puff meets the road (fire's and smoke's are soft by default). A thing
too thin for its slope to be told, a wire or a wing's edge a pixel or two wide, is
taken to face the eye: a puff before it fades by the gap along the view alone. So
does one whose nearest place on the surface behind is past that surface's end, as
the picture shows it (a tyre's side seen along itself). `set_haze(em, radius, height, strength)` keeps a column of hot air over
the emitter that ripples what stands behind it (thirty-two a scene on Vulkan,
[Hot air](#hot-air-1897-vulkan); four on OpenGL, which ripples whatever the
column covers on the screen, nearer things too).
`set_heat(em, kelvin)` glows sparks the same way without the flame's
flipbook: each a black body at its colour's red share of `kelvin`, so a
spark rises yellow-white and dies a dull red as it fades. And a mesh can
burn: `core.model_set_embers(m, kelvin, cover, glow)` keeps it lit as it
is and adds the light of its char -- blocks some 5 cm across, from the
world position, with thin cracks between them; `cover` of them alight,
gathered in hot spots by a broader noise, their cracks bright and their
skin glowing dimly, each breathing on its own clock; elsewhere a crack is
barely warm. Charred logs, a bed of coals. A charred wall up close glows
red-hot over none of itself with none alight, 0.30 with half and 0.57 with
all, red over blue 12 (`tests/test_tile_breakup.ae`, both renderers).
`examples/campfire.ae` is all of it. `tests/test_flames.ae`: the same seed
bakes the same flames to the byte, the heat's middle climbs from 12 cells
to 31 by the eighth frame and the last frame gives off 0.005% of the
brightest's light. `tests/test_particles_drawn.ae`: a flame at full heat
draws (250, 232) red and green, cooled to 0.6 (193, 63), on both renderers.

### A surface's own light

A lit window, a lamp's pane, a sign: a surface that gives light to the eye
whatever lights it.
- `core.model_set_emissive(m, r, g, b, strength)` sets its colour, linear,
  times its strength. A night window wants several.
- `core.model_set_emissive_map(m, path)` sets where: the map's colour times
  the emissive, so one mesh can have lit panes in a dark wall.

The light is added after the surface's own shading and before the fog, as
the embers' is, and the bloom picks it up from there. Both renderers carry
it: Vulkan's draw set has the map at binding 11, OpenGL's on unit 5.

glTF materials bring theirs: `emissiveFactor` (black when absent),
times `KHR_materials_emissive_strength`, times `emissiveTexture`. The scene
file keeps a material's `emissive` and `emissive_path` when it has them, and
the scene DSL writes `emissive(r, g, b, strength)` and `emissive_map(path)`.

`tests/test_emissive.ae` holds it on both renderers, in the dark:
- a plain surface reads black;
- an emissive orange reads 225 195 0;
- a half-white map glows only on its white half;
- OpenGL and Vulkan agree to 1 of 255.

### A glTF's pictures scaled, turned and moved (#2159)

`gltf.load` takes `KHR_texture_transform` into the mesh's UVs, so bark that
asks for a tenth of its picture shows a tenth of it, at no cost when drawn and
at every level of detail. So does a material laid by the file's second UV set.
All of a material's pictures are drawn by one set: where a file lays them apart,
its colour's is taken and `gltf.warning` names the material. It names every
extension the file uses that the loader does not read, too.

### A surface's roughness, metallic and occlusion maps (#1113, Vulkan)

Wet mud beside dry grass, polished metal beside its rust: one material whose
roughness and metallic vary across it.
- `core.model_set_roughness_map(m, path)` (`material_set_roughness_path`)
  reads roughness from the map's G and metallic from its B, times the
  material's roughness and metallic (`model_set_pbr`), as glTF's
  `metallicRoughnessTexture` is;
- `core.model_set_occlusion_map(m, path, strength)`
  (`material_set_occlusion_path`) reads baked ambient occlusion from its R,
  which darkens the sky's light on the surface by `strength` (0 none, 1 all
  of it) and leaves the lights', as glTF's `occlusionTexture` is.

Both are data, read linear, and drawn as one texture in glTF's ORM layout
(occlusion R, roughness G, metallic B) at binding 12 of Vulkan's draw set:
an image named for both (glTF's ORM files) is that texture as it is, and
two different images are packed into one at load, at the larger's size. A
material without them binds the default texture there and reads neither.
One binding, not two, keeps the ray-query lit shader within the sixteen
samplers a Metal stage takes, and a pixel reads one texel for the three.
The scene file keeps `roughness_path`, `occlusion_path` and
`occlusion_strength`. `tests/test_surface_maps.ae` holds a map's G of 1 to
the factor's roughness and its G of 0.1 to a smooth surface, its B to metal,
and an occlusion map's R of 0 to a darker sky light, none at strength 0.

A map made in memory is a map like any other: a program composing one at
load (a livery's wear, rubber on a racing line) registers its RGBA under a
name (`picture.register_rgba(name, rgba, w, h)`) and gives that name as the
path.

### Clear coat (#1232)

Car paint, varnished wood, a lacquered floor: a smooth dielectric layer
over a surface that may be rough. `core.model_set_clearcoat(m, amount,
roughness)` (`material_set_clearcoat`) lays one, `amount` 0 (none) to 1, at
its own roughness, as glTF's `KHR_materials_clearcoat` does (its
`clearcoatFactor` and `clearcoatRoughnessFactor` are read by the glTF
loader). The coat is one lobe for the sun, the lamps and the sky's light:
- it reflects as a dielectric of reflectance 0.04 (index 1.5), GGX at its
  roughness, off its own face: the geometry's normal, smooth over whatever
  a normal map does to the surface under it;
- the surface under it has what the coat lets through: its diffuse,
  specular and sheen are scaled by one less the coat's Fresnel.

The roughness map's alpha is the coat's amount texel by texel, as glTF's
`clearcoatTexture` is: opaque for the whole coat, lower where grime, soot
or a hand has worn it and the surface under it shows (a dark paint's
smudges read as gloss, not colour). An image with no alpha is opaque. The
coat's amount and roughness are two floats of the draw block; it adds no
binding. The model's shading preset's clear coat (`rendering.Config`) is
drawn by the same lobe where the material has none. The scene file keeps
`clearcoat` and `clearcoat_roughness`. `tests/test_clearcoat.ae` holds a
smooth coat over a rough surface to a sharp highlight nearly three times
the bare surface's peak, a rough coat to a dimmer one, and the map's alpha
to the coat whole (opaque) and gone (clear).

### What a surface reflects along itself (#1829, Vulkan)

Every real surface reflects nearly all of the light that skims it, however
little it reflects head on, so a black, matte-looking surface still shows a
bright edge. Where a material must not (glTF's `KHR_materials_specular` with a
`specularFactor` under 1, cloth or soot drawn with no sheen),
`core.model_set_grazing_loss(m, loss)` (`material_set_grazing_loss`) takes that
share away: 0, unless set, keeps all of it, 1 leaves none. With
`core.model_set_specular(m, 0, 0, 0)` and a loss of 1 a surface has no
highlight and no reflection at any angle. Metals are not changed by it, nor is
the film of water on a wet surface.

`core.model_set_specular_maps(m, share, colour)` (`material_set_specular_paths`)
gives both by texel, as glTF's two textures do: the alpha of the picture at
`share` times what the surface reflects at every angle, and the colour of the
one at `colour` (sRGB) times what it reflects head on. Dust on lacquer, dry
patches in a varnish and cloth beside leather then need one material. Either
may be `""`, and one path given twice is one picture holding both. They are a
layer of the array the anisotropy's picture is in, so they take no texture
slot, and a material without them does no lookup; one with ground layers does
not read them.

A surface seen in a ray reflection reflects the sun and the lamps by the same
specular and loss (#1848, `tests/test_ray_reflections.ae`), so what is black
looked at is black in a mirror. Its specular is read there as grey, the mean of
its three colours, and its two pictures are not read. The scene
file keeps `grazing_loss`, `specular_path` and `specular_colour_path`
(`tests/test_porosity.ae`).

### What a ray reflection reads of a surface's pictures (#2043, Vulkan)

A ray that meets a surface reads its base colour map and its emissive map at the
place it meets, so a room whose light is baked into emissive maps is in a mirror
as it is looked at. It reads them from a small picture of each, at most 64 texels
on its longer side, with its smaller levels: the level is the one whose texel is
nearest the ray's width there, so tiles finer than a pixel of the mirror are
their mean and not a grain. Close before a mirror the image is softer than the
surface: over a wall 6 m wide with one picture across it a texel is 9 cm.

A picture is made with its texture where the device traces rays, 21.9 KB for a
square one, and goes to the card once a mirrored model wears it. A triangle of
such a model takes 16 bytes more. These are still their mean colour, one for the
whole surface: ground layers, triplanar and broken up tiles, a texture that is
painted on while the game runs, and a model's materials past the 63rd.
`tests/test_mirror_pictures.ae` holds the image of a gradient to within 5
percent of the wall itself, and `benchmarks/bench_mirror_room.ae` measures a
room with a mirror.

![A room with baked light and its image in the mirror on the far wall](images/mirror-room.png)

### Anisotropy: brushed metal and woven fibre (#1675, Vulkan)

Metal that has been turned or brushed, and a fibre lying in a weave, draw a
highlight out across their grain: the rim of a wheel shows two bright
wedges, a carbon twill flashes one set of tows and then the other as the
eye moves round it. `core.model_set_anisotropy(m, strength, rotation)`
(`material_set_anisotropy`) sets it as glTF's `KHR_materials_anisotropy`
does:
- `strength`, 0 (none) to 1: along the drawn-out way the lobe's width goes
  from the roughness's own toward a fully rough surface's by the
  strength's square; across it, it stays the roughness's own;
- `rotation`: which way it is drawn out, radians counter-clockwise from U
  toward V. That is across the scratches, not along them: a tow running
  along U takes a quarter turn;
- `core.model_set_anisotropy_map(m, path)` (`material_set_anisotropy_path`)
  gives both by texel, as `anisotropyTexture`: the way in red and green (0
  to 255 for -1 to 1 along U and V), the strength in blue, each turned and
  scaled by the material's own. One picture holds a weave's warp and weft.

The sun, the lamps, the sky, the probes and the ray reflections are all
drawn out: the last three are read about a normal bent toward the eye's
side of the grain. A clear coat over it keeps its own round highlight.

The picture is kept as the cosine and sine of twice each angle, times the
strength. Drawn out one way and the opposite way is the same highlight, so
texels that differ by half a turn agree in a mip instead of cancelling, and
a warp and a weft too far off to tell apart average to a round highlight
instead of one along the diagonal. It is bound where a ground's layers are,
so it adds no sampler, and a material with ground layers does not read it.

The glTF loader reads the extension's strength, rotation and texture, and
the scene file keeps `anisotropy`, `anisotropy_rotation` and
`anisotropy_path`. `core.material_set_brush` is the earlier control, along
U or V alone and to a ratio of 7; it draws what it did where the anisotropy
is 0, and its reflections of the sky, probes and rays are now drawn out
too. `tests/test_grain.ae` measures the highlight's reach along U, V
and both diagonals.

### Diffuse transmission: leaves and cloth lit from behind (#1373, Vulkan)

A leaf, a sheet of paper, a lampshade or a thin curtain lets part of the
light on its back through, in its own colour: a pine against a low sun
glows green at its edges instead of reading as a black cutout.
`core.model_set_diffuse_transmission(m, share, r, g, b)`
(`material_set_diffuse_transmission`) sets the share of the diffuse let
through (0 none, 1 all) and its tint, as glTF's
`KHR_materials_diffuse_transmission` does. The glTF loader reads its
`diffuseTransmissionFactor` and `diffuseTransmissionColorFactor`; the
extension's two textures are not read yet (#1380).

The surface is thin-walled, as the extension has it: a card drawn on both
faces (`model_set_double_sided`), not a closed solid, whose own back would
shadow its front.
- The light on its face keeps one less the share. Lit on its face, a leaf
  letting half through reads as a plain leaf of half its albedo, as the
  extension splits the diffuse between the faces. This is the
  extension's physics, not a loss: what leaves the front is what came
  through from the back.
- The light on its back comes through as the diffuse's albedo times the
  tint times the share, by the light's cosine on the back face. It is
  shadowed from the back: the sun's cascades, the key lamp's map and, on
  the ray-query path, a traced shadow, each read off the surface's other
  side.
- The sky's light and the probes' are mixed the same way, their irradiance
  about the back's normal by the share.

The share and the tint are one vec4 of the draw block; nothing is read
for a surface with no share. The scene file keeps `diffuse_transmission`
and `transmission_colour`. The scene-wide `transmission` of a shading
preset (`rendering.Config`) is a separate, older effect and is left as
it is. `tests/test_diffuse_transmission.ae` holds a leaf card against a
sun 15 degrees up behind it to glowing in its own green (122 against
the plain leaf's 36), a wall between the sun and the leaf to taking that
away, and the leaf lit on its face to the plain leaf of half its albedo
(156 against 156).

### Vertex colour (#1126, Vulkan)

A terrain's tint, a foliage card's darkening at its base, a prop's painted
grime: a colour per vertex, multiplying the material's (and an instance's).
`core.mesh_set_color(mesh, i, r, g, b, a)` sets one, `mesh_has_colors` and
`mesh_color` read them back; glTF's `COLOR_0` (VEC3 or VEC4, floats or
normalized bytes or shorts) is read into it. The colour is four bytes in the
mesh's second stream, beside the second UV set, so a skinned figure keeps
its colours and a static mesh with colours draws as one with a second UV
set does. Decimation averages it where vertices merge. A mesh without
colours reads white and pays nothing: the draw's `vertex_colour` flag is off
and its pipeline reads no stream. `tests/test_vertex_colour.ae` holds a
square's red and blue vertices to red and blue on screen, static and
skinned, and the square without them to one even grey.

### Ground layers: up to four surfaces in one (#1114, Vulkan)

Terrain made of grass, mud, sand and rock with soft borders between them,
in one mesh and one draw:
- `core.model_set_layer(m, k, albedo, normal, scale, roughness)`
  (`material_set_layer`) sets layer `k` (0 to 3): its colour map, whose
  alpha is the layer's height (opaque for none), its normal map ("" for a
  level one), how many times it repeats a UV unit (or, for a triplanar
  material, the metres of a repeat) and its roughness factor. A material
  with layers draws them in place of its texture and normal map.
- `core.model_set_layer_roughness(m, k, roughness)` and
  `core.model_set_layer_scale(m, k, scale)` (`material_set_...`) change a
  layer's number while the game runs, for the next draw and with no map read
  again: a road that gets wet, smoother along the strips the water lies on.
- `core.model_set_layer_soaks(m, k, on)` says that the rain goes into layer `k`
  with no splash (*Splashes*), or that it does not, whatever its model does.
- `core.mesh_set_splat(mesh, i, w0, w1, w2, w3)` gives a vertex its
  weights of the four, taken over their sum. They ride in the mesh's
  second stream as four bytes, beside the second UV set and the colour; a
  vertex with none is all layer 0, and decimation averages them.
- `core.model_set_layer_blend(m, depth)` blends by height: each layer's
  height is added to its weight and only the layers within `depth` of the
  highest are kept, each by its weight. At a border the higher texture
  shows through first, so the line follows it (grass over sand) instead of
  fading straight across. 0 blends by the weights alone; 0.15 is the
  default.
- The material's triplanar mapping and hex tile-breakup (#737) apply to
  every layer, and its variation and detail to the result.

The layers are one sRGB array texture at binding 14 of the draw set: the
colours in layers 0 to 3 and the normal maps in 4 to 7, each layer at the
largest layer's size (smaller ones resampled to it, wrapping as they
repeat). The normal maps are encoded for the sRGB read
(`picture.encode_for_srgb`: each byte becomes the sRGB byte that reads
back nearest it, within about a byte), so the sampler hands back what the
file held; one array in place of two keeps the scene's pixel shader within
the 16 samplers a stage of a Metal device takes. Two materials naming the
same layers share the array. The pixel shader
reads a layer only where the weights give it any, at the gradients of the
quad's UV (`texture_layer_grad`): a two-layer border costs two layers'
reads, not four. `tests/test_ground_layers.ae` covers:
- the layers drawn where their weights put them;
- a border that mixes with no blend depth and follows a checkered height
  with one (93% of the border's pixels one layer or the other, against
  none);
- a layer's normal map turning only its own surface;
- triplanar layers read by position (a checker along a border on a mesh
  with no UVs);
- hex tiling.

A scene file keeps a material's layers and blend depth, and the mesh file
of a generated mesh (a terrain) keeps its second UV, colours and layer
weights, so a saved ground comes back painted.

### Topcoat: a second surface by a mask written at run time (#1898, Vulkan)

A tyre whose tread wears off, mud up a car's sills, dust on a statue, snow
on a roof, a floor scuffed where feet go: `ae3d.topcoat` lays up to three
surfaces over a model's own, each as much as a small mask says at each place,
the model says all over and the instance says for itself.

```
topcoat.enable(m, 256)                               // a mask 256 texels a side
topcoat.surface(m, 1, "mud.png", "mud_n.png", 4.0, 0.9, 0.0)
topcoat.box(m, 1, 0.0, 0.3, 1.0, 0.6, 0.002)         // a band round it, a little more
topcoat.stroke(m, 1, 0.2, 0.4, 0.5, 0.4, 0.02, 1.0)  // a line in its UVs
topcoat.ball(m, 1, hit, 0.15, 1.0)                   // where it was hit, in the mesh's space
topcoat.share(m, 1, 0.4)                             // all over, no texel written
```

- `surface(m, k, albedo, normal, scale, roughness, metal)` is surface `k`
  (1 to 3): its colour with its height in alpha, its normal map, its
  repeats a UV unit, its roughness and how much of a metal it is.
  `colour(m, k, r, g, b, roughness, metal)` is one with no picture. It does
  not take the model's tint, and hides its clear coat and its detail as it
  hides the rest.
- Surfaces meet by their heights as a ground's layers do
  (`core.model_set_layer_blend`; `0` fades each straight over the other). A
  picture with no alpha is level, at half height, and so is the model until
  `base(m, heights, scale)` names a picture of its heights: mud then fills
  the low of a tread first.
- `stroke`, `box` and `ball` add to the mask or, below zero, take from it;
  what they add is rounded so that a thousandth a frame adds up. `fade`
  keeps a part of a surface, `clear` takes them all off, `at` reads one.
- The mask lies over the model's second UV set, or its first where it has
  none, and holds a skinned model's skin, not the place it is in. Instances
  share one mask; `share_instance` gives each its own share of surface 1.
- A frame's writes are sent once, however many, and only the texels they
  span. `enable_in(m, page)` keeps many models' masks in one texture
  (`core.damage_atlas_new`).
- A model has one mask, this or its damage, and its material may not be a
  ground's (`enable` is then false). OpenGL draws it bare, and a scene file
  does not keep it.

![A muddy tyre, a worn one and a new one before a car with mud up its side](images/topcoat.png)

What it costs, the opaque pass in ms (the least of three runs of 350
frames; runs differ by up to 0.25 at 2560x1440, by less than 0.1 at
1920x1080):

| RTX 4070 Ti | 1920x1080 | 2560x1440 |
|---|---|---|
| a wall over the whole picture, bare | 0.67 | 1.16 |
| with a mask and nothing on it | 0.69 | 1.20 |
| half under one surface | 0.89 | 1.54 |
| the same picture as a ground of two layers | 0.75 | 1.29 |
| 24 cars, 168 parts, bare | 0.88 | 1.44 |
| a mask each, nothing on them | 0.91 | 1.48 |
| all muddy | 0.94 | 1.53 |
| 1000 instanced tyres, bare | 3.10 | 4.03 |
| each with its own share of a surface | 3.98 | 5.12 |

A coated pixel reads the mask, the surface's two pictures and the base's
heights on top of what the model reads itself, which a ground's does not. A
part with a mask is drawn on its own, about 2 us of the CPU each (0.35 to
0.67 ms for the 168), and a stroke costs about 15 ns a texel it covers. A
model without a mask pays one test of a number in the shader: a scene of the
race track example is 0.496 ms before and 0.504 with it.

`tests/test_topcoat.ae` covers all of it: a mask of nothing is the model
without one to the byte, and a stroke changes only the pixels its texels
cover.

### Decals: pictures laid on whatever lies under them (#1116, Vulkan)

Dirt round a building's foot, a worn path, scorch after a fire, rubber on
a racing line. A decal is a box in the world (`ae3d.decals`):

- `decals.decal_new(colour, normal, position, rotation, size)` makes one:
  its colour picture (the alpha its coverage), a normal map in the box's
  frame or "", its box's centre, turn and whole size. The picture is
  projected down the box's y axis onto every opaque surface inside it, so
  a decal follows a slope, a kerb or a step where a flat mesh laid on the
  ground floats over a dip and cuts into a rise.
- `set_place`, `set_opacity`, `set_roughness` (the roughness it lays where
  it covers, below 0 to keep the surface's) and `set_angle_fade(start,
  end)`: the decal is whole on surfaces turned up to `start` degrees from
  its up and gone past `end` (60 to 80 by default), so a decal laid on a
  floor does not smear down the sides of a step. It also fades over the
  last tenth of its box's depth.
- `set_blend(d, mode)`: `BLEND_COVER` (the default) lays the picture
  over the surface, its alpha the share, as paint or a sticker;
  `BLEND_MULTIPLY` darkens the surface's own colour by it,
  `surface * mix(1, picture, alpha)`, as a stain, wet earth, oil or tyre
  rubber, so the grain and stripes under it still show and a white
  picture changes nothing (#1454).
- `engine.add_decal(e, d)` lays it, over the decals added before it;
  `engine.remove_decal` takes it off. The decal stays the caller's, and a
  change to it through its setters (`set_place`, `set_opacity`,
  `set_angle_fade`, `set_roughness`, `set_blend`) shows from the next
  frame. A decal's record is written when it is added or one of its
  setters changes it, its pictures found by name once: a still decal
  costs a frame nothing to pack (#1641).

Decals are clustered as id's Doom (2016) has them, not drawn as geometry:
each frame every decal is listed in the cells of the view its box's
sphere reaches, on the same cells as the lamps' (a second `LightGrid` over
the same camera, `lightgrid.build_records`), and the scene's pixel shader
walks its cell's decals before it lights the pixel (`lay_decals`). A
decal's colour, normal and roughness become the surface's, so it is lit,
shadowed, fogged and reflected as the surface is, with no second pass, no
sorting and no depth fighting. Its records (five vec4s each: centre and
radius, then each axis over its half size with its layers, opacity, the
fade's cosines, roughness and blend) and its cells' lists ride in the lamps'
storage buffers after the lamps' own (`decalBase`, `decalWords`), so
decals bind nothing more than their pictures: one sRGB array at binding 9
of the camera set, a layer a picture however many decals use it, normal
maps encoded for it as the ground's layers are. The array is made again
only when a picture is added.

`tests/test_decals.ae` covers:
- the set: pictures shared by path, normal maps flagged, the records as
  the shader reads them; a still decal's record not written again, one
  its setters changed written, one moved into another set taking that
  set's layers (#1641);
- a decal colouring the surface inside its box and leaving what is outside
  as it was;
- half opacity between the surface and the picture;
- a multiplied stain darkening the surface toward its colour, darker
  than the same picture covering, and a white stain changing little;
- a later decal over an earlier one;
- the angle fade (turned 50 degrees it lays its picture, 85 none);
- a normal map turning the surface toward the sun;
- the frame as it was once every decal is taken off.

### Parallax occlusion: a height in the surface (#1264, Vulkan)

Paving stones, a cobbled street, asphalt's grains, a brick wall's mortar:
a surface's height drawn by moving where each pixel reads its maps, with no
more geometry. This is UE5's ParallaxOcclusionMapping node and HDRP Lit's
pixel displacement.
- `core.material_set_height_path(m, path)` names a height map: white is
  the top, black the bottom, and its R is read. It is packed into the
  surface texture's A beside the ORM maps above, so it takes no sampler of
  its own; there it takes the place of the roughness map's alpha, so a
  surface with a height has its clear coat whole. A ground with layers needs none: each layer's colour's alpha is
  already its height, weighted as the vertex weights the layers.
- `core.material_set_parallax(m, amplitude, reference, steps_least,
  steps_most, fade_start, fade_end)` turns it on:
  - `amplitude`: the height's depth in metres;
  - `reference`: where the mesh's own surface sits in it, 1 by default (the
    top, the height carved in, so nothing rises past the silhouette);
  - `steps_least` and `steps_most`: the march's steps face on and at a
    grazing angle;
  - `fade_start` and `fade_end`: the distances over which it fades out to
    plain mapping (30 to 40 m by default). Beyond `fade_end` nothing is
    marched.
- `core.material_set_parallax_shadow(m, steps)` adds the height's own
  shadow from the key light, a short march from the hit toward the sun
  (0 none).

The pixel shader walks the eye's ray down from the top of the height in
steps, then refines the crossing by the secant between the last two. The
ray's slope comes from the UV's own gradients in the world, so the
amplitude is in metres whatever the UV's stretch. The heights are read at
the mesh UV's footprint (`textureGrad`), so a grazing march reads the mip a
plain lookup would and does not shimmer. The normal map's frame stays the
mesh's own.

It is not drawn on a triplanar surface, or on layers with their tiles
broken up: their lookups are not the mesh's UV.

The fade band wants to be wider than 1.5 times the shift it fades (the
amplitude times the tangent of the eye's angle off the normal at
`fade_start`). If it is narrower, the faded UV folds back and an edge shows
twice. The defaults keep 2 cm of asphalt clear of that seen from 0.8 m up.

The scene file keeps `height_path` and the `parallax_*` fields.

`tests/test_parallax.ae` checks:
- a height of 0 under a reference of 1, 0.3 m deep, puts a colour edge on
  the row where the same square lowered 0.3 m puts it, within a pixel, at 60
  and 80 degrees (measured: within 0.001 of a row), on a plain material and
  on a layered ground;
- the fade's middle lands part way, and past its end the march is off;
- with its shadow, a ridge's lee side is darker under a low sun.

`benchmarks/bench_parallax.ae` (1920x1080, 4x MSAA, RTX 4070 Ti, a 2 km road
of 2 cm grains), the GPU opaque stage:

| View | Parallax | And its shadow |
|---|---|---|
| A cockpit 0.8 m up | +0.29 ms (0.24 to 0.53) | +0.42 ms |
| Looking down from 1.7 m | +0.08 ms | +0.14 ms |

### Cutouts: glTF's alphaMode, and their shadows

A glTF material's `alphaMode` says how its base colour's alpha is read
(#1185):

- `OPAQUE` (the default) ignores it: a `baseColorFactor` alpha under 1 on an
  opaque material neither blends nor cuts, as the spec says;
- `MASK` is the engine's cutout (`model_set_cutout`) at `alphaCutoff`, 0.5
  when absent. The spec compares the texture's alpha times the factor's, the
  shader the texture's alone, so the cutoff is divided by the factor's alpha:
  the same texels are cut;
- `BLEND` blends (`BLEND_ALPHA`), at the factor's alpha.

A cutout's holes are holes in its shadow: the shadow pass's pixel shader
(`lit_depth_pixel`) reads the colour's alpha at the surface's uv against the
material's threshold, as the lit pass does, in the sun's cascades and every
lamp's faces, on both renderers. A model whose material groups differ (a
leaf card on the trunk it hangs on) casts group by group, each with its own
colour and threshold, and casts on its own. Casters of one material that
share a mesh and are cut by the same texture at the same threshold -- a
wood of one tree's separate copies -- merge into one shadow draw, as opaque
casters of one mesh do, that colour bound for it: six copies of a cut card
cast in the draws one does, their shadow half the whole card's
(`tests/test_alpha_mask.ae`, both renderers). A caster drawn through a depth
proxy casts the proxy's whole shape, since the proxy's uvs are not the
surface's.

A cutout goes through an alpha-tested depth prepass on both renderers: its
depth is drawn first by the casters' pixel shader, which drops the clear
texels, so only what the leaf covers writes depth; its lit draw then tests
against that depth without writing it, and each pixel of a wood of
overlapping leaf cards is lit once, by the card that shows. On Vulkan it is
the opaque prepass's own (`vkframe.set_prepass_cutout`, two more pipelines
with the depth pixel shader); OpenGL, which has no opaque prepass, draws its
cutouts' depth through the shadow program before the opaque draws
(`prepass_cutouts`), a merged batch of them in one instanced draw as its
lit draw is one. The lit draw still drops a hole's texels at the top of
its shader: the prepass's depth is a step farther than the surface's, so
what is behind a hole passes the test there. Left out, on both: a cut,
wounded or damaged model, a skinned or crowd figure, and points.

`doubleSided` (false when absent) is the material's `double_sided`
(`model_set_double_sided`): both faces drawn whatever the scene's face
culling, in the lit pass and the prepass, so a two-sided leaf card does not
need culling off for the whole scene. `core.material_culled(material)` is
what both renderers cull by.

`tests/test_alpha_mask.ae` holds the loader to the four modes and
doubleSided and, on both renderers: a card whose texture is half
transparent to half the shadow of the same card uncut (2814 of 5502 pixels
on each, an M1 Pro); a cut card showing its kept half; a card behind it
showing through its holes whole; on Vulkan the same frame with the prepass
on and off; and, seen from behind with culling on, a double-sided card
drawn and a one-sided one culled.

`benchmarks/bench_cutout.ae` is a wood of 400 trees, each a 156-triangle
branch mesh and 900 crossed leaf cards (1800 triangles), at 2560x1440 from
45 degrees above, under a sun with shadows; the GPU's own pass times, median
of 60 frames, M1 Pro, Vulkan:

| | Vulkan scene pass | Vulkan shadows |
|---|---|---|
| leaves opaque | 22.4 ms | 11.6 ms |
| leaves cut out, before (no cutout prepass) | 117.3 ms | 9.0 ms |
| leaves cut out, after | 30.9 ms | 9.1 ms |
| after, again on main as of 2026-12-02: leaves opaque | 15.0 ms | 4.4 ms |
| after, again: leaves cut out | 25.0 ms | 5.0 ms |

The bench measures Vulkan alone (#1129), and skips on a software
rasteriser, whose timings describe nothing.

### Weather that changes (#1933)

```aether
weather.turn(w, weather.OVERCAST, 1.0, 120.0)   // clouds over in two minutes
weather.turn(w, weather.RAIN, 0.3, 60.0)        // then a light rain comes
weather.turn(w, weather.STORM, 1.0, 90.0)       // and grows into a storm
weather.turn(w, weather.CLEAR, 0.0, 60.0)       // the scene's own sky back
```

![A turn to hard rain in fifteen seconds: a second in, half way, and there](images/weather-turns.png)

`weather_turn` goes from whatever the weather is now, a turn under way
included, to a kind and an intensity over so many seconds: the clouds, the
overcast, the fog, the sun and the rain ease from one to the other, and drops
come and go one by one, spread through the box, with none of the others moved.
Rain grows into a storm with its own drops; between rain, snow and dust, the
one has stopped before the other begins. Under a quarter of its intensity a
weather fades, to nothing at 0, so a program that has its own curve may call
`weather_set(w, RAIN, x)` every frame instead. `weather_kind` and
`weather_intensity` say where the turn is, `weather_presence` how much weather
there is (the wind's sound follows it), `weather_turning` whether one is under
way.

In a minute from clear to hard rain and back the sun changes by 0.04 % of
itself a frame at the most, the overcast by 0.0003 and the drops by 42 of
100,000 (`tests/test_weather.ae`).

The target may move. A new one is turned to from the pace things have, so a
program that asks for a little more or less rain every frame has a weather that
follows it with no jump, two thirds of the seconds given behind it:

```aether
weather.turn(w, weather.RAIN, forecast(hour), 3.0)    // every frame
```

Nothing is allocated, scattered or made again: only the drops that are new are
placed. `weather_set` with a curve of the program's own costs as little, and so
do `engine.set_clouds`, `engine.set_sky_overcast` and `engine.set_wetness` for a
program that keeps its own sky (`weather_set_look(w, false)`). The sky's light
is a march of the clouds all round, so it is taken again when the sky has moved
by a 256th, a level of what is shown, and once it has stopped, not in each frame
that moves it (`ae3d.skylight`, `tests/test_clouds.ae`).

The ground follows at its own pace in a turn: it holds 0.8 mm of water, fills
by the rate it rains, loses what runs off, and dries by 0.3 mm an hour once
the rain has stopped. Hard rain covers it in some three minutes and it is wet
for most of an hour after. `weather_set_ground(w, dries, times)` sets how fast
it dries and how many times faster than life all of it goes;
`weather_ground_film(w)` is the share under water now. `weather_set` puts the
ground where that rain leaves it in the long run, at once.

`weather_set_look(w, false)` keeps only what falls: the clouds, the overcast,
the fog, the sun and the wet ground are the program's, for one that has a sky
of its own and takes the rate, the film and the flashes from the weather
(`weather_rain_rate`, `weather_ground_film`, `weather_flashing`).

Clouds alone come and go by `OVERCAST`: its intensity is the share of the sky
under cloud, the scene's own if that is more, and nothing falls from it.

```aether
weather.set(w, weather.OVERCAST, 2.0 / 8.0)            // two eighths of cloud
weather.turn(w, weather.OVERCAST, 7.0 / 8.0, 300.0)    // seven, in five minutes
```

Between clouds the sky stays blue and the air clear; the grey, the haze and the
dimmer sun come as they close, by the share's power of 3.4 (Kasten and Czeplak,
1980). Rain, snow and storms fall from a closed sky. The lightest rain, a part
of itself, comes over the overcast there was and leaves it when it stops, so
none opens the clouds it comes from; `CLEAR` clears both.

For clouds set by hand, `engine.cloud_cover_of(share)` is the cover
`engine.set_clouds` takes for a share of the sky: the cover itself is a
threshold, 0.48 for two eighths, 0.72 for half and 1.75 for all of it
(`tests/test_sky_cover.ae` holds the sky's march to it, within a twentieth).

**The sun under them is the engine's.** Whatever sets the clouds, the sky takes
the key light down before it reaches the ground, the water, the fog and the
probes, and the shadows it casts go with it. A program sets the sun of a clear
sky and does not dim it for cloud: doing both dims it twice.

![The same hill under four, six and eight eighths of cloud](images/cloud-eighths.png)

| Sky under cloud | Sun's light left between the clouds' shadows | On the ground, their shadows counted |
|---|---|---|
| none | 1 | 1 |
| 4 eighths | 0.98 | 0.70 |
| 5 eighths | 0.81 | 0.52 |
| 6 eighths | 0.56 | 0.31 |
| 7 eighths | 0.25 | 0.12 |
| 8 eighths | 0 | 0 |

The last column is the measured one, (1 - 0.75 N^3.4)(1 - N^2) for N of the sky
under cloud (Kasten and Czeplak). What the clouds scatter down comes back as the
sky's own light, which is read from the sky they are drawn on. Under a closed
sky nothing is cast, and the key light's shadow maps are not drawn. A light that
shines from under the clouds sets `under_clouds` on itself and keeps all of its
light, as the weather's lightning does (`tests/test_overcast_sun.ae`).

A closed sky is about three times as bright overhead as at the horizon (the
CIE's overcast sky), so the ground gets its light from above and a wet road
mirrors a low, even brightness. Above, the same frame with a sky brightest at
its horizon:

![A wet road under rain: a sky brightest at the horizon, and one brightest overhead](images/wet-road-overcast.jpg)

And materials as they were (left) and as they are lit by the rules above: paint
and lacquer, skin, snow, polished and brushed steel, cloth and rubber, on dry
and wet ground, with the sun behind, low against the camera, and by one lamp at
night. A highlight keeps its whole peak, a metal mirrors in its own colour, and
the side away from a lamp is dark:

![Eight materials under the sun, against it and by a lamp, before and after](images/materials-one-rule.jpg)

The same rule in `examples/nocturne` (above) and `examples/atrium` (below),
before on the left and after on the right. Bronze and gold are as deep as their
own colour, and a lamp's mirror image on a polished floor is as bright as the
lamp makes it:

![Two halls lit by lamps, before and after](images/lamps-one-rule.jpg)

A program that simulates the water on its ground, because its grip goes by it,
gives it to the weather:

```aether
weather.give_ground(w, film)    // each frame: 0 dry to 1, more where water stands
```

The scene is as wet as that and the weather's own film stays out of it, in a
turn and in `weather_set` alike; `weather_take_ground(w)` gives the ground back
to the weather, which goes on from the water there is. The scene is drawn
with all of a surface under water at 1, and `engine.wetness` is the film as
given.

The clouds' history (#317) is kept while the cover changes by less than a
hundredth a frame (`core.sky_clouds_cut`): dropped at every change, a sky
clouding over was one march's grain from its first frame to its last
(`tests/test_clouds.ae`).

### Rain on the surfaces

`engine.set_wetness(e, amount)` is rain on the scene: every surface that
faces up goes darker (its pores filled), smoother, and a mirror at a
grazing angle, so the lamps smear down a wet road; walls, which water
runs off, hardly change. `amount` is the share of a level surface under
water (#1918), 0 to 1; a sloped one has that times the square of its normal's
height. The weather sets it with the rain and the storm and takes it back
with the clear; set before `engine.run`, it is kept until the renderer is up.

The weather's rain is 25 mm an hour at full intensity and in proportion under
it (`weather.rain_rate(w)`), a storm's 50, and the film follows the rate
(`weather.film(rate)`): the share of a road's texture the water fills by
Gallaway's fit (FHWA-RD-79-31, 1979), for 0.8 mm of texture 5 m down a 2 %
slope. A third at 2.5 mm an hour, 93 % at 15, all of it from 17
(`tests/test_weather.ae`).

How each surface takes the water is its porosity (#1376;
`core.model_set_porosity(m, p)`, `material_set_porosity`; S. Lagarde,
"Water drop 2b: Dynamic rain and its effects", 2013). Sealed (0, the
default: asphalt's binder, paint, metal, glass), the water films it over:
darker by a third, smoothed toward a roughness of 0.05, and a mirror at a
grazing look. Porous (1: grass, soil, gravel, dry concrete), it takes the
water in: about half as light where it is dark and hardly less where it is
light, by what the water in it turns back into it (Angstrom, 1925; Lekner and
Dorf, 1988: sand measured at 0.18 dry is 0.09 wet), the roughness eased to 0.6
of itself, no film and no mirror. Between, a share of each. Wet grass is
then darker and matte beside a shining track (`tests/test_porosity.ae`).
The scene file keeps `porosity`. The screen's reflection on the wet road
(`engine.set_ssr`) follows it too (#1453): an opaque surface leaves in the
frame's alpha how much of a film it would hold, one less its porosity,
where it faces up, and that is how much of the reflection it takes. A
verge or a gravel bed level with the road mirrors nothing, nor does the
foot of a wall, and the pass skips their pixels. Smoke or glass drawn over
a road leaves the road's (`tests/test_ssr.ae`).

![Boards behind wet grass and a wet road: both mirrored them, now the road alone](images/wet-porous-reflection.png)

**Water that is not still.** The film is as rough as still water, 0.05, until
a game says how rough: only it knows how deep a puddle is and what stirs it.

```aether
core.material_set_wet_roughness(road, 0.3)     // the water over it; 0 is still water's own
core.model_set_wet_roughness(m, 0.3)           // of every material of a model
core.water_roughness(0.05, wind)               // still water under a wind, metres a second
```

A surface goes from the roughness it has dry to the one stated, by how much
water lies on it (the wetness, less what its porosity takes in), so a stated
0.35 is 0.35 where all of it is under water. It is one number in the material's
own part of a draw, which is written every frame as it is: a game may state
another each frame, and nothing is made or sent again for it. Models that share
a material state it together, and two that state different ones are two draws.

The rain's rings (#2012) are not in the number: where it rains the shader adds
their slopes to whatever is stated, those too small for the picture as
roughness, to the fourth power 0.00075 at 25 mm an hour and in proportion to
the rate; and where a depth is stated, the waves of water that stands (below the
rings, "Water that stands"). **State what the water has without them**: the wind,
a car that has just gone through. A number measured with
all of the rain in it has the rings twice, which is little on churned water
(at 50 mm an hour 0.31 is drawn as 0.32 and 0.42 as 0.425) and much on still
water (0.08 as 0.2). To take them out, state the fourth root of its fourth
power less 0.00003 for each millimetre an hour.

`core.water_roughness(still, wind)` is the wind's part, nothing without one: the
slopes' mean square grows by 0.00512 for each metre a second at 12.5 m, as C.
Cox and W. Munk measured it from the sun's glitter (JOSA 44, 1954, from 1 to
14 m/s; read in the paper, and the same on the [Ocean Optics Web
Book](https://www.oceanopticsbook.info/view/surfaces/cox-munk-sea-surface-slope-statistics)'s
page), and adds to what the water has. Theirs is the open sea, where waves have room to grow. A
puddle has none, and a road's film a millimetre deep hardly moves, so the
engine does not put the scene's wind on them by itself: a game gives it as much
of the wind as the water feels.

What a rough film mirrors by ray (`engine.set_ray_reflections`) has two more
settings:

- **The roughness limit.** Rays fade out from half of it up to all of it. Under a
  limit of 0.38, water stated 0.31 rough keeps three tenths of its ray's light and water
  of 0.42 none: what they then mirror is the sky's and the probes'. A road that
  is to go on mirroring what stands on it states a limit of its own, twice the
  roughest its water gets (`core.material_set_reflection_limit(road, 0.84)`).
- **Whether the reflections are filtered.** Without the filter one ray goes down
  the middle of the lobe, as sharp at 0.42 as at 0.05: churned water then mirrors
  a lamp dimmer and no wider. With `engine.set_glossy_reflections(e, true)` the
  rays go all over the lobe and are filtered, and it is as wide as it is rough.

The screen's reflection (`engine.set_ssr`)
has a finish of its own, `engine.set_ssr_roughness`.
`tests/test_wet_roughness.ae` holds water stated 0.35 rough to the picture of a
dry surface that is.

### The camera

**It keeps out of the scene** (#470). The camera the engine flies by the
input (`engine.set_camera_input`, on by default) is a sphere around the eye,
0.2 m unless the near plane's corners reach further (they widen it), that
the scene's static geometry keeps out. A move is swept and slid the way the
character controller walks -- Box3D's mover in aephysics: the sphere cast
along what is left of the move, the planes it then touches gathered and
solved out of, the rest of the move clipped against them, five times -- so
the eye slides along a wall at the speed its move has along the wall,
stops in a corner a radius from both faces, and does not pass through a
0.5 m wall at 200 m/s, three metres a frame. It never goes under the
ground: a move is held to a radius over the lowest surface of the static
world as it is swept, so past the ground's edge the eye cannot drop below
the street and look up at it. `engine.set_camera_collision(e, false)`
turns it off; the editor flies its own camera, which passes through
everything, over `engine.over`, which starts with it off.

What it collides with is `ae3d.viewpoint`'s. With physics attached
(`physics.attach` lends its world), the physics world's static bodies --
what the scene says stands still; not a crate, a car or a figure. Without,
a world of its own made from the scene's static models: every model the
renderer draws that nothing moves -- not skinned, not a crowd or its
picture, not a particle, not driven by a clip or hung off something that
is, and not instanced unless `core.model_set_solid(m, true)` says its
instances stand still (a city's buildings drawn a part at a time) -- as
its own triangles, both sides of each (a pane an export wound the wrong
way round let the eye into the hollow building behind it), at its own
transform or each instance's. The scene is read once a frame the camera
moves, a couple of milliseconds the first time for a street of 1,500
models and then only what moved; a model's collision mesh is built the
first time the eye comes near it (`engine.camera_prepare` builds a large
one as the scene loads instead), and its body is let go when the eye has
been away for a while, so a city streamed around the camera never fills
the world. A move through the street costs 0.15 ms on average.

A camera a script places each frame -- `street_drive`'s chase camera --
asks `engine.camera_boom(e, pivot, wanted)`: the sphere cast from over
what it follows toward where it wants to be, so a wall that comes between
them brings the camera in front of the wall rather than through it.
With physics the boom meets what moves too, a parked car or a crate, as
UE's spring arm probes its camera channel against pawns and vehicles. A
chase camera that follows a body asks `physics.camera_boom(e, pivot,
wanted, followed)`, which goes past the followed object's own bodies (its
Rigidbody, or the bones of a ragdoll that stands for it), so it does not
stop inside the car it chases (#1348). `engine.camera_boom_past` takes the
bodies to go past as a list. The fly camera (`engine.camera_move`) still
meets the static bodies alone.

For a keyboard replay, call `input.set_gamepad_enabled(engine.input(e), false)`
before the first poll. This excludes the connected pad's axes and buttons
while keeping injected pad events. Clearing injections leaves this choice
intact. Pass `true` to resume reading the physical pad.

`tests/test_camera_collision` flies the camera by injected keys into a
road, a wall and a corner at 60 and 200 m/s, and holds it, every frame,
to at least its radius from every box measured from the boxes themselves
(0.205 m, the radius and the solver's slop); at 45 degrees into the wall it
slides at 14.14 m/s of the 14.14 its move has along it; with physics it
keeps out of the static body and passes the kinematic crate; a pane
facing away stops it; an instanced model stops it only when marked solid;
a sweep costs 2.4 us. `AE3D_CAMERA_WANDER=n` flies the camera at random
through any scene for n frames by the same injected keys and measures every
move against the drawn triangles themselves, closest point by closest
point, with a ray's crossings for whether it is inside anything: thousands
of frames through `zombie_street` and `zombie_city`, up to 20 m/s, come
no nearer anything than 0.205 m, never inside, never under the ground.

**It frames what it is shown** (#471). `engine.frame(e, models, share,
yaw, pitch)` puts the camera where the models -- every vertex where it is
drawn: through its transform, its skin's pose, each instance, a crowd's
figures at their phases -- fill `share` of the frame's height seen along
yaw and pitch, centred, further back where they would be wider than the
frame, never inside the sphere about them, with the near plane at half the
nearest point's depth and the far at four times the furthest's.
`engine.frame_bounds` frames a box, and `engine.frame_points` points a
program gathered (`viewpoint.points_add_*`), eased over a time so a
framing that follows something moving does not cut. `gltf_viewer` frames
whatever file it is given over its whole clip; `gltf_crowd` frames its
horde from a raised three-quarter view and follows it. `tests/test_framing`
frames every glTF file in the repository -- the box man, the fox a hundred
units long, the arm as `.glb` and `.gltf` -- and the box man a hundred
times over and a hundredth: each spans 55% of the frame's height by its
projected vertices, the camera outside every model's bounds, nothing
behind the near plane; drawn through OpenGL and Vulkan off the screen, each
lands on the rows the numbers give, within a pixel; a crowd of foxes at
their own poses the same; a walking group followed stays 55-62% of the
height and never moves the camera further in a frame than it moved.

**It rolls** (#1272). `core.camera_set_roll(c, radians)` turns the view
about its direction, its top toward its right: a cockpit camera whose
horizon follows the chassis by a share, as racing sims' "roll chassis"
setting does, the roll read from the car each frame. The view's right and
up are turned after they are built level from the world's up, so the view
matrix, culling (from the view-projection's planes), the temporal
reprojection and the shadow cascades all take it; free-look and its keys
keep their level basis (`camera_level_right`). `camera_set_up(c, up)`
builds the view from an up of its own instead, for a camera held to an
object's whole rotation; (0, 0, 0) gives the world's back. A roll of 0 is
the view as it was, to the bit. The Camera component and a scene file carry
`roll` in degrees beside yaw and pitch. `tests/test_camera_roll`: on
Vulkan (Apple and lavapipe) a level ground's horizon under a 0.2 rad roll
lies within 0.52 px of the line the projection gives, across the image; a
camera rolled and rolled back draws its first image to the byte; at a 90
degree roll every slice's corners are inside its cascade's map (the
farthest at 0.96 of its half width: a cascade is a sphere about the view's
axis, so a roll never uncovers a band).

### Camera controllers (#823)

Two controllers, each a module of its own that the engine runs from its update
(they are behaviours: `attach` adds one, `detach` takes it out). Neither is
a scene component: they hold a few numbers and a list of keys, are made in
code, and are not saved in a scene file. First-person is the character
controller's, and the free-fly camera and the chase boom are the engine's
(above).

**`ae3d.orbitcam`** orbits a point, lifted from the editor's viewport (which
now uses it, so there is one implementation). `orbit_new(target, distance,
yaw, pitch)` (degrees); `orbit_apply(o, cam)` puts the camera at the eye and
looks at the target; `orbit_turn(o, dx, dy)` is a drag in pixels
(0.35 degrees a pixel), `orbit_zoom_step(o, closer)` and `orbit_zoom(o,
notches)` the wheel (the distance by 1.12 a notch). Pitch is held to
-85..85 degrees and the distance to 0.1..10000 by default
(`orbit_set_limits`; the editor's are 8..8000). `orbit_from_camera` makes an
orbit from where a camera stands and looks. `orbitcam.attach(e, o, cam)` has
the engine read its input every update: the left mouse button dragged (after
3 pixels, so a click is not a drag; `orbit_set_button` changes it), the
wheel, and the arrow keys (90 degrees a second; `orbit_bind_zoom_keys` binds
two keys to zoom). A menu that blocks the input moves nothing.
Attached to the engine's own camera it switches the fly controls off
(`engine.set_camera_input`); `orbit_set_active(o, false)` stands it down so
that something else has the camera.

**`ae3d.campath`** flies a camera along keys. A key is a time, a position,
where to look and a field of view: `path_add_target(p, time, position,
target, fov)` looks at a point, `path_add_look(p, time, position, yaw,
pitch, fov)` along an orientation (a yaw and a pitch as the camera has
them), `path_add_camera(p, time, cam)` reads one off a camera. `sample(p,
t)` is the pose at a time, `apply(p, cam)` puts a camera on the playhead,
`play`, `pause`, `stop`, `seek(p, t)`, `set_loop`, `set_rate` (negative
plays backwards) and `advance(p, delta)` are the transport, and
`campath.attach(e, p, cam)` advances it by the engine's delta each update and
puts `cam` on it while it plays (and once after a seek).

Position (and the field of view) go through the keys as a cubic Hermite
spline with Catmull-Rom tangents, taken over the keys' times, so the speed
has no jump at a key and keys at uneven times are flown at the speed they
say. Between two target keys the target is interpolated the same way and
looked at, so a camera circling a point keeps it in the middle of the
frame; any other segment slerps the two look directions at a constant angular
speed (the camera has no roll, so a direction is its orientation). A path
is open unless `set_closed(p, seconds)` closes it: then a segment that long
goes from the last key back to the first, the Catmull-Rom tangents wrapping
round it (the first key's neighbour before it is the last, a period earlier),
so a closed path that loops goes round with no jump in place or speed. Open,
looping jumps from the last key to the first. See the module's header for the
reasoning.

**A view follows a path** by being drawn from a camera a path is attached to:
`campath.attach(e, p, view_cam)` with the view's own camera
(`core.camera_new`), and `engine.view_render(e, view, view_cam)` in a late
update. `examples/camera_rig.ae` flies the engine's camera along a path and
switches to an orbit with the 1 and 2 keys; `tests/test_camera_path.ae`
holds the frames of both on Vulkan and OpenGL, and a view's, to a camera
placed by hand.

### The scene's depth

The occlusion, the reflection and the water read the scene's depth. On
OpenGL it is blitted out of the frame after the opaque draws; on Vulkan the
frame's multisampled depth is resolved into a one-sample target between
the two halves the scene pass is drawn in, the nearest of the samples a
pixel. Both are the depth of what was drawn -- the near figure's real
silhouette, the picture of a far one -- and neither draws anything twice.

### What a surface leaves alone (Vulkan)

One pixel shader draws every surface: cut and wounded ones, layers, tiles laid
by the world, coats, damage. Most surfaces have none of it, and still paid for
the code: registers held for it, and a discard somewhere in it, which puts a
pixel's depth off until the whole of it has run (#2115). So a pipeline has
forms. A draw's switches are in seven groups (`ae3d.shaders.lit`, `HELD_CUTS`,
`HELD_GROUND`, `HELD_COAT`, `HELD_DAMAGE`, and of the pixel shader that traces
`HELD_RAYS`, `HELD_MIRROR` and `HELD_GLOWS`), and a draw that has a whole group off is drawn by
the form of its pipeline that takes those switches as off, by a specialization
constant a group (`gpu.holds`). A surface rougher than the reflections' limit
has the reflections off, where nothing makes a pixel of it smoother (a map, water,
a decal, a coat, a program's surface hook), and the ray a glossy mirror sends at
what glows is off where nothing in the scene does (#2125). The driver drops the code behind them;
the picture is the same but for rounding: 97 of the 2.07 million pixels of
`examples/race_track.ae` are 1 of 255 off. Over 2560 by 1440 pixels at 4 samples on an RTX
4070 Ti (`benchmarks/bench_lit_pixel`) a matte surface goes from 0.43 ms to 0.21
and one with a coat from 0.44 to 0.27.

In `examples/race_track.ae` at 1920 by 1080 the opaque draws go from 0.43 ms to
0.33. The code that traces costs more than its own pixels: with it in the
pipeline the card spends 1.3 ms more in the passes after the scene's, though no
ray is sent, and with it left out it does not. Where the device traces no rays
(`AE3D_NO_RAYS=1`) that time is not there with or without forms.

A form is made when a draw could use it, one at a time beside the frames
(`ae3d.vkorder`), from the 300th frame on, so a short program never pays for one.
Until it is there the draw takes the form that holds the most of what it has
off, or the whole pipeline. A switch turned on is seen the same frame: the
draw's own uniforms are asked at every draw. `AE3D_FORMS=n`, or
`vkpipes.set_forms_after(n)`, asks for them from frame n on, and -1 never; a
software rasteriser has none unless asked. `tests/test_plain_pixels.ae` holds
the pictures to each other, `benchmarks/bench_lit_pixel.ae` times them.

### The opaque depth prepass (Vulkan)

The opaque surfaces are drawn twice:
1. **Depth alone.** Through the casters' vertex shaders and no pixel shader
   at all, the device's fastest depth path. The camera's view-projection
   goes in every program's light-space slot for this, and each program's
   own matrix goes back after.
2. **Lit.** Testing against that depth without writing it, so each pixel
   is lit once, by the surface that shows there.

The lit pixel shader can discard: a cutout's holes, a cut, a wound. On a
tiled GPU (Apple's, under MoltenVK), a pipeline that can discard and
writes depth loses the hidden-surface removal and the early depth test.
Every opaque surface drawn over another was then lit in full at every
pixel it covered. A town seen from above, roofs over walls over ground,
paid for every layer.

Measured on an M1 Pro, Vulkan:

| Scene | Without the prepass | With it |
|---|---|---|
| 120 layers at 640x360, 4x MSAA (`test_vk_stages`) | 20.3 ms | 2.48 ms |
| 120 layers at 480x270 (`test_vk_prepass`: off and on in turns, the median of 20 frames each; ten runs) | 1.81–2.51 ms | 0.53–1.17 ms |
| The same 120 layers each with a mask (`model_enable_mask`; three runs) | 1.82–2.18 ms | 0.99–1.19 ms |

The prepass is on by default on a GPU and off on a CPU rasterizer
(lavapipe, SwiftShader). A rasterizer in software tests depth before it
shades whether or not a pipeline can discard, so it has nothing to win and
pays for the second pass in full: on llvmpipe the 60 layers took 152.6 ms
with the prepass and 144.2 ms without. `AE3D_PREPASS=1` or `0`, or
`vulkan.renderer_set_prepass`, decides it either way.

`test_vk_prepass` holds the picture to the one without it, to the channel:
overlapping cubes, a batch, an instanced model, a cut cube, a cutout, a
cube with a mask painted over half of it, a sphere with damage on it and a
glass sphere.

A model with a mask or damage (`model_enable_mask`, `model_enable_damage`,
#1128) takes part. Its mask changes the colour of the pixels it covers,
never which ones, so the depth of its mesh is its depth. Before, it was
left out, and runtime ground masked for its blends, most of a builder's
frame, was lit again under everything that stood on it. With the same 120
layers masked, the prepass saved nothing (2.10–2.32 ms off, 2.00–2.28 ms
on, two runs); it now saves what it saves for the plain ones (table above).
A masked model whose material has a cutout goes through the cutout prepass (below).

What is left out:
- surfaces that drop pixels by a cut or a wound. The plain prepass has no
  pixel shader to drop them, and one that could discard would cost it the
  fast depth path it is for. A cutout is not left out: it goes through the
  alpha-tested prepass of its own pipelines (see Cutouts), and an instanced
  model cut at any of its levels -- a far card is one -- takes it for all of
  them, each level cut by its own material;
- the water, whose vertex shader raises its waves and whose draw is its
  own pass: the depth of its flat mesh would be the wrong surface;
- impostors, crowds and points, which draw by their own paths.

A mesh drawn as clusters takes part, by the frame's own cut: the same commands
over the same indices as its lit draw (#2121). Left out, the depth the
occlusion is worked out from held what lies behind its skin, and a part 30 mm
under a panel of 8,192 triangles or more showed through it as a dark block.
`tests/test_cluster_prepass` holds the picture to the one of the mesh drawn
whole, and `benchmarks/bench_cluster_prepass` times it.

What is left out takes no reading of the occlusion worked out from that depth,
which is of whatever lies behind it (#2134). A model that is cut, faded,
sectioned or wounded, and glass, trace their own by ray where occlusion is by
ray; a crowd, an impostor, points and the foreground have none.

A masked model is still drawn on its own, not merged with others of its
mesh and material: each has its own mask texture, read at its own place in
its UV space, and a merged draw binds one texture and carries a matrix a
copy.

These draw as before, writing their own depth. The prepass's depth is one
step farther than the surface's, so a last bit of rounding between the two
programs cannot fail the lit draw's test. There is no slope term: at a
silhouette the slope is steep, and the samples behind won the edge.

`AE3D_PREPASS=0` (or `vulkan.renderer_set_prepass(r, false)`) turns it
off. The draw count is the scene's draws, as on OpenGL: the prepass's are
not counted, as the shadow maps' are not.

### An instanced model's copies, culled by cluster

An instanced model used to be drawn whole: a prop kind laid over a whole
map drew every copy, every frame. Now, once a stream has stood still for a
frame, its copies are cut into clusters of about 8 copies that stand near
one another (`geometry.inst_cluster`). The clusters are cells of a grid over
the copies' places on the ground, taken in Morton order so that the
clusters a view sees tend to sit side by side. Each cluster has the sphere
its copies fit in. The stream is then sent once in that order. The
camera's opaque pass and its prepass draw only the runs of clusters that
the frustum reaches (`core.instance_runs`). Each shadow tile does the same
with its own test (`core.instance_runs_by`): a sun cascade draws the
clusters over its box, and a lamp's face the clusters it casts onto. These
are the same tests that already culled whole casters. Past 16 runs, the runs with the
smallest gaps between them are joined, so a scattered view costs a few
draws.

Vulkan can submit several visible ranges of one mesh, material and level
with a single indexed indirect call. This applies to opaque draws, the
depth prepass and each shadow tile. The device must support both
`multiDrawIndirect` and `drawIndirectFirstInstance`. Each frame slot
allocates 80 KiB on its first batch. Ranges that exceed the remaining
space or the device's command limit use direct draws. Picking keeps its
original instance IDs. Set `AE3D_DIRECT_RUNS=1` to compare direct draws
on the same device. The benchmark prints CPU work and submissions saved
outside the prepass alongside its scene and shadow timings.

Measured on an M1 Pro, Vulkan, 1280x720 (`benchmarks/bench_instance_cull`):
600 tiles of 16 m, each with a 3,200-triangle ground piece and four props
of 5,000 triangles, with every kind one instanced model, the camera over a
corner, and the sun's cascades out to 110 m. Each figure is the median of
40 frames, off and on in turns; three runs.

| | Scene pass | Shadow pass | Triangles (camera) |
|---|---|---|---|
| Drawn whole | 29.6–30.7 ms | 19.1–19.4 ms | 13.92M |
| Culled by cluster | 7.4–7.8 ms | 1.9–2.6 ms | 1.35M, in 5 runs |

At 32 copies a cluster the same view drew 2.32M triangles in the same five
runs; 8 draws fewer of the hidden neighbours a view's edge cuts through,
for a few more sphere tests a pass.

What it leaves alone:
- A copy keeps its index. A game's copy 7 is still copy 7, and a pick names
  the copy, not its place in cluster order (`core.pick_copy_of_place`).
- A stream that changes is drawn whole, in its own order, until it is
  still again. Clustering it again is one pass over its copies, 55 µs for
  2,401.
- Some streams are never clustered: points, what blends (its
  copies' order is the order they blend in), copies posed by one skeleton,
  and streams of fewer than 32 copies, where the extra draws would cost more
  than they save.
- A crowd posed from a pose bank is clustered as it moves, on Vulkan
  ([crowds.md](crowds.md#drawn-by-its-clusters)). OpenGL draws it whole.
- The pick pass draws a stream whole: it reads which copy is under a pixel,
  and the copy's place is turned back into the copy. On OpenGL 4.1, which
  has no first instance to draw from, each run points the copies'
  attributes at its first place.

`tests/test_instance_cull.ae` checks that every copy is in exactly one
cluster and inside its sphere, and that the runs hold every copy a view can
see (on a corner view and a wide one). It also checks that the picture is
the same with the culling as without it on both renderers, sun shadows
included, and that a pick names the copy the game set.

### Distance levels for an instanced model's still copies

A prop kind scattered in the thousands (trees, rocks, land pieces) drew
every copy at full detail, however far it stood. The engine's mesh LOD
(`clusterlod`) takes meshes of 8,192 triangles and more; these have a few
hundred to a few thousand, and their cost is their count. An instanced
model may be given up to three coarser levels (`core.MAX_INSTANCE_LODS`),
each drawn past a distance from the eye:

```aether
trees = loader.load_obj("tree.obj")            // a trunk and leaves: two material groups
core.model_enable_instancing(trees, 2500)
// ... the copies' places ...

// Made by the engine: each material group decimated on its own
// (geometry.mesh_decimate_runs), cells of 0.4 m, drawn past 30 m.
core.model_add_instance_lod_decimated(trees, 0.4, 30.0)

// Or simplified to an error: its surface no more than 5 cm from the
// model's own, each group's vertices its own (geometry.mesh_simplify_runs).
//   level = core.model_add_instance_lod_simplified(trees, 0.05, 47.0)
//   off = core.model_instance_lod_error(trees, level)      // what it came to, metres

// A far card made by the artist, in a file of its own with its own
// material, drawn past 70 m. The level is a copy of the model given
// (model_clone), so the file's scene is freed as it always is.
far = gltf.load("tree_far.glb")
core.model_add_instance_lod_model(trees, gltf.primitive(far, 0), 70.0)
gltf.scene_destroy(far)

engine.add_model(e, trees)
```

Decimating joins the vertices in each cell of a grid: quick, and it takes
any mesh, but what is lost depends on how the vertices fall into the cells.
Simplifying (`core.mesh_simplify` for a mesh of its own) collapses edges,
the ones that move the surface least first, and measures what is left
against the mesh as it came, both ways; where it lies too far it is made
again, finer there. Of the crowd's figure, at the same measured error:

| part | triangles | cell | decimated | simplified | error |
| --- | --- | --- | --- | --- | --- |
| joints | 5,732 | 2 cm | 3,703 | 2,375 | 12 mm |
| joints | 5,732 | 4 cm | 2,380 | 502 | 41 mm |
| body | 8,012 | 2 cm | 927 | 316 | 28 mm |
| body | 8,012 | 4 cm | 522 | 127 | 100 mm |

The error says where a level may start. On a view `h` pixels high with a
vertical field of view `fov`, an error of `e` metres is under a pixel past
`e * h / (2 * tan(fov / 2))` metres: 5 cm at 1080 lines and 60 degrees,
47 m. Simplifying is work for loading: 0.1 to 0.2 s for each part above, 3.5 s
for 51,000 triangles, 23 s for 205,000 (a mesh that size is the cluster
LOD's).

A tree loaded from glTF is a model a primitive (its branches, its leaf
cards), each instanced over the same places. The far card is given to one
of them; the others hide their copies past the same distance:

```aether
core.model_add_instance_lod_model(branches, gltf.primitive(far, 0), 70.0)
core.model_hide_instances_past(leaves, 70.0)
```

Both are cut into the same clusters and choose by the copies' places, not
by their meshes, so the card shows in the frame the leaves are hidden: a
copy is never missing, nor drawn twice. `model_hide_instances_past` is
the last level a model can have; past it nothing of the copies is drawn,
shadows included, which is also a distance cut for small props.

Or a mesh the caller made, drawn whole in the model's material, or in the
model's groups' materials by runs of its indices:

```aether
level = core.model_add_instance_lod(rocks, geometry.mesh_decimate(core.model_mesh(rocks), 0.2), 40.0)
// For a model of material groups: group 0 is indices 0..300 of the level's mesh, group 1 the rest.
core.model_set_instance_lod_group(trees, level, 0, 0, 300)
core.model_set_instance_lod_group(trees, level, 1, 300, 120)
```

- Levels go outward: each farther than the one before, or the call returns
  -1 and takes nothing. Each returns the level (1 to 3). The model owns a
  mesh given to `model_add_instance_lod` and frees it with itself;
  `model_add_instance_lod_model` keeps a copy of the model it is given.
  `model_clear_instance_lods` lets them all go, and the renderer frees what
  it held of them before its next frame.
- The choice is per cluster of copies (the clusters the culling cuts, above),
  made for the camera as each frame begins, for every visible model with
  levels whether it is drawn or not: the distance from the eye to the nearest
  point of the sphere the cluster's copies' places (their matrices' origins)
  stand in, so no copy is drawn coarser than its own place's distance asks.
  By places and not by the mesh, so every mesh drawn over the same places
  (a glTF model's primitives) makes the same choice; and the clusters are
  cut by the copies' places for the same reason. The clusters at each level
  are drawn in runs through that
  level's mesh. A run never joins across a cluster drawn at another level
  (its copies would be drawn twice), so a view takes a few more draws: 89
  runs where it took 69 in the bench below.
- Written in metres, chosen by size on the screen: a distance is what a
  designer can set and check by eye, and it is taken as seen through a lens
  of 45 degrees, a new camera's. A camera with another lens switches where a
  copy spans as much of the frame as it does at that distance through this
  one, as UE5 and Unity do by screen size, so a trackside camera zoomed to 2
  degrees draws a figure 200 m off as at 8 m, not a coarse level magnified.
  `core.set_lod_lens(55.0)`, once, for distances written looking through
  another lens. The crowd's tiers (`near_dist`, `mid_dist`) sorted on the
  device go the same way.
- What a zoom does not show keeps the levels its distance was written for:
  those copies are drawn only into the shadow maps, which nobody magnifies.
- No popping back and forth: a cluster that has gone coarser comes back only
  once it is 10% nearer than the distance it went at
  (`core.INSTANCE_LOD_HYSTERESIS`).
- At once, or faded. `core.model_set_instance_lod_fade(m, 0.25)` draws a
  cluster's old level and its new one together for a quarter of a second,
  each at the pixels the other leaves, by the grain a faded model goes by
  (`model_set_fade`): every pixel is one of the two, none is open and none is
  drawn twice, and the temporal pass folds the grain into an even change.
  Only the clusters that are changing pay for it, drawn out of the depth
  prepass by pipelines that discard; the rest keep the fast depth path. So a
  row of trees does not change as a line, each cluster of a faded model
  changes at a distance of its own within a twentieth of the one given, and
  few begin in one frame. A change out of the view, and every change when the
  camera is put elsewhere (a cut, a zoom of a quarter or more in one frame)
  is at once; a cluster whose shadow the sun may throw into the view is in it.
  In the sun's shadow maps the two levels go over the same way, each at the
  texels the other leaves, once each and with no turning (#1994). Each of the scene's cameras (the window's, and up
  to seven views') fades by itself.
- A level that stands in for the copies as a picture does is given with
  `core.model_add_instance_stand_in(m, level, distance)`: the copies go on
  casting through the mesh of the level before, and the change is faded.
- The camera's opaque draws, their depth prepass and the sun's cascades take
  each copy at the camera's level, so a copy's shadow is cast by the mesh it
  is drawn with. A lamp's face chooses from the lamp, with no hysteresis and
  whatever the camera's lens: a lamp stands still, so its still layer is drawn once and stays as drawn.
  The pick pass draws every copy at full detail.
- A level that is a model of its own draws each of its groups in its own
  material; a group with none, or a level with none, draws in the instanced
  model's. Its materials are drawn in the opaque pass: a cutout is kept, a
  blend is not. Its own transform plays no part: it is drawn through the
  copies' matrices.
- Levels need a clustered stream: opaque and still, or a crowd posed from a
  pose bank, standing or walking (Vulkan; OpenGL draws such a crowd at full
  detail). A level those copies could never be drawn at is refused: the call
  returns -1, prints why, and `core.instance_lod_refusal()` gives the reason.
  So go levels for points, for a crowd sorted on the device, for copies posed
  by one skeleton. For a crowd posed from a bank a mesh with no skin is a level
  that stands still ([crowds.md](crowds.md#drawn-by-its-clusters)). A
  model with levels is clustered from one copy on, in four cells at the least,
  where one without is left whole under 32 copies. A stream that is moving is
  drawn whole at full detail until it is still again.
- Both renderers, every pass above. OpenGL 4.1 has no first instance, so a
  level's runs point its vertex array's copy attributes at each run's first
  place, as the culling's do.
- `core.set_instance_lods(false)` draws every copy at full detail without
  letting the levels go; `model_instance_lod_copies(m, level)` says how many
  copies the camera's last choice put at a level.

Measured on an M1 Pro, Vulkan, 2560x1440, 4x MSAA
(`benchmarks/bench_instance_lod`): 7,500 copies of five kinds of 288 to
2,608 triangles (a tree of two materials, a bush, a rock, a log, a land
piece) over a 360 m map, a builder's camera 35 m up, the sun's cascades out
to 150 m, two decimated levels past 30 m and 70 m (178 copies at full
detail, 889 at the first level, 6,433 at the second). Each figure the median
of 40 frames, off and on in blocks of eight; three runs on an idle machine
(Aether 0.958.0).

| | Scene pass | Shadow pass | Triangles (camera) |
|---|---|---|---|
| Every copy at full detail | 17.15–17.16 ms | 2.94–2.95 ms | 3.33M, in 69 runs |
| By distance level | 9.35–9.38 ms | 1.35–1.36 ms | 0.65M, in 89 runs |

On a machine running two other builds the same three runs read 31.6–32.6
ms and 15.0–16.4 ms for the scene pass, 6.2–6.7 ms and 3.0–3.3 ms for the
shadows: the same halving. Turned on and off every other frame instead of
in blocks, the shadow pass read anything from 2 to 26 ms either way, which
is why the bench turns it in blocks.

`tests/test_instance_lod.ae` checks that levels are refused out of order
and after the one that hides the copies, that no copy is drawn coarser than its own distance asks, the hysteresis
both ways, that a view's runs over every level draw each copy it sees once
and none twice, and that a decimated level keeps each material group's run.
On both renderers: levels whose meshes are the model's own draw the picture
the model draws without them, shadows included; a far level of its own
draws in its own material; copies hidden past a distance are not drawn
there and the near ones are drawn as they were, on a mesh big enough for the
cluster cut too. Of the fades: an eye at 80 m/s has at most two clusters begin
in a frame and each done in a quarter of a second; a tree's wood and its
leaves change cluster by cluster in the same frames; a camera put elsewhere
fades nothing; and half way through a change to a copy of the model's own mesh
the picture is the one without levels.

### A mesh for the shadow maps alone

`model_set_shadow_mesh(m, mesh)` gives any model a mesh the shadow maps
(the sun's cascades and the lamps' faces) draw in its place: a few hundred
triangles where a shadow shows only the silhouette. The model owns the mesh
and the renderer uploads it with the model; null puts the model's own mesh
back.

```aether
proxy = geometry.mesh_decimate(core.model_mesh(rocks), 0.3)
core.model_set_shadow_mesh(rocks, proxy)
```

- It is drawn in the model's frame, through its instances and their
  clusters, so it must sit where the model's own mesh does. A skinned model
  or a crowd's needs the same skin as the model's.
- With distance levels, a cluster casts with the shadow mesh or its level's
  mesh, whichever has fewer triangles. A level cast through its own mesh is
  cut through its own material's holes (a cutout far card casts a card's
  shadow); one cast through the shadow mesh casts whole, as the shadow
  mesh has no surface's uvs.
- The camera's depth is always the model's own mesh. So is the ray-traced
  shadow (`renderer_set_ray_shadows`), which traces the structure of the
  model's own mesh.
- A caster with a shadow mesh is never merged with others of its mesh into
  one depth draw: it casts its own.

`model_set_depth_proxy(m, proxy)`, which came first, still works: the proxy
is a model of its own, added to the renderer (hidden, where it should not
draw), and its mesh is drawn in the shadow maps through `m`'s instances. A
crowd's near tier casts with its far tier's mesh that way. Where a model has
both, the shadow mesh is drawn. `test_instance_lod` checks on both renderers
that a shadow mesh a tenth of the copies' size shrinks their shadows to
under a third and leaves the copies as they were drawn; `test_depth_proxy`
holds the proxy.

### Levels of detail for a moving thing of many parts

```aether
import ae3d.lodgroup

g = lodgroup.new(body, whole)               // list of *Model: the car as made
lodgroup.add_level(g, middle, 0.018)        // surfaces up to 18 mm off
lodgroup.add_level(g, far, 0.072)
```

`ae3d.lodgroup` (#1542) switches a set of plain models that move as one, a
car of 36 parts or a crane, between levels. Each level is a list of models
already in the scene and under `body`'s transform, with how far its surfaces
are from the whole's in metres: a Hausdorff distance from the tool that made
them, or what `core.model_simplified(m, most_error)` returns with the model it
makes of `m`'s own mesh. Things of one kind share the meshes
(`core.model_share_mesh`).

A camera draws the coarsest level whose error is under a pixel of its frame,
through its own lens: 18 mm is a pixel at 23.5 m on 1080 lines at 45 degrees,
twice that through a zoom of two, and a mirror draws the level its own few
lines ask for. `set_pixels` allows more or less, `set_level_distance` writes a
distance instead, and `pin` holds a level. A level is given back 10 percent
nearer than it was taken.

A change is dithered over 0.25 s (`set_fade`), each level drawn at the pixels
the other leaves, and few things begin one in the same frame. A cut of the
camera, a thing out of view that throws no shadow into it, a clock set back and a camera's first frame take
the right level at once. A level comes in with the thing's own motion, so nothing smears at
speed. A part that is in the lists of both levels stays whole.

One level casts, in the shadow maps and to the rays: the one the window's
camera shows, or what `set_shadow_level(g, shown, caster)` says. While it
changes, the shadow maps dither it as the picture does; the rays take the new
one at the start of the change, as does OpenGL. With ray
shadows keep the caster within a pixel of what is shown. A level drawn by lit
hooks, an impostor, casts through the level before it, and OpenGL, which draws
no lit hooks, keeps to that level.

Models may go while the group stays. A level whose models are all freed, the
far one unloaded or the near ones of a part of the world left behind, is
passed over: the next finer level that is there is drawn and casts, else the
next coarser. With the anchor freed the group stays as it is, a change under
way ended.

Free the group (`lodgroup.free_of`) before its models. `tests/test_lodgroup.ae`
holds the choice, the fade, the cut, the caster and the motion.

### A time target for animated ray geometry

```aether
engine.set_ray_skinned(e, 32)
engine.set_refit_target(e, 0.35)
```

The first call caps the number of skinned figures. The second sets a
soft GPU target in milliseconds for posing and building or refitting
their acceleration structures. It leaves the rest of the frame outside
the measurement, including the top-level build and lighting.

Read `engine.refit_ms(e)` for the last completed sample and
`engine.refit_budget(e)` for the current figure allowance. The renderer
collects timestamps after the frame fence, so the result lags the camera.
An overrun reduces the allowance in proportion to measured cost. When
the allowance is full and the sample leaves room for another figure,
the next selection may grow by one. The nearest figures win, with draw
order breaking ties. A positive budget keeps at least one figure to
measure. Other figures still cast into the maps. The target cannot
guarantee a frame time.

Both limits can be set before startup. To override them at launch use
`AE3D_RAY_SKINNED=32` and `AE3D_REFIT_US=350` (the latter in microseconds).
Set the target to zero to restore the fixed count. This is the default.
Without usable GPU timestamps the renderer also keeps the fixed count.
Set `AE3D_GPU_TIMESTAMPS=0` before Vulkan startup to disable GPU timestamps
for the entire device, including the profiler.

To compare the two modes on a Vulkan device with ray queries, build
`benchmarks/bench_skin.ae` and run it with `AE3D_BENCH_REFIT_US=170`.
The benchmark alternates a fixed eight figures with a 170 microsecond
target. Each block discards 16 warmup frames, then measures the whole
ray stage and counts the figures updated per frame. Adaptive blocks
also report the narrower refit interval. The camera always draws all
eight animated grids. Use an even `AE3D_BENCH_BLOCKS` for paired trials.

### Simpler geometry for ray shadows

A Vulkan model can use a separate mesh for shadow, occlusion and diffuse
probe rays. The camera and raster shadow maps keep their own geometry.
Choose a cell size in model units and check the silhouette in motion.

```aether
proxy = geometry.mesh_decimate(core.model_mesh(figure), 0.03)
core.model_set_ray_mesh(figure, proxy)
```

The model owns the proxy. Give it a separate mesh and pass `null` to
restore full detail. Cloning the model also copies its proxy. Static
copies share the proxy through their instance transforms. A skinned
proxy uses the same joint indices and palette as the original and
refits each frame the figure is selected. It consumes one slot in the
existing skinned figure budget. Models outside the budget still cast
into the shadow maps.

Use an opaque model. One with a cutout or a transparent material, morphs or
an incompatible skin keeps the original geometry. The full mesh stays
resident for these cases. A model of several materials gives the probes
their mean, as it does without a proxy. With ray reflections on a static model is in the
structure twice, its proxy for the rays above and its own mesh for the
mirrors, which read its normals and UVs (#1993).

An instanced model's copies need no proxy for their distance. Each is met
at the level the camera draws it at (`core.model_add_instance_lod`), by
every kind of ray, and one hidden past its last distance is not met. So a
shadow agrees with the surface it falls on. A mirror loses nothing by it:
the way from the eye over the glass to a copy is at least as long as the way
straight to it, so no copy shows larger in a flat or bulging mirror than the
picture draws it. A stand-in (`core.model_add_instance_stand_in`), a picture
turned to the camera, is met as the mesh that casts its shadow.

![Balls of 6,000 triangles in distance levels of 120 and 30 over a smooth floor, drawn as far as 60 m: on the left the rays met all of them at full detail, on the right as they are drawn](images/ray-levels.jpg)

Over 9,600 standing copies of 20,000 triangles with two levels, at 1920x1080
on an RTX 4070 Ti, the shadow, occlusion and mirror rays take 0.14 ms where
they took 0.16 at full detail, and 0.09 with a proxy of 120 triangles, whose
second set of records adds 0.02 ms to the structure. The camera going by at
20 m/s has 40 records of 9,601 written a frame.

A custom proxy costs extra GPU memory. The original mesh's vertex
readback is unavailable while the ray pass poses only its proxy.

Run `AE3D_BENCH_RAY_PROXY=1 ./build/bench_skin` to compare the GPU rays
stage in alternating order. The camera draws the same 512 by 512 grid
in both cases. The proxy reduces the refit to a 128 by 128 grid driven
by the same 96 bones. This measures a synthetic grid, and the benefit
depends on how much of the scene's ray work goes into refits.

### What a texture takes of the device

On Vulkan a scene's texture of 256 by 256 texels or more is held in blocks
(#1562): BC7, 16 bytes for 4 by 4 texels, a quarter of the four bytes a texel
it took. A 4096 picture with its levels takes 22 MB in place of 89. The
device reads blocks as it reads any texture, and fits more of them in its
cache. UE and Unity hold a game's pictures so by default on a desktop; they
pack them when the game is made. A program's own picture, or one a player
brings, has no such step, so here the device packs it as it is taken up
(`ae3d.blocks`): the picture is sent as it always was, one compute kernel
makes the levels under it and another packs each, in the upload's own
commands, and nothing uncompressed is left. The program does not wait for it;
the device does the work before the first frame that reads the picture, about
23 ms for 4096 texels a side of pure noise, the worst there is, on an RTX
4070 Ti, and a quarter of that for each halving of the side.

- **What is packed**: the colours, and the normal, roughness and other maps of
  a material, a cutout's levels, a streamed texture and a ground's layers. A
  smaller picture stays whole (it would save 0.26 MB at most), as do HDR
  pictures, glyphs, masks written at run time, the HUD's pictures and a
  view's.
- **What it loses**: of 255, 0.7 on noise, 0.8 on a sky's gradient and 1.0 on
  stripes of three paints, by the mean square over the texels
  (`tests/test_blocks.ae`). Three kinds of block are written: one line
  through the colours for most, two with a shape between them for an edge or
  lettering, and one for the colours with another for the alpha where a
  ground layer's height or a leaf's edge goes its own way, which loses most:
  2.7 and 5.5 on noise in both at once.
- **Normals and single channels** are BC7 too, where BC5 and BC4 are the usual
  choice. BC5 takes the same 16 bytes and held the repository's normal maps to
  55 to 61 dB against BC7's 54 to 57, either under a step of 255; it keeps two
  channels, so every shader that reads a map would have to know which kind it
  reads. A normal map's alpha holds how rough the bumps are that a level no
  longer shows, 1 where it hides none; a map's own alpha is not kept.
- **To hold every texture whole**: `engine.set_texture_blocks(e, false)`
  before the run, or `AE3D_BLOCKS=0` for any program.
  `vulkan.texture_bytes()` is what the scene's textures take.
- **Where it does not happen**: OpenGL, a device that does not read BC (most
  phones), one that is the processor (lavapipe), and a texture whose levels
  are more than the device lets a kernel see at once.

The kernels are Aether `quote`s, made into SPIR-V and native Aether by
`tools/block_kernels_gen.ae`; run it after changing `src/ae3d/blocks`. Files
that hold blocks already (KTX2, DDS) are not read.

### How long a texture is held

A renderer reads a texture the first time a model it draws uses a material
that names it. It holds the texture while any of its models draws with
that material: its own material, or a group's (a group with none draws with
the model's). With the last such model it lets the texture go
(`Material.renderer_users`). A model added again later reads it again, and a
model whose geometry changed is uploaded again with the texture it had. A
world streamed past therefore keeps only the textures its near cells draw
with. Only what the renderer read from a path is its own to let go: an id
set with no path, such as a view's picture (`engine.view_texture`), stays
as it was set. `tests/test_texture_release.ae` holds this on both
renderers.

Before, OpenGL let a texture go once for every model taken out, though it
had read it once for the material. With two models sharing a material, the
first one out deleted the texture under the second, and a model put back
kept the deleted id. Vulkan never let a texture go.

### What a frame's draw count is

The draw count (`backend_draw_calls`, `engine.draw_calls`, `frame.stats`' draw
calls, the `draw_calls` a `*.budget.json` holds) is the scene's draws: each
draw of scene geometry, on either renderer. That is the models' draws (the
opaque and transparent passes, the depth prepass, a crowd's), the shadow
work's casters, the water, the sky's dome and the world's text. A pass of
the frame's own is not one: the scene's depth resolved or copied for the
passes that read it, the occlusion, the sky's capture and light, the
temporal pass, the reflections, depth of field, the bloom, FXAA, the
upscaler, the composite, a view's blit into the window, the HUD over the
finished picture and the pick pass. Those are counted on neither (#882):
on Vulkan a quoted pass (`vkframe.draw_quoted_with`) does not count, on
OpenGL the post passes do not. Until then each counted some of them: OpenGL
the reflections' pass, the temporal pass and the HUD, Vulkan the depth's
resolve and the occlusion's pass, which happen inside the scene, so each
renderer disagreed with the other by the screen passes that were on, and
zombie_street's 88 on both was two different 88s (OpenGL's reflections,
Vulkan's resolve). `tests/test_backend_parity` holds the count of a scene
with the occlusion, the temporal pass, the reflections and depth of field
each on and all on to its count with none, on both renderers, and the two
renderers to each other (7, a scene no renderer merges).

The count is of draws, not of work: OpenGL merges models a Vulkan frame draws
one by one (`test_backend_parity`'s merging case), so in a scene with such
models the two counts differ by the merging, and each renderer keeps a budget
of its own.

### What is at a pixel

`core.backend_pick(backend, camera, light, x, y, width, height)` answers what
the frame shows at a pixel: the model drawn there (its `id`), which of its
instances, the depth the scene wrote and the world point, as a `core.Pick`
(`hit` false for the sky and anything nothing is drawn at). The engine's
forms are `engine.pick` (an extra frame), and `engine.pick_ask` before a draw
with `engine.pick_read` in a behaviour's `late_update` after it, which is how
a loop that picks as the pointer moves costs no more than the pick pass.
`backend_pick_ask` and `backend_pick_read` are the same on a backend, and one
frame answers for as many as sixteen pixels. The editor selects by it, and
the agent channel's `frame.pixel` carries it as `pick` (docs/agent.md).

What space the pixel is in:
- **The engine's forms take a window point**, the cursor's space, so
  `engine.mouse_x` and `engine.mouse_y` go in as they are. The engine takes
  the point to the frame's pixel. On a display that scales (a Retina Mac)
  that pixel is twice the point; the render scale is the backend's to
  apply.
- **The backends' forms and `frame.pixel` take the frame's pixel**: the
  captured frame's, the size `engine.width` holds.

Before 2026-11-23 a point was passed through as a pixel, and on a Retina
Mac every pick read a spot halfway to the frame's top left corner.

**Reading without waiting.** Read in the frame that asked (in its
`late_update`, or `engine.pick`), a pick waits for the device to finish
that frame, a whole frame's work with the program stopped. A game that
picks as the pointer moves instead asks, then reads on the first frame
`engine.pick_ready(e, k)` is true: on Vulkan, two frames later, once a
later frame's start has waited for the answering one; on OpenGL, the next
frame. Read when ready, a pick costs no more than a frame with none
(1.70-1.77 ms against 2.8-3.0 ms read at once, in a light scene; in a
frame of 30 ms on the device, the wait was most of a frame). The pick pass
draws only the box round the pixels asked, a pixel spare, on both
renderers.

It is the scene's surfaces drawn again from the camera into a target that
holds ids instead of colour: ae3d.shaders.lit's `pick_vertex` and `pick_pixel`
(quote shaders, with the MSL), over the draw's own block, whose `Draw.pick`
is the model's id. So what a pixel answers is what the colour pass drew
there, not what a ray at the model's bounds would meet:

- a skinned figure is where its bones have carried it;
- an instanced model answers for the copy (`instance`), a point drawn from a
  stream of matrices;
- a cut model's far side, a wound's core and a cutout texture's clear texels
  are holes, and a blended surface counts where it is at least half opaque;
- a crowd, posed from its bank by phase, instanced or sorted on the device,
  answers with the crowd's model; a device crowd's figure is the row of the
  columns it was given nearest the point (`core.device_crowd_figure_at`), the
  columns read and not changed. The crowd's impostor tier is drawn as the
  quad it is.

A particle's points, a surface added over the frame (flames), the water and
world text (drawn after the pass) are no one's: a pick sees through them.
Crowds are picked (above). The water stays out on purpose: a boat or a
fishing cursor asks `water.simulation_height_at` on the CPU. The pass runs only in a frame that was
asked, before the scene pass, in the same command buffer; a frame that asks
nothing has no target, no pipeline and no draw. It draws at the scene's size
(the render scale applies), one sample, with the frame's jitter: the world
point is unprojected through the camera's unjittered matrix, so with the
temporal pass on it is within half a pixel of the surface.

### Views

A view is a camera drawn into a texture of its own, at a size of its own,
before the frame that shows it: `core.backend_view_new(backend, w, h)`, then
each frame `backend_view_render(backend, view, camera, light)` (the engine's:
`engine.view_new`, `engine.view_render(e, view, camera)`, or for a picture the
frame itself shows `engine.view_render_deferred`, which shares the window's
scene, below). A material shows it
(`engine.view_show`, `core.material_set_texture_id(material,
backend_view_texture(...))`) as paint: a monitor, a portal, a minimap on a
wall. A mirror shows it as its own light instead (`engine.view_show_light`,
`core.model_show_light(model, backend_view_light(...))`, #1546). Its
material emits the view's light as the view's scene pass left it, linear,
before the view's exposure and tonemap, and its own colour is black. So the
sun on it or behind it changes nothing, and the frame's exposure and tonemap
reach it once, as they reach the scene. Shown as paint, the same view read
94 of 255 in a quad turned to the sun and 30 in one turned away, against the
picture's 129; shown as light, both read 128 (test_engine_view). A mirror's
picture is its camera's flipped left to right, which the model's UVs give.
The view's light is Vulkan's; OpenGL keeps none and `engine.view_show_light`
returns false there. `backend_view_blit(backend, view, x, y, w, h)` draws it into a rectangle
of the window's frame instead, over the scene and under the overlay, asked
every frame it is wanted as the HUD's rectangles are: picture-in-picture, a
split screen's halves. `backend_view_pixels` reads a view back (RGBA, top row
first). The camera is the program's own, its aspect the view's.

A view is a frame in everything but the window, and it keeps what a frame
keeps of a camera:

- the temporal pass's history, the camera depth the occlusion and the
  reflection read, the clouds' history;
- with shadows on, its own cascades' shadow atlas and its own pair of lamps'
  atlases (the one the shader reads and the static layer under it), the
  lamps in them chosen by its own budget for its own camera, and the
  clusters its camera cuts the lamps into (a view's camera block is the
  camera set, set 1 of the scene's layout, of the frame slot it is drawn in:
  docs/aether_quote_design.md section 11);
- the matrices its motion vectors are made from and the jitter's count;
- its exposure (`backend_view_set_exposure`), which the window's adaptation
  does not follow.
- the levels of detail its camera has things at and the changes under way,
  for 16 views at a time (`core.lod_camera_take`). A view past them is drawn
  at the right levels for its eye and changes them at once, with no fade,
  until one of the others is freed;
- its own placement of each grass field the device places (#1553), so its
  camera's blades are its own and the window's frame keeps the ones placed
  for the window's camera. Placed once a frame for whichever camera asked
  first, a mirror's view drawn in the update left the window's lawn with the
  blades placed for the mirror (far plane 8 m): a fraction of them, each
  drawn larger. With its own, the window's frame is the same to the pixel
  with the view and without (test_grass).

**A small view costs what it shows** (#1553). A wing mirror is a quarter of
the window's lines and shows shapes, not detail, so four switches keep its
cost to what it shows:

- **Its instance levels go by its size.** A copy's level is chosen by its
  distance from the eye (`core.choose_levels`) times a scale the renderer sets
  as each frame begins: for a view, the window's pixels per unit of depth
  over the view's (the projections' vertical scale times each target's
  height), so a view 90 lines tall under a window 240 tall with the same
  field of view takes each copy to be 2.67 times as far and switches each
  level at that fraction of its distance. The window keeps 1, as authored.
  `core.camera_set_lod_scale(camera, s)` multiplies it for the camera, as
  Unity's LOD bias (the other way round) and UE5's per-view screen-size
  scale do: 2 is a level sooner as a level is twice as far, 0 or 1 is as
  authored. The scale is part of the frame's cached levels, so a view and
  the window never share a choice (test_instance_lod at a scale of 2: no
  copy coarser than twice its distance asks, and fewer at full detail;
  test_grass reads 2.67 for the view, 5.33 with its camera at 2, and 1 for
  the window).
- **It can be drawn without shadows.** `engine_view_set_shadows(e, view,
  false)` (`vulkan.renderer_view_set_shadows`) draws the view with no shadow
  passes of its own and holds no atlas while it is off; the window's stay
  on. Vulkan only, as the view's light is.
- **What it draws is chosen as the window's is.** A model on a render layer
  (`core.model_set_render_layer`) is left out of a camera that hides the
  layer (`core.camera_set_hidden_layers`), and the camera's far plane culls
  what lies past it (the frustum's sixth plane).
- **Its time is its own.** With the profiler on, a view's GPU stages are
  timed in sections of their own, `gpu view: <stage>`, beside the window's
  `gpu: <stage>`, so a mirror's cost reads apart from the frame's.
- **It does not make the window wait** (#1746). A view drawn from an update is
  a frame of its own on Vulkan, in one of two frame slots the views keep to
  themselves (`vkframe.FRAMES`, the window's `WINDOW_FRAMES` first). It waits
  for the window's frame before last, which the window's next frame would have
  waited for, so the two wait on the device once and the processor stays a
  frame ahead of it. Before, the window and the views took the same two slots
  turn about, and a frame with a view waited for the window's last frame to
  finish before it was recorded. What a frame leaves for the next is let go
  of, or written again, by the last frame known to be done
  (`vkframe.frame_done`, `vkhost.settle`), not by counting two frames back.
  With some hundreds of models before the window's camera (400, and 700 at
  3840x2160) and a small view that hides them (RTX 4070 Ti, FIFO at 144 Hz),
  a frame took:

  | | waits a frame | 1920x1080, ms | 2560x1440, ms | 3840x2160, ms |
  |---|---|---|---|---|
  | no view | 1 | 7.0 | 7.0 | 7.0 |
  | a view every frame, before | 2 | 9.8 | 10.6 | 9.8 |
  | a view every frame | 1 | 8.1 | 7.4 | 7.3 |

  Two rounds at 1920x1080 and one at the others, on a machine with other work;
  the two rounds were up to 0.5 apart. Where the device is the slower of the
  two, a frame gains nothing. A view's slot holds 512 draws' uniforms in place
  of the window's 4096, and what a crowd, a skinned figure's rays or a grass
  field keeps a slot is made the first time a view is drawn. `tests/test_view`
  counts the waits, and draws five views in a frame with a ball put elsewhere
  for each.
- **Drawn with the window's frame it shares the scene** (#1653).
  `engine.view_render_deferred(e, view, camera)` keeps the view for the
  start of the next frame the engine draws, as UE's scene captures are
  (`CaptureSceneDeferred`). The first camera of that frame prepares what
  does not depend on a camera: it sends the edits, chooses the levels and
  the poses for the nearest of the cameras, and builds the rays' structure.
  The other views and the window draw from it. A model that stands in no
  camera's rays is out of the structure as before; one near any camera is
  in it for all of them. What a camera sees stays its own: its cascades and
  its lamps' shadows, its lights' clusters, its grass, its culling. A view
  drawn in an update by `engine.view_render` is drawn of the scene as it is
  at that moment, so it prepares everything for itself and the window does
  it again: use that where a picture is wanted now, and the deferred one for
  a mirror, a monitor or a split screen. Asked for twice it is drawn once,
  from the camera asked for last; the camera is read when the frame is
  drawn, and must live until then. Where a crowd the device sorts is traced
  the cameras do not share, since its sort is a camera's.
  `tests/test_views_together` holds the pictures to those of
  `engine.view_render` to the bit, and counts the structures: three a frame
  for a window and two views on their own, one together.
- **What the frame shows can be asked** (#2071). `engine.shows(e, at,
  radius)`, in the pose phase, says whether a ball may be in any picture of
  the frame being made: in the window's camera's view or a view's drawn with
  the frame, by its shadow in either, or near a camera while reflections are
  traced. It is for work that is only worth doing for what is shown, as a
  figure's pose ([performance.md](motion/performance.md#not-posed-while-nothing-shows-it)).
  It says yes where it cannot tell. A view drawn in an update by
  `engine.view_render` is not known beforehand: `engine.on_view(e, run,
  state)` is told of it, with its camera, before it is drawn.
- **Its rays carry no probe records** (#1653). Only the window's frame
  traces the probes, so a frame of a view on its own builds its ray
  structure without them (`vkrays.set_frame_probes`); one that shares the
  window's scene draws from a structure that has them. A crowd's figures keep
  their custom index all the same: where no probe
  records are written, it names cut-out table entries held empty for them
  ahead of the models' entries, so a reflection that hits a figure finds no
  surface rather than another model's.
- **Its ray records are its own, and kept while it is not drawn** (#1693).
  The still models' records and the cut-outs' table are written into buffers
  that keep what their last frame wrote. The window and each view have two of
  each (`ae3d.vkviewring`), taken in the order that view is drawn, so a mirror
  drawn every second or third frame finds its records as it left them and
  costs the same each time. Before, the window and the views shared two
  buffers by frame slot: a view that missed a frame swapped which camera's
  records came to which, and both wrote every one again.
  `tests/test_view_rays` counts what is kept at every second and third
  frame, and moves a box while its view is not drawn; `tests/test_view_ring`
  holds, with no GPU, that no buffer is taken while a frame in flight may
  read it.
- **A still stream's ray records are kept while its copies stand where they
  are** (#1698). A new phase, colour or datum leaves them, and so does a draw
  count set to what it already is. A record is kept where it lies in the
  buffer, so the streams whose number of copies has stood for 300 frames are
  laid first, then those whose number changes, then the models drawn on their
  own: a tyre mark more, or a crate shown, no longer moves every stand and
  tree after it. A stream first seen counts as settled until its number
  changes. `perf rays` under `AE3D_PERF=1` says the records `kept=` and
  `written=` a frame. `tests/test_ray_records` holds each case.

The scene's settings are shared: the post chain, the shadow distance, the sky,
the models, the lights and the textures. A view does not run the probes (it
reads the window's volume where it is and the sky past it), is not upscaled,
and draws no overlay; it does not close the frame's models, so the window's
motion vectors do not lose the step a view drew. On Vulkan a view is drawn as
a frame of its own into images of its own: the module's frame variables
(ae3d.vktargets) are swapped for the view's while it is drawn
(`scripts/gen_view_swap.py` writes the swap and `tests/test_view_swap`
reads it against the module), and its final image is sampled as sRGB, so the
encoded values the composite writes are the light a surface shows. On OpenGL
the renderer's fields that belong to a camera are swapped (`GLViewKept`).
Its cost is what a frame's is, its memory the frame's targets and, while
shadows are on, its atlases: views are made for what is shown.

A view's atlases exist exactly while shadows are on for it, whenever that
became true, on both renderers (#878, #879, #880): a view made with shadows
on makes them on its first frame, `backend_set_shadows(backend, true)` makes
them for every live view, and turning shadows off lets every view's go (the
window keeps its own). A view made with shadows off holds no depth at all.
Their size is the window's scaled to the view (`rendering.view_atlas`): the
4096 square, or the cascades' atlas `AE3D_SHADOW_SIZE` sets, times the larger
of the view's width over the window's and its height over the window's, never
more than the window's and never under 1024 texels, where a lamp's face is
128 texels across and its shadow still resolves. A view half the window's
size has 2048-texel atlases, a quarter of the depth; a strip the window's
width keeps the window's. The shader reads a lamp's face from its atlas's
size, so the same lookup serves both. `gl.renderer_view_shadow_atlases` and
`vulkan.renderer_view_shadow_atlases` say what a view holds;
`tests/test_backend_parity.ae` draws a view under a lamp and under the sun,
with shadows turned on before the view is made and after, on both renderers,
and holds the rule to them.

## Camera depth

The camera keeps the near and far distances you set. Vulkan stores the near
plane at 1 and clears the far plane to 0. This gives distant surfaces more
precision in the floating-point depth buffer. OpenGL uses its conventional
range so the same scenes run on OpenGL 4.1.

| Camera attachment | Vulkan | OpenGL |
| --- | --- | --- |
| Near plane | 1 | 0 |
| Clear value | 0 | 1 |
| Nearest MSAA sample | Maximum | Minimum |

For a screen effect, test `camera_sky(d)` before treating a sample as a
surface. In a wet street, for example, a clear pixel near the horizon can
otherwise pass the road's height test and reflect the sky onto itself.
Pass the stored sample and the camera's matching inverse view-projection
to `camera_unproject` in `ae3d.shaders.depth`. Divide the returned xyz by
w for world position. For a perspective camera, reciprocal w gives forward
distance. Use `camera_behind` for occlusion comparisons.

Shadow maps keep their conventional depth. Public picking results still
increase with distance, so callers can keep their existing comparisons.

Run `bash build.sh tests/test_depth_precision.ae` and then
`./build/test_depth_precision` on Vulkan. Two overlapping planes stay
2 cm apart at 10 m, 2 km and 10 km. The test swaps which plane is closer,
keeps draw order fixed and checks every pixel with the prepass on and off.
A skipped run means the device could not be tested.

## Lamps

Every point and spot light a scene registers lights what it reaches, and
nothing else, wherever the camera is. The renderers used to light a frame
with the sixteen lights nearest the camera, so a street's lamps lit their
pools while the camera stood near them and went out as it walked away.

It works by clustered shading (`ae3d.lightgrid`, #468).
- **The grid.** Every frame the view is cut into 16 columns × 9 rows ×
  24 depth slices. The slices are logarithmic, so a cell is about as deep
  as it is wide at any distance.
  On Vulkan a view smaller than 1280 by 720 is cut by its pixels (#1750), a
  cell for every 80 across and down and no fewer than 4 by 3, so a mirror's
  or a probe's face's lamps cost by its size.
- **The lists.** Each lamp is listed in every cell its sphere of reach
  overlaps: the distance from the lamp's view-space centre to the cell's
  box against its reach, taken axis by axis. A pixel shades with its own
  cell's list, so its cost is the lamps near it, not the lamps in the scene.
- **The reach.** A lamp reaches where its attenuation falls to 1/64 of its
  value at the lamp, the fall-off the shader used to cut at, and its light
  fades to nothing over the last quarter of that distance, so a pool ends
  in a gradient.
  - That is far for a small light: `light_point` with a range of 4 m
    reaches 28 m, and every pixel within shades it.
  - `core.light_set_reach(l, metres)` ends its pool sooner, with the same
    fade over its last quarter, and the scene file keeps it as `"reach"`.
    A window's glow with its reach set to 4 m is listed in 26 cells where
    it was in 802 (`test_light_reach`); 0 gives back its fall-off's reach.
- **The layout.** The lamps (five vec4s each) and the cells' lists are
  built once on the CPU in one layout. Vulkan reads them as storage buffers
  at bindings 2 and 3 of the camera's set. OpenGL 4.1, which has no storage buffers, reads the
  same floats from two textures.
- **The rest.** The key light and any directional light reach every pixel
  and stay in the shader's small uniform array.
- **The shadow.** A lamp's record carries the slot of its own shadow, or
  -1 where it has none ([The lamps' own shadows](#the-lamps-own-shadows)),
  and the slots' data follows the lamps in the same buffer.

Held to numbers:
- `tests/test_light_grid.ae`, headless:
  - 20,000 points through the view, each checked against a street of 256
    lamps by brute force: of the roughly 800,000 lamp-point pairs in reach,
    none is missing from its cell's list, from either of two cameras;
  - a cell lists about 45 lamps where about 40 reach its points;
  - a build takes about 1.3 ms for 256 lamps set 4 m apart.
- `tests/test_lamp_clusters.ae`, 64 lamps down a street on both renderers:
  - the ground under a lamp reads the same from 25 m and from 120 m on one
    line to it, within 1.3 of 255 (on the old renderer it lost 58);
  - OpenGL and Vulkan agree there exactly;
  - the scene pass costs about 0.02–0.03 ms with 64 lamps and about
    0.08 ms with 256.

## Shadows

A light is shadowed by its own map and by no other light's. The key light,
when it is the sun or the moon, is shadowed in cascades; every lamp the
budget holds, the key light too when it is one, by a cube of its own
([The lamps' own shadows](#the-lamps-own-shadows)); the other directional
lights, the fills, not at all.

The key light's shadow is drawn in cascades (`ae3d.cascades`, #469). One
shadow map fitted around the camera and snapped on the world's axes slid by
fractions of a texel whenever the camera moved, so every edge crawled, and
past its distance there were no shadows at all.

- **The splits.** The view is cut in depth into four slices, out to the
  shadow distance (`engine.set_shadow_distance`), or as far as the scene
  reaches when none is set. The cuts are 95% logarithmic and 5% uniform,
  and the logarithmic cut runs from a metre out rather than from the
  camera's near plane, so the near slice is a few metres deep on any
  scene. Logarithmic from a tenth of a metre, its first cut fell under a
  metre out and needed a quarter uniform to be usable, and on a scene a
  kilometre deep the quarter made the near slice the depth of the scene
  over sixteen: on `examples/race_track.ae`, 1130 m deep, the near slice
  was 71 m and its texels about 7 cm, a car's shadow a staircase. It is
  now 19.6 m and 1.9 cm.
- **One map each.** Every slice gets a 2048-texel map in one 4096-texel
  depth atlas, two by two.
- **The fit.** Each map is fitted to the smallest sphere around its slice
  of the view. The view's angle does not change a sphere's size, so a texel
  stays the same size as the camera turns.
- **The grid.** Each map's origin is kept on its own texel grid: the
  world's origin, projected into the map, is moved to the nearest whole
  texel. As the camera moves the map moves by whole texels, and a shadow
  edge lands on the same texels whatever the camera does.
- **The casters.** A map's depth runs back toward the light as far as the
  scene reaches, so what stands between the light and a slice still casts
  into it. A caster is drawn into a cascade only where its shadow can land
  on what that cascade shades: its slice of the view and the band of the
  slice before that blends it in, put through the cascade's matrix and
  widened by as far as the shader reads from a receiver (the normal
  offset, up to 33.5 texels, and the filter's taps). Tested against the
  sphere's whole square instead, a street's casters went into three and
  four cascades each: `zombie_street`, its shadow reaching 18 m and its key
  lamp still drawn in cascades then, drew 339 calls where one map drew 255,
  and 250 with the test. Vulkan draws the casters kind by kind -- plain and batched,
  skinned, crowds, point streams -- each into every cascade in turn, so each
  pipeline is bound once.
- **The bias.** The shader reads a receiver off its surface by world
  lengths in its cascade's texels: along its normal by a texel, more as it
  turns from the light, and toward the light by as many texels as the
  filter's taps lie out. It used to subtract a fixed share of the map's
  depth instead, and that depth runs back as far as the scene does: on the
  1130 m track the share was most of a metre, every shadow within it of
  its caster was lost, and a car's shadow started a body's length from its
  wheels.
- **The seams.** The scene shader picks a pixel's cascade by its depth
  along the view and blends the next one in over the last tenth of each, so
  no seam shows where the texels change size.

Held to numbers:
- `tests/test_shadow_cascades.ae` puts a 6 m post under a slanting sun,
  with an 80 m shadow distance, on both renderers:
  - the shadow's edges, read in world metres from 1280×720 frames, stay
    within 1.5–2.3 cm over twelve camera poses moved in 13 cm steps and
    turned (a texel there is 1 cm). The previous renderer's edges wandered
    by 13 cm;
  - a post 59 m away still casts;
  - OpenGL and Vulkan put the edges in the same place;
  - the four cascades cost about 0.08 ms on OpenGL and 0.11 ms on Vulkan.
- `tests/test_engine_shadows.ae`: through the engine, a floating box's
  shadow darkens the ground under it by 42%, and lit ground beside it does
  not move.

### The lamps' own shadows

A lamp had no shadow map, and the shader multiplied every lamp's light by
the key light's shadow instead (#490). A wall in the moon's shadow went dark
under the lamp beside it; a figure lit by three lamps threw no shadow from
any of them; and a street whose key light was a lamp -- `zombie_street`'s --
was shadowed along one direction from the lamp to wherever the camera
looked, so every shadow swung as the camera moved.

Now each lamp the budget holds has a map of its own (`ae3d.lampshadows`):
- **The cube.** A lamp shines every way, so its map is the six faces of a
  cube around it, 90-degree perspective views of 512 texels, from 0.6 m out
  (the fitting the lamp hangs in casts nothing, as the rays stop the same
  distance short) to the lamp's reach.
- **The atlas.** The faces share one 4096-texel depth atlas, eight by eight:
  ten lamps a frame.
- **The budget.** The key light when it is a lamp, always; then the lamps
  whose light reaches into the view, those that give the camera the most
  light first, within 50 m of it (or the shadow distance, where that is
  further). Of lamps alike that is the nearest, in a hall whose every lamp
  reaches the camera too, where the first added had the maps (#2095). A lamp
  keeps its slot while it stays chosen. A lamp past the budget is not
  shadowed at all -- never shadowed by another light. Where the device
  traces, a lamp whose light lies wholly inside the rays' reach is left to
  the rays.
- **No shadow goes out in a frame.** The last fifth of the range fades a
  lamp's shadow out, and a lamp whose slot goes to another keeps it over
  eight frames, 0.13 s at 60 a second, while its shadow fades; the other's
  fades in over as many (`ae3d.lampbudget`). It takes 1.108 times the light
  to have another's slot, a twentieth nearer for two lamps alike, so an eye
  swaying between them does not pass it back and forth. A lamp put out, or
  out of view, gives its slot up at once. A new lamp has a free slot whole at
  once, and one that finds every slot taken is lit without a shadow while
  another's fades. `engine.camera_cut` starts afresh. The rays under
  `engine.set_ray_lamp_limit` go by the same rules, and where a lamp has some
  of a ray and a map both, its shadow is of both.
- **Judged by the picture.** A lamp's shadow is asked for, of the map or by a
  ray, where the light it gives shows: over 0.002 once exposed, 1.6 of the
  screen's 255 over black (`lightgrid.least_light`, `eye.least_light` in the
  shaders). It was 0.002 of the scene's own light, 100 cd/m2, and a room lit
  to 300 lx had no shadow from any lamp (#2098).
- **Which lamps cast.** A light that should never cast -- a window's glow, a
  fill -- says so: `core.light_set_shadows(l, false)`, kept in the scene
  file as `"shadows": false`. It is lit as before and gives its slot to the
  next lamp. `engine.set_lamp_shadow_limit(e, n)` keeps the brightest `n` at
  the eye (at most ten), for a scene of many small lamps whose faces cost
  more than their shadows give.
- **Spotlights.** A narrow headlight pointing along one cube axis needs
  one face. Both renderers test the outer cone against the face planes
  and keep every face the beam can touch, including shared edges and
  corners. A rotating spotlight can reuse an unchanged tile when it turns
  back. Point lights and cones with half angles of 90 degrees or more
  retain all six faces.
- **Caster visibility.** Both renderers visit each caster once per lamp
  when validating the six cached faces. One range test and three pairs of
  plane tests produce a six-bit mask. A caster on a seam can cover more
  than one face. Each face still hashes its static casters in draw order.
- **Atlas work.** Call `engine.lamp_shadow_stats(e)` to read the last
  main view. `lamps` counts occupied map slots. `static_faces` counts
  static layers redrawn, `copied_faces` counts tiles restored from those
  layers and `moving_faces` counts tiles with a dynamic overlay. The
  counts can overlap. A moving object leaving a tile can require one
  last copy with no new overlay. The counters start at zero.
  Use `engine.lamp_shadow_slot(e, lamp)` to find the slot a light used
  in that view. It returns `-1` if the light had no map. The slot can
  change when the budget, lamp intensity or visibility changes. In
  Nocturne, set `AE3D_SHADOW_STUDY=1` to see two lights share one slot.
  `AE3D_PERF=1` prints frame averages as `perf lamp_atlas`.
  In Night Line, press **L** to toggle platform lamp shadows and **H**
  for the counters. To start with both enabled, set `AE3D_NIGHT_SHADOWS=1`
  and `AE3D_NIGHT_STATS=1`. Use `AE3D_NO_RAYS=1` to isolate the atlas.
- **Two layers.** A single edit to a rigid model refreshes the affected
  static faces. If its world transform changes on consecutive shadow
  passes, the renderer removes its old shadow from the static atlas and
  draws it in the moving layer. When the transform settles, the model
  rejoins the static layer. A change of its shape where it stands counts
  as a change of its transform does (#2023): a mesh or a shadow mesh whose
  vertices are written, a morph weight set to another value. Copies of one mesh can batch separately in
  each layer, so a passing car can share geometry with parked cars. The atlas the shader reads is that
  layer copied up a tile at a time, with what moves on its own -- a skinned
  figure, a crowd, an instance stream whose instances changed this frame --
  drawn over the copy every frame it is there. An instance stream that
  stands still, a town's placed props, is the static layer's. It counted as
  moving, and every instanced prop in a lamp's reach was drawn into each of
  its six faces every frame: 40 instanced props among ten lamps drew 1,047
  calls a frame, 125 now (`benchmarks/bench_lamp_instances.ae`, M1 Pro,
  Vulkan; 11.5 → 10.6 ms a frame, the timestamped shadow stage 0.38 → 0.49
  ms, where Metal stamps only at pass edges). A lamp over a walking figure costs a copy and a draw a face, not
  its street again: `zombie_street` draws 87 calls a frame on OpenGL and 88
  on Vulkan, where the one map it had drew 255.
- **The lookup.** Each clustered lamp carries its slot; the slots' data --
  where the lamp stands, its reach, its shadow's strength and the six
  faces' matrices -- follows the lamps in the lights' buffer. The shader
  picks the face a point lies in from the lamp, moves the sample off the
  surface along its normal by a face texel at that distance (and more on a
  surface the lamp grazes), and compares depths in metres from the lamp,
  since a perspective map's depth crowds toward its far plane.

Held to numbers: `tests/test_lamp_shadows.ae`, offscreen on both renderers.
- A lamp that is the key light, over a box: the box's shadow ends at
  4.934-4.938 m from four camera poses, where the ray from the lamp past the
  box's top edge meets the ground at 5 m, less 1.25 cm for every centimetre
  the sample is lifted (4.945 m). The poses move it by 0.3 cm, under a
  texel (1.95 cm), and OpenGL and Vulkan end it in the same place.
- A lamp over ground in the moon's shadow gives it 91.75, as the same lamp
  gives open ground 91.75; the moon alone, the wall's shadow reads 41 there
  against 110 in the open.
- Of twelve lamps down a street, the ten nearest have a shadow; past the
  nearest lamp's post the ground reads 30 against 83 with the post casting
  nothing, past the farthest's (outside the budget) 73 against 73.
- A frame in which nothing moved draws no static layer; a post moved under
  a lamp draws two; a cube as an instance stream hung under a lamp darkens
  the ground behind it to 29 (77 without it) with no static layer drawn,
  and moved away leaves 77.04 against 77.04.
- Two props as a still instance stream: their faces are drawn as they
  settle (18 on both renderers), and not again the frame after.
- A lamp told to cast no shadow has no map and the next lamp has its slot,
  and a limit of three shadows the three nearest.
- `tests/test_ray_shadows`: the map path and the rays shadow the ground
  past the ball from a lamp alike (403 each, 598 with the ball casting
  nothing).

## Drawn into a host's window or image (#374)

A program that is not the engine's own window -- a toolkit's panel with
menus and inspectors around it, an app with passes of its own -- has the
frame drawn where it says, on both renderers.

**A window the host owns** (Vulkan). aether-ui's `native_view` is a panel the
toolkit lays out and never paints, and it hands out its platform handle.
Given before the backend starts, the frame is presented straight into it:

```aether
// kind: the panel's native_view_kind() -- 1 HWND, 2 NSView, 3 X11 Window,
// 4 wl_surface, 5 CAMetalLayer, 6 ANativeWindow; display: the X11 Display*
// or wl_display* (null elsewhere)
vulkan.set_native_window(kind, display, handle)
core.backend_init(&pass, null, w, h)      // no GLFW window
// the panel resized: the renderer's resize
core.backend_update_viewport(&pass, w, h)
```

The swapchain is the panel's size in pixels, the device is picked for
presenting to it, and nothing of GLFW is asked. A kind the platform has no
surface for, or a window given once Vulkan has started, is refused with the
reason in `vulkan.last_error()`. `tests/test_vk_native_window.ae`.

Android's `ANativeWindow` (kind 6) is taken where Linux is, as a `when` sees
Android as `"linux"`, and contrib.vulkan makes its surface only in an
Android build with Aether 0.979.0 or later. Ae3D does not build for Android
yet: every window and input here comes through GLFW, which has none, and
`build.sh` builds for the machine it runs on. Until a Vulkan-only build
without GLFW, packaged through aether-ui's APK tooling, runs a suite on the
emulator, kind 6 is accepted but unproven.

**An image the host keeps.** On OpenGL, `offscreen.target_create` and
`gl.renderer_set_target`, or a framebuffer the host has bound when the frame
begins (a toolkit's `GtkGLArea`, aether-ui's `gpuview`): the frame is drawn
into it and every bind of framebuffer 0 means it
(`tests/test_host_framebuffer.ae`). On Vulkan, a target on the renderer's
device, started offscreen:

```aether
core.backend_init(&pass, null, w, h)
t = vulkan.target_create(w, h)            // or target_wrap(image, w, h): the host's own
vulkan.renderer_set_target(r, t)          // another size is the frame's resize
core.backend_render(&pass, cam, light)
pixels = vulkan.target_pixels(t)          // or sample t's image; renderer_wait first off the queue
vulkan.target_destroy(t)                  // before backend_cleanup
```

The image is `TARGET_FORMAT` (RGBA8 unorm) and every frame leaves it in
`TARGET_LAYOUT` (transfer source). A frame's work is submitted on the
renderer's queue (`queue_family()`) when `backend_render` returns: work the
host submits to that queue after it is ordered after it; anything else
waits with `renderer_wait`. A host making its own image does it on
`device_handle()`, with colour-attachment and transfer-source usage at
least, and destroys it itself once the renderer has let go of it -- a target
destroyed while drawn into leaves the renderer on its own image at once. The
frame drawn into a target is not also copied out every frame, as an
offscreen frame is. `tests/test_vk_host_target.ae`.

## How it is put together

- **Aether never handles float32.** A model owns a native mesh holding
  interleaved position, uv and normal data and, when instanced, a native buffer
  of per-instance matrices. Aether's `float` is a C double; the columns the
  crowd systems walk are doubles and the GPU buffers are floats, converted
  once at upload.
- **The frame's uniforms go up once per program, not once per model.** Of the
  uniforms a draw needs, all but one are the same for every model in the
  frame. Draws that share geometry and a material -- its colour, its normal
  map and its numbers -- are merged into one instanced draw automatically
  (`core.set_draw_merging(false)` turns it off). A merged draw goes after
  every model drawn on its own, and sets everything it is shaded and posed
  by itself rather than keep what the draw before it left.
- **The frame allocates nothing.** `benchmarks/bench_frame.ae` runs the
  heaviest per-frame work two thousand times with no window: 578us to upload
  two hundred thousand instance matrices, under a microsecond each for
  transforms, camera, frustum and water, zero leaked bytes.
- **Only exposed voxels become instances**, and **the viewport readback is
  pipelined** (two pixel buffers, so the CPU never waits on the GPU; the editor
  runs a frame behind, anything comparing what it just drew takes the waiting
  read).
- **Vulkan links nothing.** The loader is opened at runtime, so a program built
  with the Vulkan backend still starts where no driver exists and says so.

