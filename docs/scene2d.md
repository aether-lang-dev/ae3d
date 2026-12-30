# 2D pages: over the frame, and on a surface in the world

`ae3d.scene2d` puts a page of 2D vector graphics in a game. The page is an
[ae2d](https://github.com/aether-lang-dev/ae2d) scene. ae2d is a package of
its own (the submodule `deps/ae2d`): a picture held as records, and a
rasteriser that turns the records into pixels on the CPU. It imports nothing
but Aether's standard library. AeVG, the drawing language in the same
repository, can draw with it here (below) and in an aether-ui window (its own
renderer, `AETHER_UI_VG=own`), the same pixels in both. Neither aether-ui nor ae3d
depends on the other. <https://aether-lang-dev.github.io/ae2d/> shows it.

It is not the HUD. `ae3d.hud` and `hudvg` are the engine's overlay and stay
the way to draw a HUD: the GPU draws them from vertices given every frame.
A page is something laid out once that mostly stands still, that can be asked
what is under a point, and that can also be a surface in the 3D world.

```aether
import ae3d.scene2d
import ae2d.scene
import examples.lib.compass                    // a picture baked from an SVG

page = scene2d.new(e, 512, 512)                // once the engine has started
s = scene2d.scene(page)                        // the ae2d scene
compass.compass(s, 0)                          // append the baked picture
ground = scene.scene_paint_solid(s, 18.0, 24.0, 38.0, 0.85)
card = scene.scene_rect(s, 40.0, 40.0, 360.0, 220.0, 12.0, 12.0, ground)   // two corners, two radii
```

## Over the frame

```aether
scene2d.show(page)                             // every frame it is to be seen
```

The page is blended over the scene, its post chain and the views, under the
overlay. Its bytes are written as they are, premultiplied, through no tone
curve and no colour curve: a colour in the page is the colour on the screen.

## On a model

```aether
scene2d.screen(page, monitor)                  // its own light: a monitor, a lit sign, a map table
scene2d.paint(page, poster)                    // or paint, lit and shadowed as the model is
scene2d.refresh(page)                          // every frame
```

The page becomes the model's texture, placed by the model's own uv ((0, 0) is
the page's top left). It is in the world like anything else: turned and
foreshortened with the model, hidden by what is in front of it, and on a
`screen` it goes through the frame's exposure and tone curve once, as the
scene does. It is a colour texture with a mip chain, so it holds up at a
slant and far off, and the mips are made again whenever the page changes.

### See-through

```aether
scene2d.screen(page, sign)                     // or paint
scene2d.see_through(page, sign)
```

Without it a page's empty parts are black on the model. With it there is
nothing there, and a colour that is part transparent shows what is behind: a
decal, a hologram, lettering on glass. The model is then drawn with the
transparent surfaces, after the opaque ones and back to front, so it hides
nothing behind it from the other transparent ones.

An empty pixel has no colour, and a texture's filtering averages colour and
alpha apart, so each empty texel is given the colour of the shapes beside it.
Without that every edge had a dark line round it.

## Text

```aether
face = glyphs.load("resources/fonts/PT_Sans-Web-Regular.ttf")     // ae3d.glyphs
item = scene2d.text(page, face, "Low fuel", 24.0, 60.0, 32.0, white)
wide = scene2d.text_width(face, "Low fuel", 32.0)
```

A line of UTF-8, kerned, `size` units to the em, its baseline starting at the
point given. It is an item of the scene like any other: it takes the scene's
current transform and clip, `scene_at` finds it by its box, and it is drawn
from the font's outlines, so it can be turned or as large as wanted. A
paragraph is a call a line, `scene2d.line_height` apart. The font is the
program's and is to outlive the page. Words that change are laid out again:
remove the item and make another, or build the page between ae2d's
`scene_rebuild_begin` and `scene_rebuild_end`, where what is the same as
before is no damage.

## Pointing at it

```aether
hit, x, y = scene2d.point(page, corner, across, down, eye, look)
if hit { item = scene.scene_at(s, x as int, y as int) }
```

`corner` is where the page's top left is in the world, `across` the way and
length along its top, `down` along its left side. The ray leaves `eye` along
`look`. What comes back is the place in the page's own pixels, and
`scene.scene_at` says which item is there: what a player is looking at, or
has clicked, on an in-world screen.

That is for a flat page. For one that is bent, waving or pulled apart, see
`pageshapes.at` below.

## As shapes, not a picture

```aether
import ae3d.pageshapes

s = pageshapes.new(page, 2.0)                  // the page 2 metres across
engine.object(e, "Sign", pageshapes.model(s))  // an ordinary model: place it, turn it
pageshapes.update(s, eye)                      // every frame; eye is the camera's place
```

A page on a model is a texture, and close up a texture is soft. `pageshapes`
makes every shape of the page triangles in the world, so an edge is an edge at
any distance and any slant. The page is the same `scene2d` page, built the same
way; it need not be shown as a texture as well.

As triangles it can also be more than flat:

```aether
pageshapes.cylinder(s, 0.4)                    // round a can: the outside, its axis upright
pageshapes.flag(s, 0.1, 1.5, phase)            // waves 10 cm either way, 1.5 m long, `phase` moved on each frame
pageshapes.flat(s)

pageshapes.apart(s, 0.02, pageshapes.BY_ITEM)  // each shape 2 cm in front of the one painted before it
pageshapes.apart(s, 0.10, pageshapes.BY_ID)    // each run of shapes of one scene.scene_id, kept whole
pageshapes.lit(s, true)                        // lit as paint is; else its own light, as a screen
pageshapes.detail(s, 8.0)                      // circles and letters cut finer, for a camera that comes very close

item, x, y = pageshapes.at(s, eye, look)       // the shape a ray meets, and where on the page
```

A group of the picture given a name comes apart by that name with `BY_ID`: its
shapes need no id. The same name finds it later, to move it or hide it:

```aether
cables = scene.scene_xf(sc, 0, 1.0, 0.0, 0.0, 1.0, 0.0, 0.0)
_id = scene.scene_name(sc, cables, "Cables")   // before the group's shapes are given
scene.scene_use_xf(sc, cables)
...
scene.scene_xf_hide(sc, scene.scene_named(sc, "Cables"), 1)
```

`at` works on every one of those, and answers -1 where nothing is painted.

Which to use: a texture for many pages, for pages that change every frame and
for pages seen from about the distance they were made for; shapes for a page
the camera comes up to, and for one that bends or comes apart. The page is cut
into triangles on the CPU, all of it, whenever anything on it changes. Waving,
moving the parts and walking round them cut nothing again
(`pageshapes.cuts` counts), but do write the vertices again.

What it does not carry, counted by `pageshapes.skipped`: pictures and
rasters, a blurred backdrop, and a see-through layer whose shapes overlap (each
shape is given the layer's opacity). A colour part see-through is mixed with
what is under it as the engine mixes light, not as the page's own bytes are, so
it comes out a little lighter than on the texture. Edges are smoothed by the
engine's means (MSAA, TAA).

`ae3d.polycut` does the cutting, and can be used by itself: outlines that
cross, overlap and have holes, by either fill rule and inside any clips, into
triangles that meet without gaps and never cover a place twice.

`examples/page_shapes.ae` has a label round a can, a compass coming apart, a
flag, a box with a page on each face and a floor of forty-nine pages.

## Drawn in AeVG's words

```aether
import vg (rect, circle, g, text, fill, transform, bind_fill, bind_text, on_click)
import ae3d.aevg

sign = aevg.new(e, 512, 256)                   // once the engine has started
aevg.draw(sign) {
    rect(0, 0, 512, 256) { fill("#101820") }
    g() {
        transform("translate(256 128)")
        circle(0, 0, 60) {
            bind_fill() callback { return door_colour() }
            on_click() callback |x: float, y: float| { door_open() }
        }
        text(80, 8, "") { fill("#fff"); bind_text() callback { return "${floor}" } }
    }
}
scene2d.screen(aevg.page(sign), monitor)       // or paint, show, or pageshapes.new(aevg.page(sign), 2.0)

aevg.update(sign)                              // every frame
scene2d.refresh(aevg.page(sign))
```

AeVG is a drawing language in ae2d's repository (`deps/ae2d/vg`): SVG's shapes
and groups as Aether, each with what it is bound to and what a click on it does
in its own block. `ae3d.aevg` puts such a drawing on a page. `draw` is called
once. `update` reads the bindings, moves the animations on and gives the page
its shapes again; what is as it was is not drawn or sent again.

`aevg.pointer(sign, hit, x, y, pressed)` takes what `scene2d.point` answers, or
`pageshapes.at`, and the click, the hover or the drag goes to the shape there.
`wheel`, `key` and `on_key` are the rest of the input, `cursor` the pointer a
shape asks for.

The page's items are the drawing's: one put there by hand goes at the next
update. A text that names no family is in the system's serif face, as in SVG;
`vg.use_font` gives the program's own for all of them. `vg.icon_open` reads an
SVG as the program runs, and `icon` places it. Nothing of aether-ui comes with
any of this. `examples/aevg_panel.ae` is a panel worked with the mouse, on a
slab and on a flag; `tests/test_aevg.ae` holds the page to AeVG's own picture,
byte for byte.

A program that does not import `ae3d.aevg` has none of it built in.

## A picture from an SVG, baked

A picture that never changes need not be read as the program runs. aether-ui's
`apps/svg_bake` reads the SVG with AeVG's loader and writes Aether source that
imports only `ae2d.scene`:

    svg_bake compass.svg compass module.ae 512

`examples/lib/compass` is such a module (its SVG is beside it, and is this
repository's own). `compass.compass(s, under)` appends the picture to any
scene, under any transform. Curves are flattened for the size given: bake at
the largest size the picture is shown at.

## What a page costs

It is drawn on the CPU and kept. `show` and `refresh` settle the scene, draw
only what changed since the last time (ae2d reports up to eight rectangles of
damage) and send those rectangles to the GPU. A paint's mips are made again,
by the GPU, whenever any of it changed. A frame in which nothing changed
costs the settle. `scene2d.uploads`, `sent_bytes` and `last_damage` measure it.

## What it does not do yet

- **The GPU doing the compositing.** ae2d has a second consumer (`ae2d.gpu`)
  that gives a device instances and tiles through nine operations; its
  device for Vulkan is not written.
- **Scale.** A page is one unit a pixel, the size it was made at.

## What it took in the engine

Three additions, all small:

- `engine.texture_show(e, texture, x, y, w, h)` blends a picture of the
  program's (`engine.texture_new`) over a rectangle of the frame,
  premultiplied, as its bytes are. The views' blit (`engine.view_blit`) could
  not be used: it writes without blending and takes the picture back through
  the sRGB curve, which a view needs and a page of flat colours must not
  have.
- `engine.paint_new` and `engine.paint_update`: a picture of the program's
  for a material to show, a colour (sRGB) texture read between its texels,
  with mips made again on every update. `engine.texture_new`'s picture is for
  the program's own shaders: unfiltered, with no mips and no colour curve.

- `engine.texture_update_parts` and `engine.paint_update_parts`: the
  rectangles of a picture that changed, read from the whole of it.

`tests/test_scene2d.ae` runs on OpenGL and on Vulkan, offscreen. Over the
frame, the frame is held to the page's own pixels blended over the bare
frame: no channel differs, and the two renderers' frames are the same bytes.
On a model, each part of the page is on the frame where that part of the
model is in the world, a ray to a place on the model comes back as that place
on the page, and a colour changed on the page changes on the model. A
see-through page leaves the ground round its shape as it was, near and far.

`tests/test_pageshapes.ae` holds a page as shapes to the same page as a
texture, on both renderers: every difference is at an edge. Round a cylinder
and in waves each dot is drawn, and met by a ray, where the surface has it.
`tests/test_polycut.ae` holds the triangles to the outlines at thousands of
places, scribbles that cross themselves among them.
