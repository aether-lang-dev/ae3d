# The game UI layer

A game needs a HUD and menus: health and ammo, a crosshair, a prompt, a
pause menu, a lobby. The engine drew no text and nothing in screen space,
and the editor's panels are aether-ui, which does not belong in a game's
frame. #449 builds the layer in four slices; this page describes what is
built.

| Slice | What | State |
|---|---|---|
| 1. Glyphs | A TrueType reader and a signed-distance-field atlas baked from it | `ae3d.glyphs`, this page |
| 2. The overlay pass | Text and rectangles in the window's pixels, one draw after post, on both renderers | `ae3d.hud`, this page |
| 3. Layout | Anchors, DPI-scaled offsets, alignment, wrapping, clipping panels | not built |
| 4. Input | Focus and click through `ae3d.input`, a menu stack | not built |

## Glyphs

```aether
import ae3d.glyphs

face = glyphs.load("resources/fonts/PT_Sans-Web-Regular.ttf")
atlas = glyphs.bake(face, glyphs.DEFAULT_SIZE, glyphs.DEFAULT_SPREAD)
width, height = glyphs.measure(atlas, "E to get in", 28.0)
quads = glyphs.layout(atlas, "E to get in", 28.0)
// quads.count quads of 8 floats in quads.data: x0 y0 x1 y1 in pixels,
// y down from the text's top-left, then u0 v0 u1 v1 in the atlas
glyphs.quads_free(quads)
glyphs.atlas_free(atlas)
glyphs.typeface_free(face)
```

Text is drawn from a texture, and a texture of coverage -- the glyph as a
rasteriser fills it -- is sharp at the one size it was made at and
blurred or jagged at every other. A texture of distance is not: each texel
holds how far its centre is from the outline, signed, and the outline is
wherever the filtered value crosses the middle, at any scale (Green,
SIGGRAPH 2007). The same field gives an outline or a glow for a threshold
in the shader.

### The font

`resources/fonts/PT_Sans-Web-Regular.ttf` is PT Sans Regular (ParaType,
SIL Open Font License 1.1, the licence beside it in
`resources/fonts/PT_Sans-OFL.txt`): 443 KB, 720 glyphs, Latin and
Cyrillic, 1000 units to the em. It is a static TrueType font with its
kerning in a `kern` table, 24,030 pairs, which is what this reader reads.

### What is read

