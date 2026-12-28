# A program's own screen pass, and its own draws

A program can draw a full-screen pixel shader of its own, written in Aether
with `quote`, over every frame ae3d makes: a picture made by the shader
alone (a raymarch, a fractal, the rings of `examples/screen_pass.ae`), or a
pass over the scene. ae3d draws it last, after the scene's tone curve and
FXAA and before the view blits, so what it writes is shown as it is.

```aether
s = screenpass.rings(vec2(960.0, 600.0), 0.0)           // the program's quoted shader
engine.set_screen_pass(e, s, screenpass_spirv.rings())
...
_t = gpu.set_float(s, "time", t)                         // each frame, its inputs by name
...
engine.set_screen_pass(e, null, null)             // off; the shader stays the program's
gpu.shader_free(s)
```

## Where in the frame

`engine.set_screen_pass_rect(e, x, y, w, h)` draws the pass in a rectangle
of the frame instead of the whole of it: `w` by `h` from (x, y), in the
framebuffer's pixels from the top left (window points times
`platform.window_content_scale`). The rest of the frame is the scene's and
the clear colour's, with whatever the program draws over it: a panel of
`ae3d.menu` sliders above the picture, say. The quad fills the rectangle,
so the shader's `uv` runs across it, 0 to 1; `frag_coord()` stays the
frame's. `uv`'s y runs down the rectangle on Vulkan and up on OpenGL, so a
shader that measures from the top turns it over where `screen_y_sign()`
says 1. A raymarcher with sliders draws its shader this way, in the
640 x 480 rectangle under them.

## Reading the scene, before or after the tone curve

A pass over the scene can read it (#1119). The program names which of its
shader's textures the engine binds, and the engine fills them each frame:

```aether
s = mist.pass(Texture { image: null }, Texture { image: null }, ident, 0.0)
_c = gpu.bind_scene_color(s, "scene")      // the scene's HDR light
_d = gpu.bind_scene_depth(s, "depth")      // the camera's depth, 0 near to 1 far
engine.set_screen_pass(e, s, mist_spirv.pass())
engine.set_screen_pass_stage(e, engine.BEFORE_TONEMAP)
```

Each returns false, and binds nothing, where the shader samples no
texture of that name. Its other textures are bound a white texel. The
engine also sets two of the shader's captures, where it has them:
`inv_view_projection` (mat4) and `view_pos` (vec3), the camera's. With them
a pixel's depth gives its world position, by `ae3d.shaders.ssao`'s
`@quotable world_at(inv_view_projection, uv, texture(depth, uv).x)`: a mist
that lies below a height, a fog by distance from `view_pos`, an outline
where the depth jumps. A depth of 1 is the far plane, where the scene drew
nothing. A frame with no depth of its own makes one for a pass that reads
it.

`engine.set_screen_pass_stage(e, stage)` says where the pass runs:

- `AFTER_TONEMAP`, the default: last, over the shown frame, as above.
  `scene` is the HDR light the composite read, in its own scale: what the
  composite maps through exposure and the tone curve.
- `BEFORE_TONEMAP` (Vulkan): in the scene's light, after the temporal pass
  and before the upscaler, depth of field, bloom and the tone curve, at the
  size of the light it reads. What it writes is the scene's light from
  there on, over the whole frame (its rectangle is for after), so the pass
  reads `scene` and returns it changed; what it adds then blooms, is
  exposed and graded as the scene is. It costs one full-screen pass into a
  target of its own, made the first frame it runs. OpenGL draws it after
  the tone curve.

`tests/test_screen_stage.ae` (`tests/lib/scenepass`) checks both stages.
It draws a ground and a cube one to two metres up, and its pass marks
each pixel by the world position its depth gives (the ground red, the
cube blue) and passes the sky through. After the curve the marks are
written as they are. Before it they go through the tone curve, and the sky
is the frame drawn with no pass, to the last digit.

## Many draws: a program's sprites

`engine.screen_draw(e, s, spirv, x, y, w, h)` queues a draw of a quoted
shader in a rectangle, with the shader's inputs as they are when it is
queued: the program sets them again and queues it again, as often as it
likes, a draw each, each with its own inputs. The draws are drawn over
every frame, after the screen pass and in the order queued, until the
program clears them (`engine.screen_draws_clear`) to queue the next lot;
a program that draws only when something changes queues only then.

```aether
engine.screen_draws_clear(e)
engine.set_screen_clip(e, x0, y0, w, h)          // what the draws after it are cut to
_c = gpu.set_vec3(ball, "colour", 1.0, 0.0, 0.0)
engine.screen_draw(e, ball, spirv.ball(), x, y, 32, 32)
_c = gpu.set_vec3(ball, "colour", 0.0, 1.0, 0.0)
engine.screen_draw(e, ball, spirv.ball(), x + 40, y, 32, 32)
```

Each draw is blended over what is there as a premultiplied colour is:
what the shader writes is already times its alpha, so a clear pixel (all
0) leaves the frame as it was and an alpha of 1 covers it. Its quad fills
its rectangle, `uv` 0 to 1 across it, as the screen pass's does; a
rectangle may run off the frame or its clip
(`engine.set_screen_clip`, 0 wide for the frame), which cuts it. Many
shaders may be queued, one after another in any order; each is made the
first time it is (its pipeline from its SPIR-V on Vulkan, its GLSL
compiled on OpenGL) and kept. `examples/screen_draws.ae` draws a ruled
backdrop, a draw of `fill` a line, and balls cut to a rectangle over it;
the same on Vulkan and OpenGL but for one pixel in 576,000, by 1/255. A
molecule viewer draws each atom this way, its own pixel shader for a
polished ball in its square, over its backdrop's lines: every atom where,
and as, reference frames drawn by another renderer have it, and no pixel
more than 2/255 from them.

## The shader

A `fragment(name) quote | uv: vec2 | { ... }`, as ae3d's own passes are
(`ae3d.shaders.fxaa`): its inputs are what it captures, the parameters of
the function that makes it, set between frames with `gpu.set_float`,
`set_vec2`, `set_vec3`, `set_int` and `set_mat4`. It may sample textures,
or none. `@quotable` functions are written out beside it. `frag_coord()` is
the backend's own: y runs down the frame on Vulkan and up on OpenGL, so a
shader that measures from the top turns it over where `screen_y_sign()` is
1 (`examples/lib/screenpass`).

## Vulkan: SPIR-V made at the program's build

ae3d's Vulkan backend compiles no GLSL at run time: its own shaders are
SPIR-V made by `tools/generate_shaders.ae`. A program's are made the same
way, by a small generator of its own that calls `ae3d.quotegen`:

```aether
import ae3d.quotegen
import examples.lib.screenpass

main() {
    g = quotegen.begin("examples/lib/screenpass_spirv/module.ae", "examples/screen_pass.ae's pass")
    quotegen.add(g, "rings", screenpass.rings(vec2(1.0, 1.0), 0.0))
    os.exit(quotegen.finish(g))
}
```

`quotegen` writes each shader's Vulkan GLSL (its screen vertex shader and
its pixel shader), compiles both with `glslangValidator` (on PATH; any
version, which the module names), and writes an Aether module whose
`rings()` is a `*gpu.QuotedSpirv`: the words, and the hash of the tree they
were made from. The values the tree is made with do not matter; its shape
does. A program whose shader has changed since its SPIR-V was made stops
when the pass is made, naming the shader and saying to run its generator
again, as ae3d does for its own (`vkquote.fresh`).

