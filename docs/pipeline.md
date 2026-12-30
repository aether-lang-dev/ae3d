# The asset pipeline and the agent channel

How a scene gets from a Blender script to the frame, how every build holds it to a standard, and how a program drives the running engine. The [README](../README.md) is the short form; the protocol itself is in [agent.md](agent.md).

## The Blender pipeline

The zombie street is not a downloaded asset. `tools/blender/make_zombie_street.py`
builds the whole scene in a headless Blender: the terrace of buildings, the
street furniture, the road with its camber, the zombie as a skin-modifier
body over a 24-bone rig with a sculpted face, its clothes, the textures (generated with numpy,
brick and paving and dead skin and cloth, each with a normal map), and the
walk cycle, lunge and recovery as a footstep plan solved onto the legs.
`ae3d_export.py` then writes each object's geometry, material, animation and
occlusion beside a manifest the engine loads.

```bash
blender --background --factory-startup --python tools/blender/make_zombie_street.py -- --out resources/blender/zombie_street.blend
./scripts/export_assets.sh resources/blender/zombie_street.blend resources/blender/zombie_street
```

The car the street is driven in is the pipeline's too: `tools/blender/make_car.py`
builds a saloon at the scale of the street's physics -- the body lofted
from a side profile and narrowing toward the roof, the cabin's glass and
the roof as parts of their own, four wheels each with a hub, the lamps as
emissive blocks -- with a flaked red paint and a tyre's rubber from the
same texture generator, into `resources/blender/car`. `examples/street_drive.ae`
assembles it by name: the body is the chassis, the hull of its own mesh
its collider and the hull of the glass the cabin's; the parts ride on the
body; each wheel is a body of its own with its hub riding on it.

![The hero zombie walking a night street under a lamp, its shadow on the wet road](images/zombie-street.png)

*`tools/zombie_street.ae`: the same export as one figure, the rig the
engine is measured on. 225 objects, every surface textured to one texel
density, the figure one skinned surface with a face, and the wet road taking
the lamp.*

![The same street through Vulkan: the wet road mirrors the lit windows, the lamp and the figure](images/zombie-street-vulkan.png)

*The same rig through Vulkan, where the wet road is a screen-space reflection
of what is drawn: the windows, the lamp and the figure, mirrored. The march has
a thickness, so a figure reflects as a figure and not as a stripe; the critique
measures that the rows under its feet hold the feet mirrored, not the torso
smeared.*

### Cutout cards and two-sided surfaces (#1375)

A pine line on vertical cards, a fence, a sheet of foliage: the export
carries a clipped alpha and a two-sided material, so the game sets neither
by the piece's name.

- A Principled BSDF whose Alpha is the image's alpha clipped (the pattern
  glTF's exporter reads as `alphaMode: MASK`: Math `LESS_THAN` against the
  threshold, then `1 -` it, into Alpha; or `GREATER_THAN` straight in; or,
  before Blender 4.2, the material's Clip blend mode) is written as
  `alpha_cutoff <threshold>`, with `map_d` naming the image, OBJ's own word
  for an alpha from a texture. The loader cuts the surface where the
  texture's alpha is under it (`Material.cutout`), as `ae3d.gltf` does
  for MASK.
- Backface culling off is written as `double_sided 1` (glTF's
  `doubleSided`) on an open mesh: a card, a sheet, a plane, whose back is
  seen. A closed mesh's back faces never are, so it keeps culling: Blender's
  default material has culling off, and a solid drawn from both sides looks
  the same at twice the raster work.
