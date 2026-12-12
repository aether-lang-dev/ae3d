# Shapes for HUDs and menus

A game's HUD is mostly shapes: a panel with rounded corners and a border, a
gauge's arc, a clock's face and hands, a radial cooldown, a pill-shaped
bar, a row of slots with an icon in each. The overlay ([ui.md](ui.md)) drew
text, rectangles and images; this page is what it draws besides, in the
same vertices and the same one draw, on Vulkan and OpenGL, every edge
antialiased and as sharp at any window size, UI scale and turn.

```aether
import ae3d.hud
import ae3d.hudvg

hudvg.draw(ui) {
    panel(16.0, 16.0, 180.0, 180.0) {
        radius(18.0)
        fill(glass)
        stroke(1.5, rim)
        shadow(0.0, 4.0, 10.0, hud.rgba(0.0, 0.0, 0.0, 0.45))
        ring(90.0, 92.0, 62.0) { thickness(10.0) from(-0.375) to(0.375) round_caps() colour(dim) }
        ring(90.0, 92.0, 62.0) { thickness(10.0) from(-0.375) to(-0.375 + 0.75 * speed) round_caps() colour(amber) }
        group() {
            translate(90.0, 92.0)
            rotate(-0.375 + 0.75 * speed)
            line(0.0, 8.0, 0.0, -50.0) { thickness(3.0) round_caps() colour(red) }
        }
        text(90.0, 140.0, 26.0, "${kmh}") { centre() colour(cream) }
    }
}
```

`examples/hud_vector.ae` is a speed gauge, a clock, a radial cooldown, a
stamina bar, a list scrolling in a clipped panel and a row of icon slots
over a scene, as one script's update:

```
./build.sh examples/hud_vector.ae && ./build/hud_vector
AE3D_API=opengl ./build/hud_vector
AE3D_UI_SCALE=2 ./build/hud_vector
```