OpenGL compiles the tree's GLSL when the pass is set, and needs no SPIR-V:
`engine.set_screen_pass(e, s, null)` is enough there. On Vulkan a pass with
no SPIR-V is left out, and said.

## On the CPU: the same shader, native

The quote is Aether to begin with, so `ae3d.quotegen` can also write it out
as an ordinary Aether function that the program compiles with itself, where
`gpu.cpu_run` walks its tree a node at a time. The generator beside the
program:

```aether,fragment
import ae3d.quotegen

main() {
    g = quotegen.native_begin("examples/lib/screenpass_native/module.ae", "examples/screen_pass.ae's pass")
    quotegen.native_add(g, "rings_cpu", screenpass.rings(vec2(1.0, 1.0), 0.0))
    os.exit(quotegen.native_finish(g))
}
```

and the program calls `screenpass_native.rings_cpu(...)` a pixel at a time,
the quote's captures first, in the order the tree has them (the order its
body first reads them; the module's signature says), then its parameter.
The module works in singles, as a GPU does: each scalar float is rounded to
a single as it is made, and the quote's helpers are written in beside it.
`rings_cpu_hash()` is the tree's hash, to know the module is the shader's
as it is now. `tests/test_quote_native.ae` holds it to `cpu_run`, within
3.0e-8 on every pixel, and runs 520 to 810 times as fast as it (a frame of
96 x 64 of its noise shader in 0.37 to 1.13 ms on an Apple M6). A kernel, a
quote run for each index of a range, is written out the same way
([compute.md](compute.md)).

## In an aether-ui panel

`ae3dui.panel` puts a quoted shader in a panel of an aether-ui window by whatever
way the machine has, so that a program names none of them:

