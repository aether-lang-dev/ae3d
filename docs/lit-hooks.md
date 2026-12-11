# A program's own hooks in the lit shaders

A program can put its own code into the scene's lit shaders: a vertex hook
that moves a model's vertices and turns their normals, uvs and tints, and a
surface hook that changes what the lit pass is about to light. Both are
written in Aether with `quote`, as a screen pass is
([screen-pass.md](screen-pass.md)), and may capture values and textures of
their own. A field of wheat drawn as instances is the case they were made
for: each clump bent away from whatever walks through it, its ripeness
read from its instance, its heads given a sheen on the crests of the
gusts, and the rest of its lighting, shadows, fog and pick the scene's.
`examples/wheat_field.ae` is that field ([below](#the-example)).

```aether
wheat(push: Pushers, bend: float, tint: vec3, sheen: float, straw: Texture) -> *LitHooks {
    return lithooks.hooks("wheat") {
        vertex() quote | v: HookVertex | {
            shift = splat3(0.0)
            i = 0
            while i < 12 {
                if i >= push.count { break }
                shift = shift + pushed(v.position, push.at[i], push.strength)   // a @quotable helper
                i = i + 1
            }
            standing = v.extras.x                                               // 0 for a cut stalk
            return HookVertex { position: v.position + shift * (bend * standing), normal: v.normal, uv: v.uv,
                                colour: v.colour, paint: v.paint, local: v.local, origin: v.origin,
                                extras: v.extras, eye: v.eye, time: v.time, wind: v.wind }
        }
        field("push", "at", offsetof(Pushers, at))
        field("push", "count", offsetof(Pushers, count))
        field("push", "strength", offsetof(Pushers, strength))
        surface() quote | s: HookSurface | {
            glow = tint * rgb(texture(straw, s.uv)) * sheen
            return HookSurface { albedo: s.albedo, normal: s.normal, rough: s.rough, metal: s.metal,
                                 emissive: s.emissive + glow, alpha: s.alpha, position: s.position, uv: s.uv,
                                 colour: s.colour, eye: s.eye, time: s.time }
        }
    }
}
```

This is `tests/lib/wheathooks`. `lithooks.hooks(name)` makes the hooks and
runs the block after it: `vertex()` and `surface()` take the quotes, and
`field()` places a field of a struct the last of them captures, as
`gpu.capture_field` does. Either hook may be left out; the scene's own is
used in its place. The same can be written with plain calls, the hooks
given first: `h = lithooks.hooks("plain")`, then
`lithooks.surface(h) quote | s: HookSurface | -> s`.

A model is drawn with them by `lithooks.attach`, its hooks' textures named
in its block, on either backend:

```aether,fragment
lithooks.attach(stalks, wheat(push, 1.0, tint, 0.5, straw), wheathooks_spirv.wheat()) {
    hook_texture(lithooks.SURFACE_HOOK, 0, straw_texture)    // engine_texture_new's, a loaded texture's
}
```

and the program changes what they capture between frames through the hook
(`gpu.set_float(lithooks.vertex_of(h), "bend", 2.0)`, `gpu.capture_struct`
for a struct's cell), as below.

## What a hook reads and writes

The lit shaders call two `@quotable` helpers of `ae3d.shaders.lit`,
`vertex_hook` and `surface_hook`, which hand back what they are given. A
hook takes the place of one: it takes the same struct and returns one, and
every field of a struct literal is set, as GLSL's constructors need.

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
| `extras` | the instance's own numbers (`lit.hook_extras`): a point's alpha, life, turn and stretch; for a mesh, its instance's colour (white where it has none: a model with no instance colours, or no instances) and its opacity (1 where none), alike on OpenGL and Vulkan. A program carries three numbers of its own an instance in its instance colour, the hook giving the vertex the colour it is to have | no |
| `eye` | the camera | no |
| `time` | the wind's clock, in seconds | no |
| `wind` | the wind: its direction's x and z, its strength, its gusts | no |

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
| `emissive` | a light of the surface's own, added after the lighting and before the fog (none as given) | yes |
| `alpha` | the texture's alpha | yes: times the material's, as the texture's was |
| `position` | where the pixel is | no |
| `uv` | its uv | no |
| `colour` | its tint | no |
| `eye` | the camera | no |
| `time` | the wind's clock | no |

A section's cap (a cut model's inside) is not hooked.

A hook may call `@quotable` functions (its own, or the lit module's) and
`ae3d.shaderlib`. Its loops are bounded by a constant, as a shader's are.
What it captures:

- values: `float`, `int`, `bool`, `vec2`, `vec3`, `vec4`, `mat4`;
- structs of those and of fixed arrays of them, each field placed with
  `field()` (twelve pushers are a `vec4[12]` in a struct);
- `Texture`s, at most `lithooks.MAX_TEXTURES` (7) a hook.

Not a `Floats` or `Ints` buffer, and not an array of structs: `set_hook`
refuses them, saying which.

## The API

| Call | What it does |
|---|---|
| `lithooks.hooks(name) -> *LitHooks` | The hooks `name`, filled by its block. |
| `vertex() quote \| v: HookVertex \| { ... }` | The vertex hook. |
| `surface() quote \| s: HookSurface \| { ... }` | The surface hook. |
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

The stages, as `ae3d.vkspirv` names the scene's own: `LIT_VERTEX`
(`lit_quoted.vert`), `LIT_PLAIN_VERTEX`, `LIT_DEPTH_VERTEX`,
`LIT_DEPTH_PLAIN_VERTEX`, `PICK_VERTEX`, `PICK_PLAIN_VERTEX` (changed by a
vertex hook), `LIT_PIXEL` and `LIT_RQ_PIXEL` (changed by a surface hook).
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

## What quotegen writes

A generator beside the program writes the hooked shaders' SPIR-V, as for a
screen pass:

```aether,fragment
import ae3d.quotegen
import farm.crops

main() {
    g = quotegen.begin("farm/crops_spirv/module.ae", "the farm's crops")
    quotegen.add_lit(g, "wheat", crops.wheat(Pushers { count: 0 }, 0.0, splat3(0.0), 0.0, Texture { image: null }))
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

## How the engine draws them

`core.model_set_lit_hooks(m, h, spirv)` holds the program's hooks and
their SPIR-V on the model, both the program's and kept as long as it draws
with them; several models may share one `LitHooks`, each draw reading the
captures as they are then. SPIR-V whose hash is not `lithooks.hash(h)` is
refused when it is set, the model drawn as it was, and said, naming the
hooks and saying to run the generator again (core does not import the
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
- **Three numbers of a mesh instance's own.** A mesh instance's stream has
  its matrix and its colour and nothing more; a program's numbers ride in
  its colour (`extras` above), or in a point stream's own four.

## The example

`examples/wheat_field.ae` is a field of 2,304 clumps of five stalks each,
one instanced model, drawn with `examples/lib/wheat`'s hooks after the
farm game's crops shader: the vertex hook bends each clump from its foot
by the square of its height -- a lean down the wind, a sway of its own, a
gust's crest rolling across the field -- and away from up to twelve
pushers (a ball rolling through the wheat and a hare running rings), the
wind, the time and the pushers captured and set every frame; it hands the
surface hook, through the colour it writes, the clump's ripeness (its
instance colour's red), how far up the stalk the vertex is and how far
inside a crest it stands; the surface hook colours the wheat green to
gold by ripeness, darker at the foot, streaked by a texture of its own,
and lays a pale sheen on the heads in a crest. Its SPIR-V is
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
arithmetic in plain Aether puts them (to 1e-5) and the lit pixel shader
with the surface hook being the one without it plus the hook's light; and
`add_lit` writing the module with `lithooks.hash`'s hash.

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
as it was; and with the hooks taken away the frame is the unhooked one.