The table directory (a `.ttc` collection's first font), `head`, `maxp`,
`hhea`, `hmtx`, `cmap` formats 4 and 12, `loca`, `glyf` and `kern` format
0. A simple glyph is its quadratic contours, on-curve and control points,
with the on-curve points implied between two controls; a compound glyph is
its components, each through its 2x2 transform and placed by an offset or
by matching a point of its own to one already placed, nested up to eight
deep. GPOS is not read (an OpenType layout engine is not what a HUD needs),
nor CFF outlines (`.otf`).

Every read is bounds-checked against the file and its table. A font that
fails loads as null, and `glyphs.last_error()` says which table: "head
table missing or short", "table directory runs past the end of the file",
"not a TrueType font (unknown sfnt version)". A glyph that fails is left
blank and counted in the atlas's `broken`. A format-0 `kern` subtable
with more than 10,921 pairs overflows its u16 length (PT Sans's does), so
its size is taken from its pair count.

### The field

Each glyph's contours are flattened to segments: a quadratic is cut into
as many equal-parameter chords as its bend needs to stay within 0.02 atlas
pixels of the curve (a chord over a step h strays at most
|P0 - 2 P1 + P2| h² / 4). Each texel takes the distance to the nearest
segment, and its sign from the winding of the row's crossings left of it,
by the non-zero rule: that is the rule TrueType fills by, and a compound
glyph whose components overlap is solid where they overlap under it and
a hole under even-odd. Values are 8 bits: 0.5 is the outline, 0 and 1 are
the spread outside and in.

The default bake is 64 pixels to the em, the field 2.5 pixels either side
of the outline. Drawn at 12 px that is still half a screen pixel either
side, what antialiasing an edge needs. A regular weight's stem is about 80
units of 1000, 5.1 pixels at 64, and the texel nearest its middle is at
least 2 pixels in: it reads 0.9 or more. A game that wants thick outlines
or glows bakes with a wider spread, and the middle of a stroke then reads
less.

### The atlas

Printable ASCII, Latin-1 (U+00A0 to U+00FF: é ñ ü ¿ ¡ ° and the rest) and
the font's missing-glyph box, 192 glyphs, each in a rectangle of its own:
the outline's box in whole pixels, grown by the spread and a texel more so
the border reads 0 and a filtered sample off the edge blends with nothing.
Rectangles are packed in shelves, tallest first, into a power-of-two
texture: 1024 x 512 for PT Sans at the default bake, one byte a texel.

A glyph's metrics (`AtlasGlyph`) are in em units as the font gives them
(advance, left side bearing, box) and in atlas pixels as the quads use
them (the rectangle, its left edge right of the pen and its top above the
baseline, the advance). The font's kerning between the atlas's glyphs
comes with it, 2,645 pairs, so an atlas lays text out without the font.
A codepoint the atlas lacks draws as the missing glyph. More character sets, codepoint ranges and fallback faces are
[docs/fonts.md](fonts.md)'s.

### Layout

`measure` and `layout` take UTF-8 (a malformed sequence is U+FFFD, one
byte) at a pixel size: each glyph's advance, the kerning between it and
the one before, and a newline returns to the left one line lower, a line
being the font's ascender to descender plus its line gap. The first
baseline is the ascender below the top. `measure` gives the widest line
and the lines' height; `layout` a quad for each glyph that has something
to draw.

### The cache

Baking costs milliseconds a program would pay every start, so `bake`
keeps the atlas like the OBJ parse cache keeps a parse: a file under
`build/cache/fonts/` (or `AE3D_FONT_CACHE`; `off` turns it off), headed by
the font's absolute path, size and modification time and the bake's size
and spread. A bake whose font and parameters match reads it. The time is to
the second, so a font rewritten at the same size within the second of a
bake reads the older atlas. `bake_uncached` always bakes; `load_bytes`
takes a font already in memory, which is baked afresh.

### Measured

`tests/test_font.ae`, no window or GPU. The font's numbers are checked
against a separate reader of the same tables (a Python script over the
file's bytes). On the Windows machine of [performance.md](performance.md):

| What | Number |
|---|---|
| Font | 720 glyphs, 1000 units per em, ascender 1018, descender -276, 24,030 kern pairs |
| 'A' 'g' 'é' '0' | glyphs 36, 74, 171, 19; advances 585, 537, 508, 545 |
| 'A' / 'é' | 14 points in 2 contours / 40 in 3 ('e''s 35 and the accent's 5) |
| Bake, 64 px, spread 2.5 | 1024 x 512, 192 glyphs, 6.2 ms; read back from the cache 0.4 ms (4 ms the first time after it is written) |
| Stem of 'l', middle / 3 px outside it / counter of 'o' | 0.93 / 0 / 0 |
| The 0.5 contour against the outline, 41,658 crossings in every glyph | 0.40 px at most, 0.011 px on average |
| A texel's distance against the outline's, within the spread | 0.028 px at most |
| "Hello, world" at 32 px | 164.224 px wide: 5233 units of advance, 101 of kerning, exactly |
| "AV" at 100 px | 110.8 px, kerned 4.5 px closer |
| 200 copies of the font with 1-16 bytes overwritten | 139 loaded, 61 refused, 641 glyphs refused, no crash |

The worst of the 0.5 contour is at corners and joins (where the bar of
'H' meets its stems, the join of '4'): the field bends between two texels
there, and a line between their values cuts across the bend. Of the
23,662 horizontal crossings, 287 (1.2%) are more than 0.1 px off.

## The overlay

```aether
import ae3d.hud

// in a script's update, every frame
hud = engine.hud(e)
hud.rect(hud, 20.0, 660.0, 280.0 * health, 22.0, hud.rgba(0.2, 0.8, 0.15, 0.95))
hud.text(hud, 20.0, 16.0, 26.0, "${fps} fps", hud.rgba(1.0, 1.0, 1.0, 1.0))
hud.text_outlined(hud, 312.0, 654.0, 26.0, "${points}", white, black, 1.5)
width, height = hud.measure(hud, "Press E to open", 22.0)   // to centre it
```

The overlay is immediate: each frame a program says what is on the
screen this frame -- the bar at its length now, the count as it is now --
and the overlay draws that over the finished picture and forgets it.
Nothing is created for a label or kept for a bar, so nothing has to be
updated or taken away. `examples/game_hud.ae` is a frame counter, a health bar,
a crosshair and a centred prompt over a scene, as one script's update.

| Call | Draws |
|---|---|
| `rect(o, x, y, w, h, colour)` | a filled rectangle |
| `rect_outline(o, x, y, w, h, thickness, colour)` | its border, inside its edge, as four rectangles that do not overlap |
| `text(o, x, y, size_px, text, colour)` | UTF-8 text, its first line's top-left at x, y, `size_px` to the em; its width back |
| `text_outlined(..., outline, outline_px)` | the same over its glyphs grown by `outline_px` in another colour |
| `text_shadowed(..., shadow, offset_px)` | the same over a copy of itself offset down and right |
| `measure(o, text, size_px)` | nothing: the width of the widest line and the lines' height |
| `set_font(o, path)` | nothing: the font text is drawn in from now on, baked now |

Coordinates are the window's framebuffer pixels, y down from its
top-left, the way a screen is addressed. Colours are display values -- the
sRGB a colour picker gives -- with alpha, `hud.rgba(r, g, b, a)`. What
is asked for later is drawn over what was asked for earlier.

### A frame

The engine makes one overlay and hands it to its backend
(`Backend.set_overlay`). At the start of each frame it lets the last frame's
drawing go, so what `update`, `pose` and a script's `late_update` ask for is
that frame's. An engine behaviour's `late_update` runs after the draw, and
what it asks for is the next frame's.

A held frame (`frame.pause`, `AE3D_HOLD`) runs no update, so it keeps
what its scripts drew last. The menus and late updates drawn over it go
each frame, so nothing piles up. Before 2026-11-23 the overlay was cleared
after every draw, so a held frame showed no HUD, and the agent's
`snapshot` of a paused scene had none (`test_hud_hold`). `hud.mark`,
`hud.back_to` and `hud.drop_before` are the keeping and the letting go. `engine.over` -- the editor's engine over its own
renderer -- makes one too. It is cleared at the start of each
`engine.update`, so the owner's renders between two updates draw what the
first asked for. It reaches the renderer once the owner calls
`engine.show_overlay`, which the editor does for its viewport's engine
(#460), so a HUD script can be seen and tuned there. A second engine over
the same renderer (a play mode's client) keeps its overlay to itself.
`tests/test_overlay` checks this path on both renderers.

What is asked for becomes vertices at once: two triangles a quad, each
vertex its pixel, its place in the atlas, its colour and the distance
field's threshold (0.5 for a glyph as it is, lower for one grown outward,
below zero for a solid rectangle), nine floats. The renderer draws them
all in one call over the output after its post chain: blended by their
alpha, no depth, no culling, the frame's own alpha kept at one. One shader
does both, `VERTEX_OVERLAY` and `FRAGMENT_OVERLAY` in `ae3d.shaders`: the
field sampled, and blended across one screen pixel of it at the outline
(`fwidth`), whatever size the glyph is drawn at.

- **OpenGL.** `ae3d.gl` draws it at the end of the post pass, into the
  window or the offscreen target: the atlas as an `R8` texture, the
  vertices into one buffer each frame.
- **Vulkan.** `ae3d.vkoverlay` records it from Aether on contrib.vulkan.vk
  through `ae3d.vkframe`'s hooks, at their draw stage: after the meter
  reads the scene's light (a menu does not set the scene's exposure) and
  before the readback copies the frame (a capture is of what is shown).
  Its render pass loads the frame's image and leaves it in the layout it
  found it in; the atlas goes up through a staging buffer copied in the
  frame's own command buffer; the vertices are in a buffer for each frame
  in flight. `tools/generate_shaders.ae` compiles the same shader source
  for it at `#version 450`, where `VULKAN` is defined and picks push
  constants for the two numbers OpenGL takes as uniforms.

### Its font

The default font is PT Sans, baked the first time text is asked for, at
64 px to the em with a spread of 6 px (`hud.FONT_SPREAD`): the spread
is what an outline can grow into, 1.9 px at 24 px text and 3.8 at 48,
where the glyphs' own default of 2.5 stops under a pixel at 24. That atlas
is 1024 x 1024, 1 MB, baked in 13-15 ms and read back from the bake cache
in 1.6 ms. A program run from where `resources/fonts` is not says so once
and draws its rectangles without its text.

### Measured on screen

`tests/test_overlay.ae` draws a white rectangle, a half-transparent red
one, HELLO at 48 px and HUD at 24 px plain and outlined over a dark frame,
through each renderer's backend offscreen and through the engine on
OpenGL, reads the frame back, and asks about it in numbers. On the
Windows machine of [performance.md](performance.md):

| What | Number |
|---|---|
| The white rectangle | 255 in every channel of every pixel, ending at its edges to the pixel (y down) |
| Half-transparent red over the frame | red 137, the frame's 20 and 255 half and half, exactly |
| HELLO at 48 px | measured 137 x 62 px; 1509 pixels inked inside that box (17.8%), none beside or below it |
| HUD at 24 px | 295 pixels inked; 776 with an outline asked 2 px wide (1.9, what the spread gives) |
| The next frame, nothing asked for | none of it, every renderer |
| Vulkan against OpenGL | not a channel different, the frame over |
| 60 labels and 20 bars a frame (800 quads) | 0.02 ms of CPU to lay out |
| Draws | one, whatever is asked for |

Under the Khronos validation layer with synchronisation validation,
`examples/game_hud.ae` on Vulkan (windowed, captured) reports no error.

### Laid out

A HUD has to keep its place when the window changes size and its size
when the display is denser (#459). The engine tells the overlay the
screen it is drawn over at the start of every frame (`hud.set_screen`):
its size in pixels and the UI's scale. The scale is the window's content
scale (2 on a display of twice the density, set by the system), unless the
program sets one (`engine.set_ui_scale`, or `AE3D_UI_SCALE`).

- **Anchors.** `hud.place(o, anchor, dx, dy, w, h)` gives the top-left, in
  whole pixels, of a box of `w` x `h` points at one of nine anchors, offset
  in points. The box's own point sits at the anchor: its bottom-right
  corner at `BOTTOM_RIGHT`, its middle at `CENTRE`. `hud.px(o, points)` is
  a length in pixels.
- **Text.** `hud.text_box(o, x, y, width, size_px, text, colour, align)`
  wraps text at its spaces to a width, starts a new line at each newline,
  sets each line left, centred or right (`ALIGN_LEFT`, `_CENTRE`,
  `_RIGHT`) and returns the height it took. A word wider than the width
  gets a line of its own.
- **Text in the world.** `hud.world_text(o, x, y, z, size, text, colour)` is
  a label at a point in the scene, `size` tall to the em in the world's units,
  facing the camera; `world_text_upright` turns about the world's up only;
  `world_text_fixed` lies in a plane. `world_text_depth` decides whether what
  is nearer hides it, `world_text_pixels` sizes it in screen pixels instead,
  and `world_text_outline` and `world_text_shadow` outline and shadow it as
  `text_outlined` and `text_shadowed` do; all four are state until the frame's
  clear. It uses the same atlas and is drawn into the scene, not over it:
  docs/rendering.md, "Text in the world".
- **Clipped panels.** `hud.push_clip(o, x, y, w, h)` and `hud.pop_clip(o)`
  bound what is drawn to a panel, nested panels to where they meet. Each
  quad is cut to the clip as it is added, and the glyph or image area it
  shows is cut in proportion. Quads are upright, so the cut is exact,
  nothing is drawn past the panel, and the overlay is still one draw with
  no scissor state.
- **Shapes.** Rounded panels with borders and gradients, arcs and rings,
  circles, lines, paths and icons, a transform, and the trailing-block
  form `hudvg.draw(o) { panel(...) { radius(8.0) fill(c) } }`:
  [hud-vector.md](hud-vector.md).
- **Images.** `hud.image_load(o, path)` puts a picture (PNG, JPEG, TGA,
  BMP, or a name given pixels by `picture.register_rgba`) on the overlay's
  1024 x 1024 RGBA image page, once per path, with its edge texels
  repeated one texel around it so filtering does not bleed into its
  neighbours. `hud.image(o, id, x, y, w, h, tint)` draws it. The page is the
  overlay shader's second texture (binding 1 on Vulkan, unit 1 on OpenGL),
  sent again when an image is added or replaced. A quad picks it by its threshold.
- **Live images.** Use `id = hud.image_rgba(o, name, pixels, w, h)` for a
  changing preview. Supply a separate buffer of `4 * w * h` bytes of RGBA8,
  bottom row first as in `picture.pixels`. The HUD copies it immediately.
  Draw with `hud.image` as above. The same name and dimensions replace
  the contents in place, even across `hud.clear`, without reserving more
  space. Update only when the pixels change, before drawing the overlay.
  Both renderers upload the whole page after an update. A dimension outside
  1 to 1022, null pixels, an empty name, an occupied picture or icon name,
  a change of size, or insufficient room returns -1 and leaves prior images
  intact. Use distinct names per HUD for distinct previews.

`tests/test_hud_layout.ae` runs on both renderers at 320 x 180 (scale 1)
and 400 x 240 (scale 1.5):

| What | Number |
|---|---|
| Nine anchored boxes | each white to every pixel where the anchor's definition puts it, nothing white one pixel past its edge |
| A rectangle and a word through an 80 x 40 clip | 3,200 pixels red inside, none inked outside |
| A clip inside a clip | 800 pixels drawn, the 20 x 40 where the two meet |
| A sentence wrapped to 130 px | inked from 16 to 134 (the box ends at 146), five lines, within the height returned |
| Right-aligned and centred words | ending at the width's end; centred to within 1 px |
| A four-colour image at four times its size | each quarter its own colour (255 in its channel, 0 in the others) |
| The same image at half alpha | 137, half over the frame exactly |
| Vulkan against OpenGL | 0 channels of the four frames apart |
| The engine over a renderer | its overlay's screen and scale are the engine's |

## Menus

`ae3d.menu` is what can be pointed at, clicked and typed into over the
frame (#484): a pause menu, settings, a lobby. A menu holds widgets laid
out like any overlay box (anchor, offset and size in points): buttons,
toggles, sliders, text fields and labels, optionally on a panel. Menus are
pushed onto the engine's stack (`engine.menus(e)`). The top menu takes the
input and the ones below are drawn under a veil. The engine processes the
stack after polling the input and before the updates, so a widget
activated this frame reads as activated in every script that frame. It
draws the stack over the HUD after the updates. The editor's engine does
the same, so a menu written for the game works unchanged in its viewport.

- **Pointing.** A click is a press and a release on the same widget: the
  topmost under the cursor (the last added, in the top menu, inside its
  panel). A press on a slider drags it.
- **Keys and pads.** Tab and Shift+Tab, the up and down arrows and the
  d-pad move the focus around the widgets in the order they were added,
  wrapping. Left and right move a focused slider by its step and set a
  toggle. Enter, Space and A activate. Escape and B pop a menu that may be
  closed (`set_closable`).
- **Text.** A focused field takes the typed text, ae3d.input's code points
  from GLFW's character callback (or `inject_text`), stored as UTF-8.
  Backspace removes a whole character, not a byte.
- **Rows that say what they are set to** (#568). A slider draws its label
  on the left and its value right-aligned in a column of its own: the
  number to its step's places, or words set with `set_value_text`
  ("x1.4", "70 degrees"). Its bar and knob run in a strip under both, so
  the knob never covers either. `choice(m, label, ..., "Clear|Rain|Dust
  storm", start)` steps through named options with left and right
  (wrapping) and moves on by a click or Enter. `set_label` changes any
  widget's words.
- **The game's input.** While a menu is open, the game's input reads at
  rest: no action down or pressed, no axis, no mouse movement, no wheel, no
  typed text. The menu reads the devices underneath (`input.raw_*`). The
  block holds for the whole frame in which the last menu closes, so the
  Escape that closes the pause menu does not reopen it. The click that
  pressed Resume fires no shot.

- **Themes.** A game's menus match its HUD: `menu.set_theme(stack, t)`
  draws every menu of a stack in `t`, and `menu.set_menu_theme(m, t)`
  gives one menu its own over the stack's (`clear_menu_theme` gives it
  back). A `Theme` is the veil over what is under a menu, the panel and
  its outline, a widget's face (at rest, under the cursor, pressed), the
  text and its dim kind, the accent and a field's ground.
  `menu.theme_default()` is the look every menu had, so a game sets only
  what it changes:

  ```aether
  brass = menu.theme_default()
  brass.panel = hud.rgba(0.2, 0.15, 0.1, 0.9)
  brass.accent = hud.rgba(0.85, 0.65, 0.3, 1.0)
  menu.set_theme(engine.menus(e), brass)
  ```

- **Taller than the screen.** A menu that does not fit the screen (more
  rows than a window is tall) is drawn and hit smaller, the whole of it,
  until it fits the screen less 12 points: its panel and widgets together,
  their text with them. Its last button is shown and is pressed where it
  shows. A menu that fits, however tight, is drawn as it was placed.
- **Scrolling** ([menu-scroll.md](menu-scroll.md)). A list of rows in a
  box of its own (`scroll_list`: an inventory, a save list, a quest log)
  or a panel whose widgets run past it (`scroll_panel`: a settings page)
  scrolls inside its clip by the wheel, by a drag with momentum and a
  spring back from past its ends, by its scrollbar's thumb, and by the
  keys and pad, which keep the selection in view. Rows may each have their
  own height; only those in view are laid out and drawn. The engine steps
  it each frame with `menu.advance`.

`examples/game_hud.ae` opens a pause menu with Escape or Start.
`tests/test_menu.ae` drives a menu with injected cursor, key, pad and text
events at 320 x 180 (scale 1) and 640 x 360 (scale 2):

| What | Number |
|---|---|
| A click where two buttons overlap | the front one's alone; each one's own its |
| A click between widgets, or outside the panel | nothing |
| A click 72% along a slider with step 0.1 | 0.7 |
| Typed "Zoë 7", Backspace, "!é", Backspace | "Zoë 7", then "Zoë !" |
| Tab x5, Shift+Tab, Down, pad Up, pad Down | focus 0 1 2 3 4 0 4 0 4 0 |
| A menu over another | takes the click; the one under it is unchanged |
| The game's reads through clicks, keys, text and movement with a menu open | none stirred |
| Escape closing the last menu, still held | no "pause" edge for the game |
| Drawn on both renderers | every widget where the hit test puts it, the focus ring round the focused one only; Vulkan within 360 channels of OpenGL |
| Nine rows of 40 on a screen 180 tall | made smaller to fit, every widget inside; the last button pressed where it is drawn; one that fits as placed |
| A theme on the stack, one on a menu, then cleared | drawn in the stack's, the menu's over it, the stack's again; a new stack in the default |