```aether,fragment
heights = panel.pass_new(heights_shader(0.0), app_spirv.heights())
paint = panel.pass_new(paint_shader(list), app_spirv.paint())
window("Rings", 720, 420) {
    p = panel.open(700, 360)                       // as any widget; null: panel.last_error()
    panel.on_draw(p) callback |w: int, h: int| {   // pixels
        _t = gpu.set_float(shader, "time", now)
        if panel.pass_run(heights, 64, 1, out) { _s = panel.show(p, paint) }
    }
    panel.on_failed(p) callback |why: string| { draw_on_the_cpu(why) }
    _every = timer(16) callback { panel.redraw(p) }
}
panel.close(p)                                     // what it held is given back
```

| Machine | What draws | Where |
|---|---|---|
| macOS | `ae3d.mtlpass`, needing no MoltenVK beside the program | the panel's own view |
| Windows | `ae3d.vkpass` | the panel's own window |
| Linux, GTK4 | `ae3d.vkpass` | images GTK shows as they are, or copies where it can share none |

- `available()` asks for a GPU before anything is made; `use(panel.VULKAN)`, or
  `AE3D_PANEL=vulkan` in the environment, chooses it on a Mac. `how(p)` says in
  words what was chosen, and whether frames are copied.
- `redraw` asks for a frame, however often it is called: the block runs once, at
  the display's next. A new size asks by itself.
- A draw that fails is tried once more, on a device made again if it was lost.
  Failing again the panel stops, and `on_failed` is told why, once.
- There may be any number of panels, and one pass may draw in all of them.
- One may be opened at any time, from a timer's block or a button's, where no
  window's block is open: it is handed what it goes in, as any widget is there,
  `panel.open(box as int, 700, 360)`.
- `close` gives back all it held, from any block, its own `on_draw`'s too, and
  before its widget goes or after. A panel whose widget has gone draws no more,
  but holds its images until it is closed.
- `pass_new`'s SPIR-V is what Vulkan draws; Metal reads none.

It imports aether-ui, which nothing in ae3d does, so it is in a package of its
own, `ae3dui`, beside ae3d in `src/`: a program without aether-ui never needs it,
and ae3d builds as a library without it. The example is
`examples/ui/shader_panel.ae`. It has not been run on Windows yet;
`ae3d.vkpass`, which it calls there, has been, in aether-ui's panels.

## With nothing else of the engine

`ae3d.glpass` draws a quoted pixel shader in whatever OpenGL 4.1 context is
current -- a toolkit's (a `GtkGLArea`, aether-ui's `gpuview`) or
`ae3d.offscreen`'s -- with no scene, renderer or window of ae3d's:

```aether,fragment
p = glpass.pass_new(s)                          // the program's quoted shader
_t = gpu.set_float(s, "time", t)                // each frame, its inputs by name
if !glpass.pass_draw(p) { println(glpass.pass_error(p)) }   // the bound framebuffer's viewport
ok = glpass.pass_run(p, 64, 1, out)             // or 64 numbers, read back
glpass.pass_free(p)
```

`pass_run` is for work a compute shader would do, which OpenGL 4.1 has none
of: the shader draws into a picture of floats, and the red of each pixel is
read back as an `f32`, a row at a time from `uv`'s y 0. It waits for the GPU.
Kernels on Vulkan are [compute.md](compute.md).

A toolkit can lose its context and make another: GTK does when the widget is
realized again. Then call `pass_lost(p)` on every pass that has drawn in the
old one, those only `pass_run` uses as well, and the next draw makes all of it
again. The pass keeps a copy of each list it has sent, so a list may be freed
once it is drawn, and is not needed again here.

A list the shader reads is a `Floats` or `Vec4s` it captures, read with
`floats_at_i` or `vec4s_at_i` and replaced with `pass_set_floats` or
`pass_set_vec4s`; an index past its end is undefined. A shader that samples a
texture is refused. So, on OpenGL in any shader, are `ints_at_i`, `floats_at`
and `vec4s_at`: a buffer there is a texture of floats, and `gpu.last_error()`
says which call to use instead.

Both calls leave OpenGL's state as the caller had it, and set aside what would
change the result (blending, the depth, scissor and stencil tests, culling, the
colour mask, the pixel store). `tests/test_glpass.ae` turns all of those on
first and holds the numbers to the same functions run in Aether.

### The same on Vulkan and on Metal

`ae3d.vkpass` and `ae3d.mtlpass` are its twins, their calls named alike, for a
program that would have no OpenGL. They draw into a view: a window a toolkit
owns, or a picture with no window.

