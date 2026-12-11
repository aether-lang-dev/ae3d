# A program's own hooks in the lit shaders

A program can put its own code into the scene's lit shaders: a vertex hook
that moves a model's vertices and turns their normals, uvs and tints, and a
surface hook that changes what the lit pass is about to light. Both are
written in Aether with `quote`, as a screen pass is
([screen-pass.md](screen-pass.md)), and may capture values and textures of
their own. A field of wheat drawn as instances is the case they were made
for: each clump bent away from whatever walks through it, its cut and
growth read from its instance, its heads given a sheen on the crests of the
gusts, and the rest of its lighting, shadows, fog and motion the scene's.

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
            standing = 1.0 - v.extras.x                                         // the instance's cut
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
| `extras` | the instance's four floats after its colour: a mesh instance's first three are the program's (`model_set_instance_extras`), its fourth its opacity | no |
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

## What the engine still has to do

The shader side is done: the hooks are written into the lit shaders and
compiled, and their captures are laid out. Drawing a model with them is
not yet done. What it takes:

- **A model's setter.** `core.model_set_lit_hooks(m, h, spirv)`: the model
  drawn with the hooks `h` (`*LitHooks`, the program's, not freed) and their
  SPIR-V (`*LitSpirv`, null on OpenGL), and the textures its hooks capture
  given as the renderer's texture handles in `gpu.samplers_*`'s order
  (`engine_texture_new`, as a canvas's are): `model_set_lit_hook_texture(m,
  lithooks.VERTEX_HOOK, k, texture)`. On Vulkan a model whose SPIR-V's hash
  is not `lithooks.hash(h)` is refused when it is set, naming the hooks and
  saying to run the generator again, as `vkquote.fresh` does. Several
  models may share one `LitHooks`; each draw writes its own block.
- **Vulkan pipelines per hooks** (`src/ae3d/vkpipes`). For each `LitHooks`
  the first time a model with them is drawn, and kept: a descriptor set
  layout for set 3 with the bindings above that its hooks have (a uniform
  buffer at 0 and 8, combined image samplers after them, each in its
  stage), a pipeline layout of the scene's three set layouts and it, and
  the scene's pipelines built again with the hooks' shader modules in place
  of the stages they change: the lit pass's (opaque, culled and not, over a
  prepass, blended, added; skinned and plain; points), the depth pass's
  (casters and prepass, with the scene's `lit_depth_quoted.frag`) and the
  pick's (with `pick_quoted.frag`). `LIT_RQ_PIXEL` where the device traces
  rays, as `vkpipes` picks `LIT_RQ_QUOTED_FRAG`.
- **Binding per draw** (`src/ae3d/vkframe`). Each draw of a hooked model
  binds its hooks' pipeline, the scene's three sets as now, and a set 3 of
  its own for the frame in flight: its blocks written by
  `gpu.params_write(lithooks.vertex_of(h), ...)` and
  `params_write(lithooks.surface_of(h), ...)` that frame, and its textures'
  views. The depth and pick passes bind the same set 3 (their pixel shaders
  read none of it). A model with no hooks is drawn as now.
- **OpenGL** (`src/ae3d/gl`). A program for each `LitHooks`, compiled when
  first drawn from `gpu.emit_vertex_glsl(lithooks.stage_shader(h,
  LIT_VERTEX), gpu.GL, "", "")` and `gpu.emit_glsl(stage_shader(h,
  LIT_PIXEL), gpu.GL)`, and its shadow and pick programs from
  `LIT_DEPTH_VERTEX` and `PICK_VERTEX` with the scene's depth and pick pixel
  shaders, as `default_program`, `shadow_program` and `pick_program` are
  made now. Each draw sets the scene's uniforms as now, then each hook's
  values by name (`hook_prefix` + `uniforms_name`, from a block
  `params_write` filled, as `quoted_uniforms_of` does for a program's pass) and its
  samplers to free units. OpenGL has no ray queries, and needs no SPIR-V.
- **Metal.** A hook that captures nothing can be written as MSL;
  one that captures needs its blocks and textures handed from the entry
  point down to the hook, which `ae3d.gpu`'s METAL dialect does not do yet.
- **The instance's floats.** `HookVertex.extras` is the instance's extras
  stream as the scene draws it now; a farm's cut, growth and golden go in
  its first three (`model_set_instance_extras`), its fourth being the
  instance's opacity.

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
