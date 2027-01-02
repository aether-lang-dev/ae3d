# A program's own hooks in the lit shaders

A program can put its own code into the scene's lit shaders: a vertex hook
that moves a model's vertices and turns their normals, uvs and tints, a
surface hook that changes what the lit pass is about to light, a shadow
hook that places the key light's shadow lookup and a water depth hook that
sets the depth for rain waves at each pixel. All are
written in Aether with `quote`, as a screen pass is
([screen-pass.md](screen-pass.md)). The vertex and surface hooks may capture
values and textures. A field of wheat drawn as instances is the case they were made
for: each clump bent away from whatever walks through it, its ripeness,
growth and whether it is cut read from its instance's own data
([below](#each-instances-own-data)), its heads given a sheen on the crests of the
gusts, and the rest of its lighting, shadows, fog and pick the scene's.
`examples/wheat_field.ae` is that field ([below](#the-example)). A hook
that captures a `lithooks.WorldPushers` is handed the world's pushers by the
engine, as the wheat's are ([pushers.md](pushers.md#in-a-programs-own-hooks));
the one below carries pushers of its own instead, to show a captured struct.

```aether
wheat(push: Pushers, bend: float, tint: vec3, sheen: float, straw: Texture, aside: vec3) -> *LitHooks {
    return lithooks.hooks("wheat") {
        vertex() quote | v: HookVertex | {
            shift = splat3(0.0)
            i = 0
            while i < 12 {
                if i >= push.count { break }
                shift = shift + pushed(v.position, push.at[i], push.strength)   // a @quotable helper
                i = i + 1
            }
            standing = 1.0 - v.data.x                                           // the instance's own: 1 for a cut stalk
            lift = vec3(0.0, v.data.y, 0.0)
            return HookVertex { position: v.position + shift * (bend * standing) + lift, normal: v.normal, uv: v.uv,
                                colour: v.colour, paint: v.paint, local: v.local, origin: v.origin,
                                extras: v.extras, eye: v.eye, time: v.time, wind: v.wind, data: v.data }
        }
        field("push", "at", offsetof(Pushers, at))
        field("push", "count", offsetof(Pushers, count))
        field("push", "strength", offsetof(Pushers, strength))
        surface() quote | s: HookSurface | {
            glow = tint * rgb(texture(straw, s.uv)) * sheen + vec3(s.data.z, 0.0, 0.0)  // a red of the instance's own
            return HookSurface { albedo: s.albedo, normal: s.normal, rough: s.rough, metal: s.metal, occlusion: s.occlusion,
                                 emissive: s.emissive + glow, alpha: s.alpha, position: s.position + aside, uv: s.uv,
                                 colour: s.colour, eye: s.eye, time: s.time, data: s.data }
        }
        shadow() quote | k: HookShadow | {
            return HookShadow { position: k.moved, face: k.face, moved: k.moved, normal: k.normal, data: k.data }
        }
    }
}
```

This is `tests/lib/wheathooks`. `lithooks.hooks(name)` makes the hooks and
runs the block after it. `vertex()`, `surface()`, `shadow()` and `water_depth()` take the quotes, and
`field()` places a field of a struct the last of them captures, as
`gpu.capture_field` does. Any of the hooks may be left out; the scene's own
is used in its place. The same can be written with plain calls, the hooks
given first: `h = lithooks.hooks("plain")`, then
`lithooks.surface(h) quote | s: HookSurface | -> s`.

A model is drawn with them by `lithooks.attach`, its hooks' textures named
in its block, on either backend:

```aether,fragment
lithooks.attach(stalks, wheat(push, 1.0, tint, 0.5, straw, splat3(0.0)), wheathooks_spirv.wheat()) {
    hook_texture(lithooks.SURFACE_HOOK, 0, straw_texture)    // engine.texture_new's, a loaded texture's
}
```

and the program changes what they capture between frames through the hook
(`gpu.set_float(lithooks.vertex_of(h), "bend", 2.0)`, `gpu.capture_struct`
for a struct's cell), as below.

## What a hook reads and writes

The lit shaders call four `@quotable` helpers of `ae3d.shaders.lit`.
`vertex_hook`, `surface_hook` and `shadow_hook` each return the struct they
receive. `water_depth_hook` returns the depth in metres. A hook takes the
place of one helper and has its signature. Every field of a struct literal
must be set, as GLSL's constructors need.

`HookVertex`, in the world, before the wind:

| Field | What it is | Written back |
|---|---|---|
| `position` | the vertex, posed, placed by the model or its instance | yes: where it is drawn, in every pass |
| `normal` | its normal in the world | yes, in the lit pass and the pick |
| `uv` | its uv | yes, in the lit pass and the pick |
| `colour` | its tint: the instance's colour times the mesh's own | yes, in the lit pass |
| `paint` | the mesh's own colour (ones where it has none) | no |
| `local` | the mesh's vertex, posed | no |
| `origin` | where the model or the instance stands | no |
| `extras` | the instance's engine numbers (`lit.hook_extras`): a point's alpha, life, turn and stretch; for a mesh, its instance's colour (white where it has none: a model with no instance colours, or no instances) and its opacity (1 where none), alike on OpenGL and Vulkan | no |
| `eye` | the camera | no |
| `time` | the wind's clock, in seconds | no |
| `wind` | the wind: its direction's x and z, its strength, its gusts | no |
| `data` | the instance's own four numbers, the program's (`core.model_set_instance_data`, [below](#each-instances-own-data)); zero for an instance with none, a model with no instances, or a point | yes: in the lit pass, to the surface hook as `HookSurface.data` |

The vertex hook runs in the lit pass, in the depth pass (the shadow's
casters and the depth prepass) and in the pick, so a model's shadow and its
pick are where it is drawn. In the lit pass it runs twice a vertex: for this
frame and for the last, with `position` and `time` the last frame's, so
what moves by `time` has its motion vector. The wind sways what the hook
returns. Where the hook leaves `position` as it was, the clip position is
the one the matrices made, to the bit. The depth pass reads the mesh's uv
for a cutout, not the hook's.

`HookSurface`, about to be lit:

| Field | What it is | Written back |
|---|---|---|
| `albedo` | the material's colour, its texture, its tint, its layers and decals | yes |
| `normal` | the normal in the world, normal map and all | yes |
| `rough`, `metal` | roughness and metallic | yes |
| `occlusion` | how much of the sky the surface sees by its bakes, the mesh's times its material's map: 1 all of it | yes: what the sky's and the probes' light on it is scaled by, diffuse and reflected, and no light's (#1912). A road under a car that knows where the car is lowers it there, and keeps the sun beside it. Where the rays measure the sky (`engine.set_ray_occlusion`), the darker of the two counts |
| `emissive` | a light of the surface's own, added after the lighting and before the fog (none as given) | yes |
| `alpha` | the texture's alpha | yes: times the material's, as the texture's was |
| `position` | where the pixel is | to the shadow hook alone, as `HookShadow.moved`: it does nothing unless a shadow hook reads it |
| `uv` | its uv | no |
| `colour` | its tint | no |
| `eye` | the camera | no |
| `time` | the wind's clock | no |
| `data` | what the vertex hook wrote to `HookVertex.data` (the instance's data where it left it), interpolated across the triangle as a varying is: a value the same at its three corners arrives as it was, to a rounding | to the shadow and water depth hooks |

`HookShadow`, the key light's shadow about to be looked up:

| Field | What it is | Written back |
|---|---|---|
| `position` | where the pixel is on the mesh | yes: where the shadow is looked up, in the light's map, in a key lamp's cube and by the sun's rays |
| `face` | the way the mesh faces there, in the world: the interpolated normal, not the normal map's | yes: the way the lookup is lifted off the surface |
| `moved`, `normal`, `data` | the `position`, `normal` and `data` the surface hook gave back | no |

The shadow hook captures nothing: what it needs of the program's, the surface
hook works out once and hands on in those three. Hooks with none have their
shadow looked up where the mesh is, whatever position their surface hook
gives back, as before there was one. A hook that moves the lookup is a flat
stand-in for a surface that is not flat (an impostor's sheet, [rendering.md](rendering.md#impostors-of-still-models)):
its shadow falls where the surface it stands in for has it. What is drawn
does not move with them: the pixel's depth, the fog in front of it, its
reflections, the clouds' shadow, the lights' distance and the shadows of the
lamps that are not the key light go by where the mesh is. To move those,
move the vertex.

A section's cap (a cut model's inside) is not hooked. A soft particle that
does not glow of itself (smoke, dust, spray) is lit as a cloud, which has no
face: the `normal`, `rough` and `metal` its surface hook returns change
nothing, no shadow hook is asked where its shadow is, and the rest of what the
surface hook returns counts.

A hook may call `@quotable` functions (its own, or the lit module's) and
`ae3d.shaderlib`. Its loops are bounded by a constant, as a shader's are.
What it captures:

- values: `float`, `int`, `bool`, `vec2`, `vec3`, `vec4`, `mat4`;
- structs of those and of fixed arrays of them, each field placed with
  `field()` (twelve pushers are a `vec4[12]` in a struct);
- `Texture`s, at most `lithooks.MAX_TEXTURES` (7) a hook.

Not a `Floats` or `Ints` buffer, and not an array of structs: `set_hook`
refuses them, saying which.

### Standing water

To draw pools of different depths with one instanced model, reserve the
first component of its data for depth in metres. Here the albedo texture's
alpha marks the shallows at each pool's edge.

```aether,fragment
import ae3d.shaders.lit (HookWater)

pools = lithooks.hooks("pools") {
    water_depth() quote | w: HookWater | -> w.data.x * w.alpha
}
core.model_set_instance_data(m, index, metres, 0.0, 0.0, 0.0)
```

Attach the hooks as above. Regenerate both lit fragment stages when the
hook changes. The hook is part of `lithooks.hash`. Changing instance values
reuses those stages.

`HookWater.depth` is the material's depth, the default result. `uv` is the
surface UV. `alpha` starts with the texture sample's alpha before material
and instance fades. A surface hook can change `alpha` and `data` before
the water depth hook reads them. The water depth hook takes no captures.
Only the rain waves on a wet surface use the result. A depth of zero
leaves the ordinary film response. The hook leaves opacity unchanged.

## Each instance's own data

A mesh instance carries four numbers of the program's own, which the
engine never reads and the hooks read as `HookVertex.data`: what a farm's
crops carry as instance attributes, a clump's ripeness, growth and
whether it is cut. In the builder:

```aether,fragment
lithooks.per_instance(field) {
    k = 0
    while k < count {
        instance_data(k, ripeness(k), growth(k), 0.0, 0.0)
        k = k + 1
    }
}
```

`instance_data(k, x, y, z, w)` is named in `lithooks.attach`'s block as
well. The same with plain calls:

| Call | What it does |
|---|---|
| `core.model_set_instance_data(m, k, x, y, z, w) -> bool` | Instance `k`'s four. The first one turns the stream's data on (every instance zero), a one-off. |
| `core.model_set_instance_datas(m, values, count) -> bool` | The first `count` instances' at once, four `f32`s each: a field that ripens every frame, in one call. |
| `core.model_enable_instance_data(m) -> bool` | The data on, every instance's zero. |
| `core.model_instance_has_data(m)`, `core.model_instance_data(m, k, i)` | Whether it has any; instance `k`'s `i`th (0 to 3). |

Each refuses (false) a model with no instances, an index past them, a
point cloud (its points carry their own four, `extras`) and a crowd's
figures (their phases ride where the data would). Setting data sends the
instance stream again, as setting a colour does; a stream that then stands
still two frames is cut into clusters with its data in their order, as its
matrices are. A model with data and no hooks is drawn as it was: only a
hooked draw reads it.

Why four, and not more: the farm game's crops carry five numbers an
instance besides their place, turn and size (`src/crops/chunks.js`: a
phase and a tint, fixed random numbers a hook can make from `origin` as
the example's `clump_hash` does; and a cut, a growth and a golden, set
when the player harvests, at a night's growth and by a skill, never every
frame), its fallen sheaves two (gold and kind); its flying chaff thirteen,
a particle's ballistics, which are the particle system's and not a lit
hook's. Four take the crops' three that change with one to spare. And the
lit pipelines' vertex input has room for one more `vec4` and no more:
Vulkan and OpenGL promise sixteen attribute locations, a skinned lit
pipeline names all sixteen, and location 11 -- a crowd's phase, which no
lit shader reads -- is the one a hooked pipeline can give over. A second
would be location 16, past the sixteen a device need offer
(`maxVertexInputAttributes`, `GL_MAX_VERTEX_ATTRIBS`).

Where it is, a backend at a time:

- **Vulkan.** A hooked pipeline (one `ae3d.vkhooks` builds again from the
  scene's, `vkpipes.kept_build`) describes location 11 as a `vec4` from a
  binding of its own, 3 (`vkpipes.DATA_BINDING`), sixteen bytes an
  instance, where the scene's own pipelines describe the crowd's phase
  there as before: the pipelines an unhooked model draws with are the ones
  it always drew with. The data is packed into the instance stream's
  buffer after its eighty-byte records (`vkmesh`: `count * 80` on, in the
  records' order, clusters and all), so the device-local upload and the
  ring a moving stream is written into carry it with no buffer of their
  own; a hooked draw binds binding 3 there, or to a buffer of zeros where
  the stream has none (or for a draw of no instances). Runs of a clustered
  stream, the cluster cut's indirect draws and the shadow, prepass and
  pick draws read it by the same instance index as the records.
- **OpenGL.** A buffer of the model's own at attribute 11, four floats an
  instance with a divisor of one, made the first time the stream has data
  and pointed at in each of the model's vertex arrays (its own, its
  shadow mesh's and its coarser levels'), sent with the stream and in its
  clusters' order, its runs pointing it at their first place as they do
  the matrices. Where there is none, 11's generic value is zeros.
- **Metal (MoltenVK).** The vertex stages are SPIR-V there; the lit pixel
  shader's MSL reads `HookData` at location 14 as the SPIR-V vertex
  stages write it.

`HookSurface.data` is a fifteenth varying (location 14) of the lit pass,
written by the lit vertex shaders and the crowd's (zeros): the one cost an
unhooked draw pays for it, four floats interpolated a pixel.

### The frame's turn

A hook that draws by a grain (a cut-out by chance, so a share of the pixels
is kept) turns it a frame at a time for the temporal pass to fold, and holds
it still where there is none. `turn: FrameTurn`, captured as
`lithooks.frame_turn()`, is that: `turn.turn` is filled by the renderer
before each frame's draws, a new place from 0 to 1 while the frames are
folded and 0 while they are not. Nothing is placed or set by the program, as
with a `WorldPushers`.

### Models that share hooks

Hooks made one by one from the same SPIR-V (a forest of impostors, each kind
with its own pictures and its own size) share their pipelines: only the
first is built. Each model's captures and textures are its own.

## The API

| Call | What it does |
|---|---|
| `lithooks.hooks(name) -> *LitHooks` | The hooks `name`, filled by its block. |
| `vertex() quote \| v: HookVertex \| { ... }` | The vertex hook. |
| `surface() quote \| s: HookSurface \| { ... }` | The surface hook. |
| `shadow() quote \| k: HookShadow \| { ... }` | The shadow hook. |
| `water_depth() quote \| w: HookWater \| -> w.depth` | The [standing water depth](#standing-water) in metres. |
| `field(capture, field, offsetof(T, field))` | A field of a struct the last hook captures. |
| `lithooks.hooks_error(h)` | What the builder refused, `""` for nothing. |
| `lithooks.vertex_of(h)`, `surface_of(h)` | Each hook as a `*GpuShader` (`gpu.hook`), null where there is none: what the engine reads its captures from. |
| `lithooks.stage_shader(h, stage) -> *GpuShader` | A lit stage with the hooks in, for the stages they change (`stage_wanted`); the caller frees it. |
| `lithooks.scene_stage(stage)` | The same stage with no hook. |
| `lithooks.hash(h) -> long` | The hash a program's SPIR-V for these hooks is made for. |
| `lithooks.hooks_free(h)` | The hooks and their trees gone. |
| `lithooks.attach(m, h, spirv) { ... }` | The model drawn with the hooks (`core.model_set_lit_hooks`), the block's `hook_texture(hook, k, texture)` naming the textures they sample. |
| `core.model_set_lit_hooks(m, h, spirv) -> bool` | The same without the block; false, said, when `spirv` was made for other hooks. Null `h` takes them away. |
| `core.model_set_lit_hook_texture(m, hook, k, texture)` | The texture handle the hook `hook` (`VERTEX_HOOK`, `SURFACE_HOOK`) samples as its `k`th. |
| `core.model_has_lit_hooks(m)` | Whether the model is drawn with hooks. |
| `lithooks.frame_turn() -> FrameTurn` | The frame's turn, to be captured ([above](#the-frames-turn)). |
| `lithooks.gust_drift() -> GustDrift` | How far the wind's gusts have travelled, to be captured: `lit.wind_push(foot, v.wind, gusts.at)` is then the push the scene's own sway has at the ground point `foot`, and `lit.leaf_shake(spot, v.time)` the shake it gives a leaf. The engine fills it each frame. |
| `lithooks.per_instance(m) { instance_data(k, x, y, z, w) }` | Each instance's own data ([above](#each-instances-own-data)); `instance_data` is named in `attach`'s block too. |

The stages, as `ae3d.vkspirv` names the scene's own: `LIT_VERTEX`
(`lit_quoted.vert`), `LIT_PLAIN_VERTEX`, `LIT_DEPTH_VERTEX`,
`LIT_DEPTH_PLAIN_VERTEX`, `PICK_VERTEX`, `PICK_PLAIN_VERTEX` (changed by a
vertex hook), `LIT_PIXEL` and `LIT_RQ_PIXEL` (changed by a surface, shadow
or water depth hook).
The depth and pick pixel shaders are the scene's, whatever the hooks.

Underneath, in `ae3d.gpu`:

- `gpu.hook(name, tree)` makes a hook from a quote;
- `gpu.set_hook(s, helper, hook, set, binding)` puts it in the place of the
  helper `helper` (its Aether name) of the shader `s`. False, and
  `last_error` says why, when `s` calls no such helper or calls it from
  another helper, or the hook takes or returns another type, or captures
  what a hook cannot;
- `emit_glsl` and `emit_vertex_glsl` then write the hook's body as the
  helper's, its own helpers beside the shader's (a helper of the shader
  that a hook calls keeps every parameter), and its captures as below;
  `emit_msl` writes a hook that captures nothing, and refuses one that
  captures;
- `cpu_run` runs the hook where the helper is called, its captures read
  from their cells;
- `shader_hash(s)` covers the hooks' trees and where their captures are.

A hook is the program's: the shader does not free it. With no hook set,
everything is written as it was: `tests/test_lit_hooks.ae` holds each of
the eight stages to the GLSL in `src/ae3d/vkspirv/glsl`, to the byte.

## Where a hook's captures are

On Vulkan the hooks' captures are a descriptor set of their own,
`lithooks.HOOK_SET` (3), after the scene's draw, camera and world sets
(0, 1, 2; [aether_quote_design.md](aether_quote_design.md) section 11). No
lit, depth or pick pipeline has had a set 3; the crowd's and the water's
have one of their own, in pipeline layouts of their own.

| Binding | What | Stage |
|---|---|---|
| 0 (`VERTEX_BINDING`) | the vertex hook's values, a std140 block `vertex_hook_block` | vertex |
| 1 to 7 | the vertex hook's textures, `sampler2D`, in `gpu.samplers_*`'s order | vertex |
| 8 (`SURFACE_BINDING`) | the surface hook's values, `surface_hook_block` | fragment |
| 9 to 15 | the surface hook's textures | fragment |

A block is declared only where its hook captures a value, and a sampler
only for each texture it captures. The block is laid out as
`gpu.params_count`, `params_name`, `params_type`, `params_offset` and
`params_size` of the hook say, and `gpu.params_write(hook, dst)` fills it
from the captures' cells: the pushers' struct (208 bytes) then `bend` at
208, 224 bytes in all, for the wheat's vertex hook. The values are what the
variables hold when the block is written, so the program changes them
between frames through the hook: `gpu.set_float(lithooks.vertex_of(h),
"bend", 2.0)`, or `gpu.capture_struct(lithooks.vertex_of(h), "push",
"Pushers") as *Pushers` for a struct's cell.

In GLSL each capture is named after the helper, so none can be one of the
lit shader's own names: `gpu.hook_prefix("vertex_hook")` (`vertex_hook_`)
then the capture's name. On OpenGL each is a uniform of that name: the
vertex hook's `vertex_hook_bend` and `vertex_hook_push` (set a value at a
time as `vertex_hook_` + `gpu.uniforms_name(hook, k)`:
`vertex_hook_push.at[3]`), the surface hook's `surface_hook_tint` and the
sampler `surface_hook_straw` (`surface_hook_` + `gpu.samplers_name(hook,
k)`). A captured struct's type is declared by its own name, so it is not
one of the lit shader's (`Draw`, `Eye`, `HookVertex` and the rest).

### OpenGL's textures: 16 a stage on macOS

OpenGL 4.1 guarantees a shader stage 16 textures
(`GL_MAX_TEXTURE_IMAGE_UNITS`), and macOS's OpenGL gives no more; a
program sampling a 17th does not link there (Mesa's drivers take 32, so
Linux alone would never show it). The lit pixel shader declares 16, so the
wheat's one texture made 17 and its hooked program did not link on an
Apple M-series Mac, the models with the hooks drawn without them.

The OpenGL backend draws no surface map, ground layers or decals (their
switches are never on there), so it reads the two of those textures it
would otherwise sample through one of their type: the surface map through
the colour's texture, which its sampler, never set, read already, and the
decals' pictures through the layers' array, which no one binds
(`lit.gl_share_textures`, over `gpu.gl_share_texture(s, capture, onto)`:
on OpenGL the GLSL `#define`s the one as the other and declares no sampler
for it; the Vulkan GLSL, the SPIR-V and the tree's hash are as they were,
and so is every frame). That leaves the lit program 14 of the 16, the
wheat's hooked one 15, and so **a surface hook can sample two textures on
every OpenGL, seven on Vulkan**; a vertex hook all its seven on both (the
lit vertex shader's grass field and skin rows take two of its stage's 16). A
program past that fails to link on macOS with the driver's message, and is
drawn without its hooks.

So that a Linux run shows what macOS would refuse, the OpenGL backend
counts what every program it makes samples as it links -- the active
sampler uniforms the driver kept (`glGetActiveUniform`), each by the
stage that declares it -- says any stage past 16, and keeps the counts by
the program's label: `gl.fragment_samplers_of(label)`,
`gl.vertex_samplers_of(label)`, `gl.most_stage_samplers()` and
`gl.most_samplers_label()`, with `gl.max_fragment_textures()` the
context's own limit.

## What quotegen writes

A generator beside the program writes the hooked shaders' SPIR-V, as for a
screen pass:

```aether,fragment
import ae3d.quotegen
import ae3d.quotelit
import farm.crops

main() {
    g = quotegen.begin("farm/crops_spirv/module.ae", "the farm's crops")
    quotelit.add_lit(g, "wheat", crops.wheat(Pushers { count: 0 }, 0.0, splat3(0.0), 0.0, Texture { image: null }))
    os.exit(quotegen.finish(g))
}
```

`add_lit(g, name, hooks)` (which frees the hooks) writes each stage the
hooks change as Vulkan GLSL (`build/quotegen/<name>_<stage>.vert` or
`.frag`), compiles it with `glslangValidator` (the ray-query stage for
Vulkan 1.2), and writes into the module `<name>() -> *LitSpirv`:
`lithooks.spirv_words(q, stage)` and `spirv_bytes(q, stage)` for each stage,
null and 0 for a stage the hooks leave as the scene's, and `q.hash`,
`lithooks.hash` of the hooks it was made from. The values the hooks are made
with do not matter, their shape does. A module with lit shaders imports
`ae3d.lithooks`. The wheat's eight stages are 2.3 MB of Aether source: the
lit pixel shader's SPIR-V is 229 KB, its ray-query form's 263 KB. There is
no native (CPU) form of the lit shaders; `cpu_run` runs the hooks in them.

### After editing the shared lit shaders

The main shader generator writes the scene's programs. A change to a
shared lit stage also changes the fingerprint of each hook that uses
that stage. Regenerate the three bundled hook modules from the repository
root alongside the scene programs.

```bash
for tool in impostor_spirv lit_hooks_test_spirv wheat_field_spirv; do
    ./build.sh "tools/$tool.ae" && "./build/$tool" || exit 1
done
```

Run `tests/test_lit_hooks.ae` to check the two wheat programs. On Vulkan,
`tests/test_impostor_copse.ae` checks the stand-in program before it
draws the reference trees. Applications with their own `quotelit.add_lit`
programs also need to rerun their generators when the shared stages change.

## How the engine draws them

`core.model_set_lit_hooks(m, h, spirv)` holds the program's hooks and
their SPIR-V on the model, both the program's and kept as long as it draws
with them; several models may share one `LitHooks`, each draw reading the
captures as they are then. SPIR-V whose hash is not `lithooks.hash(h)` is
refused when it is set, the model drawn as it was, and said, naming the
hooks and both hashes (`ae3d: lit hooks wheat are stale: ...`) and saying
to run the generator again (core does not import the
shaders: `lithooks.hooks` gives it the check). `spirv` may be null on
OpenGL. A hooked model is never merged into another's draw, and counts as
moving for the lamps' static shadow layers.

**Vulkan** (`ae3d.vkhooks`). `ae3d.vkpipes` keeps every pipeline it builds
on the scene's layout from a lit, depth or pick vertex shader, with how it
was built: the lit pass's (opaque, culled and not, over a prepass,
blended, added; skinned and plain; points), the depth pass's (the shadow
casters', the prepass's and the cutout prepass's) and the pick's (and the
marks', which draw with the pick's). For each `LitHooks`, the first time a
model with them is drawn: a set layout for set 3 with the bindings above
that its hooks have, a pipeline layout of the scene's three set layouts and
it, and each kept pipeline built again on it with the hooks' SPIR-V in
place of the stages they change, `LIT_RQ_PIXEL` where the device traces
rays and the lit pass's pixel shader is the ray-query form. A pipeline kept
later (the pick's, made the first time one is asked) is built again the
next time the hooks draw. Each hooked model has a set 3 and a block for
each hook per frame in flight (its `lit_hook_draw`), written the first time
it is drawn in a frame -- `gpu.params_write` of each hook and its textures'
views (the default texture for one not given) -- once the slot's fence has
passed. A frame draws a hooked model through the pipeline that stands for
the one it chose and binds its set 3 after the scene's three, in the lit
pass, the shadow maps, the prepass and the pick alike. Without SPIR-V the
model is drawn without its hooks, said once.

**OpenGL** (`ae3d.gl`). For each `LitHooks`, the first time a model with
them is drawn, the scene's lit program with them in, from
`gpu.emit_vertex_glsl(lithooks.stage_shader(h, LIT_VERTEX), ...)` and
`gpu.emit_glsl(stage_shader(h, LIT_PIXEL), ...)` (the scene's stage where a
hook leaves it), and for a vertex hook its casters' and pick programs,
from `LIT_DEPTH_VERTEX` and `PICK_VERTEX` with the scene's depth and pick
pixel shaders. Each draw sets the scene's uniforms as for any model, then
each hook's values by name (`hook_prefix` + `uniforms_name`, from a block
`params_write` filled) and its samplers on units of their own (the vertex
hook's from 32, the surface hook's from 40). A hooked model is left out of
OpenGL's cutout prepass and draws its own depth. OpenGL has no ray
queries, and needs no SPIR-V.

What a hook does not reach:

- **Metal.** A hook that captures nothing can be written as MSL; one that
  captures needs its blocks and textures handed from the entry point down
  to the hook, which `ae3d.gpu`'s METAL dialect does not do yet. On
  MoltenVK the hooked stages are the program's SPIR-V, as a program's
  screen pass is.
- **A crowd, the water, a grass field's blades on the device, and on
  OpenGL a model with its own GLSL.** They are drawn through their own
  pipelines and programs, which the hooks are not built into: such a model
  is drawn without them.
- **A section's cap**, as above.
- **Motion vectors of what a captured time moves.** The lit pass runs the
  vertex hook for the last frame with `time` the last frame's wind clock;
  a hook that sways by a time of its own capture is given the same value
  both times, so what it moves has no motion vector of its own (TAA and
  motion blur see it still). Swaying by `v.time` has one.
- **More than four numbers of a mesh instance's own**, or any for a
  point or a crowd's figure ([above](#each-instances-own-data)). A program
  with more carries the rest in the instance's colour (`extras`), or makes
  them in the hook from where the instance stands (`origin`).

## The example

`examples/wheat_field.ae` is a field of 2,304 clumps of five stalks each,
one instanced model, drawn with `examples/lib/wheat`'s hooks after the
farm game's crops shader: the vertex hook bends each clump from its foot
by the square of its height -- a lean down the wind, a sway of its own, a
gust's crest rolling across the field -- and away from the world's
pushers ([pushers.md](pushers.md): a ball rolling through the wheat and a
hare running rings, each a pusher following its model, the stalks they
cross standing again behind them), read from the `lithooks.WorldPushers`
it captures through `pushed_lean_at`; the wind and the time captured and
set every frame. Each clump's
ripeness, growth (a patch sown late stands short) and whether it is cut
are its instance's data, set in a `lithooks.per_instance` block; the ball
cuts what it rolls over, the program setting those clumps' data as it
goes, and the vertex hook draws a cut clump as stubble a sixth of its
height. The vertex hook hands the surface hook, through the data it
writes back, the clump's ripeness, how far up the stalk the vertex is, how
far inside a crest it stands and whether it is cut; the surface hook
colours the wheat green to gold by ripeness, darker at the foot, streaked
by a texture of its own, a cut clump straw-pale, and lays a pale sheen on
the heads in a crest. Its SPIR-V is
`examples/lib/wheat_spirv`, written by `tools/wheat_field_spirv.ae`:

```bash
./build.sh tools/wheat_field_spirv.ae && ./build/wheat_field_spirv   # after examples/lib/wheat changes
./build.sh examples/wheat_field.ae && ./build/wheat_field            # AE3D_API=opengl for OpenGL
```

## Checked by

`tests/test_lit_hooks.ae`, with `tests/lib/wheathooks`: the eight stages as
the generator wrote them with no hook; with the wheat's hooks, each stage's
Vulkan GLSL through glslang and spirv-val and its OpenGL GLSL through
glslang (the ray-query stage is Vulkan's alone), the bindings and names
above, the hash (the same for other values, another for another hook), the
refusals, and on the CPU the vertex hook moving four points where the same
arithmetic in plain Aether puts them (to 1e-5), an instance's data lifting
one, and the lit pixel shader
with the surface hook being the one without it plus the hook's light;
OpenGL's textures a stage, each stage hooked and not held to 16 (the lit
pixel shader 14 once it shares two, the hooked 15) and its Vulkan GLSL
unchanged by the sharing; and `add_lit` writing the module with
`lithooks.hash`'s hash. On OpenGL, `tests/test_lit_hooks_drawn.ae` checks
the driver's own counts: the lit program at most 14, the wheat's at most
15, and no program made past 16.

`tests/test_lit_hooks_drawn.ae` draws the same hooks on OpenGL and on
Vulkan (their SPIR-V `tests/lib/wheathooks_spirv`, written by
`tools/lit_hooks_test_spirv.ae`): three stalks, a cube's instances, on a
ground beside a sphere under a low sun. With the hooks' values at nothing
the frame is the unhooked one to the channel; the surface hook's sheen
makes the stalks redder and no greener; a pusher bends them, the pick
finding no stalk where the middle one stood and the stalks where it went;
their shadow alone (the stalks faded from the camera's view) moves with the
pusher and is the unhooked one's with it at nothing; the sphere is the same
in every frame; SPIR-V made for other hooks is refused and the model drawn
as it was (the test makes it as the hooks' own with the hash plus one, so
the "are stale" message it prints, its two hashes one apart, is expected
on every platform: it says so on the line before); and with the hooks taken away the frame is the unhooked one.
Each instance's own data moves and tints that instance alone: the middle
stalk lifted by its data (the pick finding it above where it stood, the
stalk beside it unchanged to the channel), the last reddened through
`HookSurface.data` (nothing left of it changing); data set back to zeros by
the bulk setter is the frame with none, to the channel, and data on every
stalk with the hooks taken away is the unhooked frame. A card under a board
that shades it is as light as with the board gone once its hook gives a
place over the board as `position`, by the shadow map, by a key lamp's cube
and by the rays, and the floor beside it stays in the shadow. A field of 64 small
cubes, each lifted by its own data through the hook and drawn still long
enough to be cut into clusters, is the field placed that high by its
matrices (6 channels of 57,600 differ by more than 8 on OpenGL, none on
Vulkan) and not the field unlifted (some 11,700).