- The Blended render method (Blender 4.2's `surface_render_method`, or
  `blend_method` BLEND before it; glTF's `alphaMode: BLEND`) is written as
  `alpha_mode BLEND`, with `map_d` naming the image (#1394). The loader
  gives the material its own blend (`core.material_set_blend`), so that
  part is drawn mixed over what is behind it by its texture's alpha, though
  its `d` is 1 and its model sets no blend: a fence's wire, a window's
  grime. A model's own blend (`model_set_blend`) still wins. Its
  Principled BSDF's own Alpha, where no image drives it, is written as
  OBJ's `d` (#1558): a clear pane, a 3 mm polycarbonate windscreen at
  0.14, drawn mixed by it. Under 1 only, so an opaque blend's file reads
  as it did.
- **Specular** (#1565): `Ks` is ae3d's specular, the reflectance at
  normal incidence over 0.04 (1 is an index of 1.5, as a material made
  in code has it). The exporter writes the Principled BSDF's own: from
  its IOR, ((n - 1) / (n + 1))^2 / 0.04, times twice Specular IOR Level,
  tinted by Specular Tint (before Blender 4, twice Specular). Blender's
  defaults are 1. The exporter is v6; v5 and before wrote 0.5, and every
  exported dielectric reflected half (rubber 0.38 of the same made in
  code). The repository's exported materials are re-exported.

- A sheet of thin round strands, a chain link fence or netting, whose picture's
  alpha is their cover seen square on, says which way they run with
  `strands 45 135`: degrees from the picture's U toward its V, one way or two
  (`core.material_set_strands`, #1467). It then covers what real wire would from
  each side: 3 mm wire 50 mm apart hides 12 percent of what is behind it face
  on, and 58 percent seen 7 degrees off its length, where the picture alone
  stays at 12. Written by hand, or by a game's own tool; the exporter does not
  write it.

OBJ has no words for these; `alpha_cutoff`, `double_sided`, `alpha_mode` and
`strands` are ae3d's, the first three named after glTF's, and other readers skip
them.
A material with none writes none and reads as before.

### Clear coats (#1387)

Car paint, a helmet's visor, lacquered carbon: the Principled BSDF's Coat
Weight and Coat Roughness (Clearcoat and Clearcoat Roughness before
Blender 4.0) are written as `Pc` and `Pcr`, the PBR extension's words for
them, as Blender's own OBJ exporter writes them. The loader reads them as
the material's clear coat (`material_set_clearcoat`, glTF's
`KHR_materials_clearcoat`), so the paint arrives lacquered rather than
satin. A material with no coat writes neither and reads as before.

### Roughness and metallic from an image (#1476)

A Principled BSDF whose Roughness or Metallic is fed by an image, such as a
paint whose roughness varies a few percent so its highlights break up, is
written with its images packed into one picture beside the material, laid
out as glTF's metallicRoughnessTexture: G the roughness, B the metallic, R
and A 1. The .mtl names it `rough_metal_map`, and the scalar each image
stands in for is written as 1 (`Pr 1`, `Pm 1`), since glTF multiplies the
two and Blender ignores the scalar with the input linked. A channel with no
image of its own is 1, which its factor then scales. The loader reads the
picture as the material's roughness map (`material_set_roughness_path`).
`rough_metal_map` is ae3d's own keyword: the PBR extension's `map_Pr` and
`map_Pm` are one grey picture each, which the engine does not read
separately. A material with no image writes none and reads as before.

### A set that arrives lit (#1233)

A Blender set's emission and lights come through the export, in physical
units, so a game loads a lit set and places no light by name:

- A Principled BSDF's Emission Color times its Emission Strength is written
  as the material's `Ke` (and an image on the colour as `map_Ke`), as
  Blender's own OBJ exporter writes it: radiance in W/m^2/sr. The engine
  reads it as `Ke * 683` cd/m^2 of emissive (times `SKY_PHOTOMETRIC`, the
  engine's radiance a cd/m^2): a fluorescent tube's strength of 20 is 13,660
  cd/m^2, about a real tube's.
- Every light object goes into the manifest's `lights`, in the engine's
  frame, converted as Blender's glTF exporter converts (683 lm/W): a point's
  or a spot's watts spread over the sphere, `W * 683 / 4 pi` candela; a
  spot's cone its half size, whole within `(1 - blend)` of it; a sun's W/m^2
  `* 683` lux; an area light, the nearest the engine draws, a Lambertian
  emitter, `W * 683 / pi` candela at its normal, as a spot with a
  hemisphere's cone -- or, longer than it is wide, a row of up to eight such
  spots along it sharing its light (a strip). A light's custom distance is
  its range.
- `assets.manifest_load_lights(m)` makes them, the caller's to add and free:
  `core.light_point_photometric`, `light_spot_photometric` and
  `light_directional_photometric`, whose light falls as the inverse square of
  the distance and whose pool ends where it falls under a tenth of a lux.

`tests/fixtures/lights.blend` (`tools/blender/make_lights_fixture.py`), a pit
garage's bay with an emissive strip, an area light under it, a point and a
spot, is exported into `tests/fixtures/exported_lights`;
`tests/test_blender_lights.ae` holds each value to Blender's through the
conversions and draws the bay at night on Vulkan: dark without its lights,
its floor lit with them and the strip glowing.

What makes the pipeline usable by a program rather than a person:

- **The export is deterministic.** Blender is not: regenerating a scene gives
  a different triangulation and polygon order. The exporter makes its output a
  function of the geometry (canonical diagonals and winding, sorted triangles
  and vertex tables), so two `.blend` files built from the same script export
  byte-identical assets.
- **The build says what the animation is.** Timeline markers (`gait`,
  `gait_end`, `lunge`, `recover`) go into the manifest, and a scene asks for
  them by name: the crowd loops exactly one gait cycle, which repeats without a
  seam, instead of hard-coding a frame range.
- **The engine paints its own skies and ground.** `tools/make_sky.ae` writes
  the desert's afternoon sky, the city's night sky (moon, stars, the town's
  glow at the horizon) and a tiling sand texture from the engine's own noise
  through its own PNG writer -- no downloads, no second language.
- **Textures can be looked at without Blender.**
  `py tools/blender/preview_textures.py brick out/brick.png` renders any
  generator to a PNG (within ~2% of what Blender exports), so a texture is
  tuned by looking at it and a change is verified rather than trusted.
- **Bezier easing is preserved and checked.** The exporter converts Blender's
  curves to cubic segments and records what Blender evaluated them to;
  `tests/test_assets` holds the engine to it (currently within 1.4e-4).
- **Coplanar faces are caught at export.** `tools/check_coplanar.ae`
  reads the exported scene back with its transforms and reports any pair of
  faces sharing a plane, which is what z-fighting is; `ci.sh` runs it on every
  exported scene.
- **A window pane faces the street.** A pane is one sheet drawn from its
  front, so one facing into its building is culled and the window is a hole
  onto the hollow shell behind it. `make_zombie_street.py` winds each pane
  to face out and keeps that winding (`_finish(wound=True)`: the normals
  recalculated over a set of loose sheets in one plane faced 222 of 346
  pane triangles in, #478); `tools/check_panes.ae` reads an export back and
  counts the pane triangles facing into their building, 0 wanted. The
  committed street predates the fix until it is rebuilt in Blender and
  exported.

- **The crowd's pictures are baked by the engine.** `./build/bake_impostor
  <manifest> <figure>` draws the figure the way the crowd draws it -- its
  gait baked in place, one instance at the origin -- from eight angles by
  eight frames of its walk, and writes `impostor_<figure>.png` (its
  albedo), `impostor_<figure>_normal.png` (its normals) and a `.json` with
  the grid and the metres a cell spans, beside the export. `zombie_city`
  draws every zombie past `AE3D_IMPOSTOR` metres from them; `ci.sh` rebakes
  one on every build and holds it to every cell filled. A change to the
  figure or its walk in Blender is a re-export and a rebake, both scripts.

- **What stands in for a still model far off is baked from its glTF.**
  `./build/bake_far oak.glb` writes `oak_far.png`, `oak_far_surface.png` and
  `oak_far.json`, on the processor alone, so a build machine with no graphics
  makes them ([rendering.md](rendering.md#impostors-of-still-models)). A
  change to the model is a rebake.

### Holding the scene to a standard

Two programs run on every build. `tools/measure_scene.ae` asks the engine
what it drew; `tools/critique_scene.ae` asks whether it is any good, which a
screenshot cannot answer:

```
critique_scene: the scene meets every standard
  ok   no surface is softer than a texel every four millimetres (607, wanted 256)
  ok   every surface big enough to stand next to has a normal map (0 without)
  ok   the figure carries the geometry a figure needs (27408 triangles, wanted 20000)
  ok   the street has its lamps and windows alight (88 cells over 0.55, wanted 3)
  ok   and lit in pools rather than flooded flat (7% of the frame burns that bright)
  ok   no foot sinks through the road (the lowest foot is +0.116, allowed 0.030)
  ok   a planted foot stays planted (worst 0.000 m in a frame, allowed 0.025)
  ok   the strike reaches past anything the walk does (0.138 m past the walk, wanted 0.120)
  ok   the shoulders follow the hips rather than turning with them (best alignment at a lag of 2 frames, wanted at least 1)
```

`tools/ae3d_bench.ae` records what a frame of the scene costs (draws,
triangles, program and material binds, GPU pass times) in
`resources/zombie_street.<backend>.budget.json`; a build that draws one more
triangle than the record fails until the record is deliberately re-taken with
`--record`.

The crowd scene logs everything it decided under `zombie_city[diag]`: the
crowd's tiers and triangle counts, the walk the bank carries and the speed it
sets, every light, the shadow and fog settings, the camera, each tile's props
and tint, each material's texture and normal map with the GPU id it resolved
to, and a per-60-frame check that no zombie ever moved further than it can
walk. The knobs it exposes (`AE3D_VIEW`, `AE3D_CAMX/Y/Z`, `AE3D_CROWD`,
`AE3D_NEAR`, `AE3D_MOON`, `AE3D_LAMP`, ...) are how the scene
is swept from many camera positions and lighting states, because a single
still is blind to a zombie vanishing on a zoom or a shadow sliding with the
camera.

`scripts/contact_sheet.sh <scene> out.png` renders a scene's default view, a
low grazing view and a view toward the sun, on both backends, and lays the
six frames out as one picture (`tools/montage.ae`). One camera flatters a
scene: a sea that reads as water from the shore reads as stripes from a low
one, and a cloud that reads as a cloud looking up reads as a die looking
toward the sun. The sheet is what a look is judged from; a detail on it is
judged at full size with `tools/crop.ae` (a region of a frame, by pixel),
and in numbers with `tools/probe_image.ae` (the mean colour and greyness of
each band of a frame, and what moved between two).

## Models from anywhere: glTF

![The Khronos Fox walking on a floor, its shadow under it](images/gltf-fox.png)

The pipeline above is for scenes built here. A figure from anywhere else --
Mixamo, Sketchfab, a Quaternius pack, another engine's export -- comes in
through `ae3d.gltf`, which reads glTF 2.0 (`.gltf` with its `.bin` beside
it, or `.glb`) into the same models, skeletons and clips the pipeline
produces:

```aether
scene = gltf.load("Soldier.glb")
i = 0
while i < gltf.primitive_count(scene) { engine.add_model(e, gltf.primitive(scene, i)) ; i = i + 1 }
gltf.play(scene, "Walk", engine.animations(e) as *Registry, true)
```

Use `gltf.instantiate(scene)` for another instance of the same loaded asset.
A fresh instance starts at the file's rest pose even if the source is playing
an animation. Each instance owns its nodes, skeletons, morph state and
springs. Immutable meshes and file clips stay shared until the last owner
releases them. Runtime additions such as extra clips stay on the scene that
received them. Destroy each standalone scene with `gltf.scene_destroy` in
either order. Call `gltf.load` again to read changes on disk.

For an engine object, `figure.from_scene(e, name, scene)` creates and owns
its own instance. The caller still owns the source scene.

Every node is a model placed by its TRS (or its matrix, decomposed) and
parented as the tree says; every mesh primitive is a model of its own, with
position, normal, texture coordinate, joints and weights; a material's base
colour, metallic, roughness, base colour texture and normal map; every skin
a skeleton over its joint nodes with the inverse bind matrices the file
gives (a skinned primitive stands at the origin and is placed by its
joints alone, as the format's rule says); every animation one clip per node
it drives, named `<animation>:<node>`, STEP, LINEAR and CUBICSPLINE alike.
Images embedded in a `.glb`'s buffer views or written as base64 `data:` URIs
are decoded (by what the bytes are: PNG, JPEG, TGA, BMP) and registered under
`<file>#image<n>`, a name any texture path resolves; a buffer may be a
`data:` URI too. A file's images decode together over the engine's job pool
(#1378), before its materials ask for them, so a load costs about its
slowest image rather than the sum: a pine of a 2048² PNG atlas and six 1k
JPEGs from 200 ms to 121 ms on 24 threads. Images beside a `.gltf` decode
over the pool too (`core.preload_images`). Decoding across files loaded
together, and GPU-compressed textures, are #1385. A sparse accessor (#868) is made whole as it is opened, the
base values (zeros with no buffer view) with the sparse elements written over
them, so positions, normals, UVs and indices alike come out substituted; one
that names an element it lacks is refused whole, with a warning. Morph
targets (#910) are read onto each primitive's model (`core.model_morph`, an
`ae3d.morph` set): their POSITION, NORMAL and TANGENT offsets, named by the
mesh's `extras.targetNames`, drawn by the node's weights (its own `weights`,
else the mesh's), which a weights animation channel plays (`anim.WEIGHTS`);
both renderers morph a mesh on the GPU before skinning it, the active
targets only, and a rig carries the weights as pose curves
(`pose.add_morph_curves`) that takes, blends and the animator treat as they
do the joints. `ae3d.face` maps a head's targets onto ARKit's 52 shapes by
name and blinks it. A material's `KHR_materials_emissive_strength`,
`KHR_materials_clearcoat` (#1232), `KHR_materials_anisotropy` (#1675),
`KHR_materials_ior` and `KHR_materials_specular` (#1721: what a surface
reflects head on by factor and colour, and at a grazing angle by the factor,
with the two textures of them, #1829) are read, and `KHR_lights_punctual`'s
lights (#1233) become lamps in physical units where their nodes put them
(`gltf.light_count`, `gltf.light`): a point's or a spot's intensity is
candela, a directional's lux, a spot's cone its inner and outer angles,
each shining down its node's -Z. What is not read -- cameras -- is named in
the scene's warnings, and the rest of the file loads. The palette holds ninety-six
bones, which is a Mixamo rig with its fingers. `examples/gltf_viewer.ae`
frames any file on a floor -- every vertex, skinned, over sixteen points of
the clip it plays, filling 55% of the frame's height from a three-quarter
view (`engine.frame_points`), a hundred-unit fox and a centimetre arm alike
-- and plays one of its animations;
`tests/test_gltf` holds the loader to a two-bone arm it can do the
arithmetic for, to the Khronos Fox, and to a square written with sparse
accessors and `data:` URIs and as a `.glb` with two embedded PNGs
(`tools/make_gltf_gaps_fixture.ae`).

A figure from a file joins a crowd the way the pipeline's zombie does:
`gltf.bake_bank(scene, "Walk", 48)` plays the named animation over the
first skin and strikes its poses into a pose bank in place (the root's
travel taken out and recorded, `gltf.bake_root` naming a Root or Hips
joint, else the skin's first), and every skinned primitive of the file,
instanced with `model_set_pose_bank` and its phases, is posed in the
vertex shader from the bank exactly as the zombie's tiers are. The
primitive stands at the origin with no transform of its own -- the bank's
palette carries the rig's placement and scale, the instance stream the
crowd's -- and the file's facing (+Z for glTF, +X for the pipeline) is
added to the crowd's headings when they are uploaded.
`examples/gltf_crowd.ae` walks any figure over a field in the zombie's
three tiers (`AE3D_CROWD`, `AE3D_ANIM`, `AE3D_FACING`, `AE3D_NEAR`,
`AE3D_IMPOSTOR`), laid out in the figure's own measure -- its size read off
every vertex of every pose of its bank, the field, the spacing, the pace
and the bands scaled to it -- and framed from a raised three-quarter view
that follows the horde as it walks: the file's meshes near, the same decimated by
`mesh_decimate` past the near band, and past the impostor band the
picture `tools/bake_impostor --gltf figure.glb Walk` writes beside the
file from the file alone, the figure turned to face +X so the atlas's
first column is its front the way the crowd turns it. A hundred thousand
of a fifteen-part Quaternius figure run at 130 fps hidden, sorted on the
device, every part with its own indirect command. `tests/test_gltf_crowd`
bakes the Fox's walk and draws thirty of it as one instanced draw.

## A figure in a scene

`ae3d.figure` makes a glTF figure one game object. Its meshes and bones hang
under the object's model, an empty group, so moving, turning or scaling the
object carries the whole figure. A clip plays by name, at a speed, looping or
not, advanced by the engine's update like any script:

```aether
fox = figure.figure(e, "Fox", "assets/fox.glb")
behaviour.object_set_position(fox, core.vec3(3.0, 0.0, 0.0 - 2.0))
figure.play(figure.figure_of(fox), "Walk", 1.0, true)     // clip, speed, loop
figure.set_time(figure.figure_of(fox), 0.25)              // scrub
```

A scene file records a figure as its group's `"figure"` record:

```json
"figure": { "gltf": "assets/fox.glb", "clip": "Walk", "speed": 1, "loop": true, "time": 0.28 }
```

The figure's own meshes are left out, since they come from the file. A scene
read back makes the figure again with `figure.attach(e, object, path)` on the
group it gave back. `figures_free(e)` frees the files after the engine that
drew them.

`tests/test_figure.ae` checks the round trip. It saves a walking fox and an
arm bending at half its pace, reads the scene back, and makes both again.
The file holds three models, the ground and the two groups, and none of the
figures' meshes. The records keep the clip, speed, loop and time. Made
again, every bone's pose is within 4.5 µrad and 1.3 millionths of the
figure's size, the time's six printed digits, on Vulkan and on OpenGL.

## Driving it from a program

An engine started with `AE3D_AGENT` answers questions about itself over a
JSON protocol on loopback: read the scene, change it, seek an animation, hold
a frame still, read the pixels it produced, and trace a model from the Blender
object it was authored as to the pixels it landed on:

```bash
AE3D_AGENT=7911 ./build/zombie_street &
./build/ae3d_agent --port 7911 trace.model object=Zombie_Body
```

```json
{ "name": "Zombie_Body", "ok": true, "stages": [
  { "stage": "source",     "detail": { "blend": "zombie_street.blend", "id": "a0612e051dc3f268" } },
  { "stage": "asset",      "detail": { "mesh_file": "Zombie_Body.obj", "exported_vertices": 11895 } },
  { "stage": "mesh",       "detail": { "triangles": 23680, "matches_export": true } },
  { "stage": "node",       "detail": { "index": 174, "visible_flag": true, "position": [0, 0, 0] } },
  { "stage": "visibility", "detail": { "in_frustum": true, "in_front_of_camera": true } },
  { "stage": "pixels",     "detail": { "region": { "x": 383, "y": 143, "width": 469, "height": 469 } } }
] }
```

Each stage is checked in order and the first one that fails is named, which
separates half a dozen bugs that otherwise share the symptom "I cannot see
it"; the last stage reads the frame rather than reasoning about it. The same protocol runs inside Blender
(`tools/blender/ae3d_agent_server.py`), so one client drives the modelling
tool and the engine. The protocol is documented in [agent.md](agent.md).