```aether,fragment
v = vkpass.view_new(kind, display, handle, w, h)         // aether-ui's native_view, say
p = vkpass.pass_new(s, shaders_spirv.rings())            // mtlpass.pass_new(s)
_t = gpu.set_float(s, "time", t)
if !vkpass.pass_draw(p, v) { println(vkpass.pass_error(p)) }   // drawn and shown
ok = vkpass.pass_run(p, 64, 1, out)                      // or 64 numbers, read back
vkpass.pass_free(p)
vkpass.view_free(v)                                      // before its window goes
vkpass.close()
```

| `ae3d.glpass` | `ae3d.vkpass` | `ae3d.mtlpass` |
|---|---|---|
| `pass_new(shader)` | `pass_new(shader, spirv)` | the same as OpenGL's |
| `pass_draw(p)`, the bound framebuffer | `pass_draw(p, view)`, and shows it | as Vulkan's |
| `glViewport` | `view_resize(view, w, h)`, in pixels | as Vulkan's |
| `glReadPixels` | `view_pixels(view, out)`: RGBA, the top row first | as Vulkan's |
| `pass_lost(p)` | nothing: what is lost is made again | as Vulkan's |
| `pass_run`, `pass_set_floats`, `pass_set_vec4s`, `pass_error`, `pass_draws`, `pass_free` | the same | the same |

A shader `ae3d.glpass` draws, both others draw. `uv`, `frag_coord()` and
`dfdy()` run up in each. A draw waits for the one before it. What differs:

- Vulkan and Metal read what OpenGL has no form of too: an `Ints`
  (`ints_at_i`, `pass_set_ints`), and lists by `floats_at` and `vec4s_at`.
- Vulkan compiles no GLSL, so its pass is made with the shader's SPIR-V, which
  `quotegen.add_pass` writes at the program's build. Metal compiles its own
  language, written from the quote at the first draw.
- Vulkan's device is the renderer's when one is open. Metal's is its own.
- Metal reads seven lists beside a shader's values, or eight with none.

`picture_new(w, h)` makes a view with no window: draw, `view_pixels`, and hand
the picture to whatever shows it. Every pixel is then copied twice a frame.

### Shared with GTK4, on Vulkan

GTK4 has no window to give an engine, but it draws an image that lies in the
GPU's memory without copying it. `vkpass.shared_new` makes a view of a few such
images (Linux dmabufs, laid out as the toolkit asks), and `pass_draw` draws into
one the toolkit is not reading. aether-ui's `frame_view` is the other end:

```aether,fragment
n = frame_view_layouts(0x34324258, layouts, 256)         // DRM's "XB24"
v = vkpass.shared_new(layouts, n, w, h)                  // null: picture_new, and frame_view_pixels
...
if vkpass.pass_draw(p, v) {
    f = vkpass.view_frame(v)                             // null while the toolkit has them all
    if f != null {
        count = vkpass.frame_planes(f, planes)           // 12 ints: fd, stride, offset a plane
        if frame_view_show(id, f, w, h, vkpass.frame_format(f), vkpass.frame_layout(f), planes, count) == 0 {
            vkpass.frame_done(f)                         // it would not take it
        }
    }
}
...
on_frame_view_done(id) callback |f: ptr| { vkpass.frame_done(f) }
```

Every frame `view_frame` gives is given back once by `frame_done`, even after
its view or the device has gone; until then nothing draws into it. Neither side
waits on the CPU: the dmabuf carries the draw's fence (Linux 6.0; before it,
`pass_draw` waits). `shared_new` gives null where the driver shares no image in
a layout the toolkit takes, as everywhere but on Linux, and
`view_error(null)` says why.

On AMD's Mesa driver, memory GTK has had is used again and never freed: freeing
it there corrupts the driver's addresses when GTK draws in OpenGL (Mesa 26.2.4,
seen with no ae3d in the program). It is taken in steps of a half, so what a
window dragged out leaves behind is a few times its largest frame.

`tests/test_vkpass.ae` and `tests/test_mtlpass.ae` draw the shaders
`tests/test_glpass.ae` does, and Vulkan's reads shared images as a toolkit has
them. None of the modules needs GLFW on the link line
(`scripts/check_alone.sh`; on Windows `ae3d.glpass` still does).

### An example

`examples/ui/shader_view.ae` is a window of aether-ui's with such a shader in
it, `shader_view_vulkan.ae` the same on Vulkan and `shader_view_metal.ae` on
Metal. They need an aether-ui checkout, so the editor's script builds them:

```bash
./editor/build_editor.sh examples/ui/shader_view.ae shader_view && ./build/shader_view
```

## Checked by

`examples/screen_pass.ae` draws the same picture on Vulkan and on OpenGL,
every pixel (576,000 at 960 x 600, on an M6). A raymarched film drawn this
way is held to reference frames drawn by another renderer: 34 of 360,000
pixels more than 1/255 from them on Vulkan, 36 on OpenGL.