![The example's HUD](images/hud_vector.png)

## Built on the overlay

Nothing here is a second 2D path. The overlay already was what a HUD
needs from a renderer: immediate (what a frame asks for is drawn that
frame and forgotten), in the window's pixels, drawn after post by both
renderers in one call (`ae3d.gl`'s `draw_overlay`, `ae3d.vkoverlay` in
Vulkan's frame), its z-order the order things were asked for, its clips
cut on the way in, and one shader source both renderers compile
(`VERTEX_OVERLAY`, `FRAGMENT_OVERLAY` in `ae3d.shaders`). The shapes are
more of what that shader can draw and more of what a vertex carries, so a
panel, the text on it, an icon and the gauge over it interleave in the
order they are written and still cost one draw.

The overlay's shader is GLSL text rather than a `quote` tree (the canvas
and the screen pass are quoted; [screen-pass.md](screen-pass.md)), and the
shapes extend it where it is: `tools/generate_shaders.ae` compiles it for
Vulkan as before. Rewriting the overlay as a quote was left alone: it
would put every existing overlay pixel at risk for no gain to the shapes.

`ae3d.cpucanvas` and `ae3d.vkcanvas` draw a program's meshes into a
picture with depth; a HUD is not that, and they are not used.

## How a shape is drawn

A vertex was nine floats: its pixel, its place in the glyph atlas, its
colour and a threshold that says what it is (a glyph's edge, a solid
rectangle, an image). It is 26 now (`hud.VERTEX_FLOATS`, 104 bytes):

| Floats | What |
|---|---|
| 0-1 | the pixel |
| 2-3 | the atlas place, or the point in the shape's own frame |
| 4-7 | the colour (a linear gradient's, at this corner) |
| 8 | the threshold: a glyph's edge, -1 solid, -2 an image, **-3 a shape**, **-4 an icon** |
| 9-12 | a shape's kind, its two sizes, its stroke's width |
| 13-16 | a box's four corner radii, or an arc's start, sweep and cap |
| 17-20 | the stroke's colour, or a radial gradient's outer one |
| 21-24 | the clip the fragment shader cuts to (unbounded unless the quad is turned) |
| 25 | the feather |

**What the wider vertex costs.** A quad that is not a shape copies the
same 17 floats after its nine (zeros, an unbounded clip, no feather) in one
`memcpy`. `test_overlay`'s HUD of 60 labels and 20 bars (800 quads) takes
0.07-0.24 ms of CPU to lay out against 0.05-0.10 before (six runs each,
interleaved, on the machine below with other builds running: about twice
as long), and its vertices are 499 KB a frame where they were 173 KB, sent
to the GPU once a frame.

**A shape is one quad and a distance.** The quad is the shape's box grown
by a pixel (and its feather), in the shape's own frame; the fragment
shader takes each pixel's signed distance to the shape in that frame
(`shape_distance`):

- a box with a radius at each corner (Quilez's rounded box, its corner
  picked by quadrant), which is also a circle (four radii of half its
  side), a pill, and a line (a box of its length turned along it, its
  radius half its thickness for round ends);
- an arc of a ring: the band's distance `|length(p) - r| - w/2`,
  intersected with the wedge its sweep spans (Quilez's pie, measured from
  the middle of the sweep), its ends rounded by the distance to the two
  end points. A pie is an arc whose ring is at half the radius and as
  thick as the radius.

**Antialiasing** is the distance over one screen pixel: the shader measures
how far the shape's frame moves across a pixel (`dFdx`, `dFdy` of the
frame's coordinates) and blends the edge across it, `clamp(0.5 - d /
pixel)`, a box filter of the edge. That is right at any scale, on a
display of any density and under any turn, since the frame turns and
scales with the quad. A feather widens the blend to that many of the
shape's units: a soft glow, a drop shadow. A stroke is a second edge
inside the first (a panel's border is inside its box, as CSS draws one),
the stroke's colour between the two edges and the fill inside, each
weighted by its coverage, so a translucent fill under an opaque border
does not show through it.

**Gradients.** A linear gradient is affine in the shape's frame, so it is
the corners' colours, worked out from where each corner is: interpolated,
they are the gradient exactly, and a corner moved by a clip's cut gets the
colour at its new place. A radial one is the distance from the middle over
the box's half size, in the shader, in the stroke's colour's place (a
radially filled shape has no stroke).

**Paths** are lines and curves (`move_to`, `line_to`, `quad_to`,
`cubic_to`, `close_path`, or SVG path data with `path_svg`: M L H V C S Q
T A Z and their relative forms). Each is cut into lines where it is drawn,
through the transform, in pixels, no chord more than a quarter of a pixel
from its curve. Filled (`path_fill`, `polygon`), each contour is cut into
triangles by clipping ears, half a pixel inside its edge, and a strip a
pixel wide over the edge fades from the colour to nothing: the edge's
antialiasing. A contour that crosses itself fills as its ears fall, and a
path's contours fill each on its own, so a hole is not cut. Stroked
(`path_stroke`, `polyline`), each line is a line shape with round ends,
so the pieces meet in round joins; where translucent pieces overlap at a
join, the join shows darker.

**Icons** are paths baked once: `icon_from_svg(o, name, d, x, y, w, h)`
fits the path data's viewBox into a 64-texel cell on the overlay's image
page and bakes its distance field there by the non-zero rule, holes and
all -- the same field a glyph is baked into (`glyphs.bake_field`), with a
6-texel spread. `icon(o, id, x, y, size, colour)` draws it as text is
drawn, the field's 0.5 contour blended over one screen pixel, so the one
bake is sharp from 16 px to 160. Its corners round off a little at large
sizes, as a glyph's do.

**Clips.** A panel's clip (`push_clip`) cuts each quad on the way in, as it
did: a shape's frame coordinates are cut in proportion with it, so a
clipped circle is cut exactly at the clip. A quad the transform turns is
not upright and cannot be cut so; it carries the clip to the fragment
shader, which drops the pixels whose centres fall outside. A filled path's
triangles always do. Either way nothing is drawn past a panel and there
is no scissor state; the overlay is still one draw.

**The transform** (`save`, `restore`, `translate`, `rotate`, `scale_by`)
acts on everything the overlay draws: shapes, text, rectangles, images and
icons. Angles are turns, clockwise on the screen, as an arc's are. While
it is the identity a quad is made exactly as before; when it only moves
and scales, a quad is still upright and cut to the clip on the way in. A
clip pushed under a turn is the box round the turned rectangle.

## The calls

### The trailing-block form: `ae3d.hudvg`

`hudvg.draw(o) { ... }` is a builder: its block runs first and records what
it asks for as a tree, each shape a node its block fills in, and then the
tree is put into the overlay in the order written -- a shape, its children
over it, the next shape -- and let go.

| Shape | Its block may say |
|---|---|
| `panel(x, y, w, h)` | `radius(r)`, `corners(tl, tr, br, bl)`, `fill(c)`, `stroke(w, c)`, `gradient(to, turn)`, `radial(to)`, `feather(f)`, `shadow(dx, dy, blur, c)`, `clip()` |
| `circle(cx, cy, r)` | `fill`, `stroke`, `radial`, `feather`, `shadow`, `clip()` |
| `ring(cx, cy, r)` | `thickness(t)`, `from(turns)`, `to(turns)`, `round_caps()`, `square_caps()`, `colour(c)`, `stroke` |
| `pie(cx, cy, r)` | `from`, `to`, `colour` |
| `line(x0, y0, x1, y1)` | `thickness`, `round_caps()`, `square_caps()`, `colour` |
| `polyline()` | `point(x, y)`..., `thickness`, `closed()`, `colour` |
| `polygon()` | `point(x, y)`..., `fill`, `stroke` |
| `path(d)` | `svg(more)`, `fill`, `stroke(w, c)` |
| `text(x, y, size, s)` | `colour`, `outline(px, c)`, `centre()`, `right()` |
| `icon(id, x, y, size)` | `colour` |
| `image(id, x, y, w, h)` | `colour` (the tint) |
| `group()` | children; `translate`, `rotate(turns)`, `scale(sx, sy)`, `opacity(a)` |
| `clip_rect(x, y, w, h)` | children, cut to the rectangle |

Every shape also takes `translate`, `rotate`, `scale` and `opacity`, about
its own middle. A shape's children are placed from its top-left (a panel,
an image) or its middle (a circle, a ring, a pie), move, turn and fade
with it, and are cut to it after `clip()`: to the inside of its stroke,
so a list scrolling in a bordered panel passes under the border rather
than over it (a rectangle: a rounded corner does not cut them). A panel is white with square
corners until its block says otherwise, and one given only a stroke has no
fill. Inside a block, a program's own names come first: a local called
`fill` or `scale` hides the shape's modifier of that name (the compiler
says so), so a block's locals are named otherwise.

Laying out in points rather than pixels is a group scaled by the UI's
scale: `group() { scale(k, k) ... }` with `k = hud.scale(o)`, as the
example does; its edges stay a pixel wide.

### Plain calls: `ae3d.hud`

The same, a call at a time; `hudvg` is these underneath, and
`tests/test_hud_vector` holds the two to the same pixels.

| Call | Draws |
|---|---|
| `box(o, x, y, w, h, style)` | a box: `hud.style(fill)`, then `rounded(s, r)`, `stroked(s, w, c)`, `feathered(s, f)`, `linear_gradient(s, to, turn)`, `radial_gradient(s, to)`, or `s.radii = vec4(tl, tr, br, bl)` |
| `round_rect(o, x, y, w, h, r, colour)` | a filled box with round corners |
| `circle(o, cx, cy, r, style)` | a circle |
| `arc(o, cx, cy, r, thickness, from, to, cap, style)` | an arc, `from` to `to` turns from twelve o'clock clockwise; `CAP_BUTT`, `CAP_ROUND`, `CAP_SQUARE` |
| `ring(o, cx, cy, r, thickness, colour)` | the whole ring |
| `pie(o, cx, cy, r, from, to, style)` | a slice of the disc |
| `line(o, x0, y0, x1, y1, thickness, cap, colour)` | a line |
| `polyline(o, points, count, thickness, colour, closed)`, `polygon(o, points, count, colour)` | points as x, y float pairs |
| `path_new()`, `move_to`, `line_to`, `quad_to`, `cubic_to`, `close_path`, `path_svg(p, d)`; `path_fill(o, p, colour)`, `path_stroke(o, p, thickness, colour)`, `path_free` | paths |
| `icon_from_svg(o, name, d, vx, vy, vw, vh)`, `icon_from_path(...)`; `icon(o, id, x, y, size, colour)` | icons |
| `save(o)`, `restore(o)`, `translate(o, x, y)`, `rotate(o, turns)`, `scale_by(o, sx, sy)`, `transform_point(o, x, y)` | the transform |

## Checked by

`tests/test_hud_vector.ae` draws over a dark frame through each renderer
offscreen at 400 x 240, reads the frame back and asks about it in numbers
(and with `AE3D_HUD_VECTOR_PNG=dir` writes each frame as a picture):

On this machine (OpenGL on virgl, Vulkan on Venus, both over an Intel
ADL GT2; 2026-12-12):

| What | Number |
|---|---|
| A circle of radius 30: each of its 204 edge pixels against its coverage (worked out by sampling the pixel 8 x 8) | within 12 of 255 on both renderers; every pixel wholly in or out white or the frame |
| A box whose edge is on a half pixel | 138 there, the frame (20) and white half and half (137.5) |
| A rounded box | white to its straight edges, the frame in its corner past the radius |
| A stroke 4 wide | red in the 4 pixels inside the edge, blue inside it |
| An arc from twelve to three, and one with round ends from six to nine | white at 9 of 9 points along each, the frame at the turns they do not span; the round ends reach 3 px past, the butt ends do not |
| A circle of radius 70 in an 80 x 60 clip | 4800 of 4800 pixels white inside, 0 outside |
| A box turned an eighth of a turn in a clip that cuts it in half | a diamond (its tips drawn, its unturned corner not); 0 pixels past the clip (cut in the fragment shader) |
| A circle of 10 under scale 3 | radius 30 |
| "UP" under a quarter turn | 212 pixels inked turned (214 on Vulkan), none where it would lie unturned |
| A concave L filled | its arms white, its notch the frame, its edge within a pixel |
| A ring icon (two circles, the inner wound the other way) from SVG path data | its hole the frame; its outer edge blended over 2 pixels or fewer at 96 px and at 24, at the radius its path gives |
| Text scrolled partly above a clip, under scale 1.6 and 1 | 0 pixels of it outside the clip (1070 and 450 inside) |
| The same in a panel with a 2-unit border and `clip()` | 0 pixels on or past the border (1020 and 442 inside); 267 and 131 before the clip was inset |
| The same HUD by `ae3d.hudvg` and by the plain calls | 0 bytes apart, on each renderer |
| The overlay's rectangles, as they were | white to their edges, blended half over the frame |
| Vulkan against OpenGL, seven frames | 445 channels of 2 million differ by more than 16 of 255 |
| Draws | one, whatever is asked for |

The existing suites hold the overlay's text, rectangles, clips, images
and menus where they were (`test_overlay`, `test_hud_layout`, `test_menu`,
`test_hud_hold`); and four examples that draw the overlay, text in
the world, a canvas and screen draws over lit models (`game_hud`,
`world_labels`, `canvas`, `screen_draws`, 90 frames at `AE3D_TICK=60`,
640 x 360) give frames identical to the byte to the engine's before the
shapes, on OpenGL and on Vulkan (lavapipe, `LP_NUM_THREADS=0`). A quad
that is not a shape writes the nine floats it wrote before and zeros
after, and the shader's arithmetic for it is what it was.

## Not built

- Holes in a filled path drawn as it is asked for (an icon has them).
  Even-odd filling. Dashes. Joins other than round.
- Text along a path, and text with a gradient.
- A stroke centred on the edge rather than inside it.
- Metal: the overlay is drawn on Vulkan and OpenGL; MoltenVK draws
  Vulkan's on macOS.
- The block form in a program built against the engine as a library
  (`ae build --lib`, as `ci.sh` builds most suites). `hudvg.draw` is a
  builder `with frame_new`, and the declarations a library gives the
  programs built on it leave the factory out (Aether 0.983 and 0.984), so
  the block would start on a config map rather than the tree. A program
  that imports `ae3d.hudvg` is built from source, as `build.sh` builds
  every program; `ci.sh` keeps such suites off the library.
