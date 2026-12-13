# Fonts past Latin-1, fallback faces and rich text

A game's text is more than a HUD's frame rate: a Polish or Russian
translation, a quest line with a **name** in bold and an *aside* in
italic, an item's name in its rarity's colour, a button prompt with the
button's icon in the sentence, a Japanese title that wants its few dozen
characters from another font. ae3d's text already had most of what a
glyph needs -- a TrueType reader, a signed-distance-field atlas (sharp at
any size), kerning, outlines and shadows, wrapping and alignment
([docs/ui.md](ui.md)) -- and held printable ASCII and Latin-1 from one
face. This adds what was missing for those:

- **character sets** an atlas holds past Latin-1: Latin Extended-A and -B,
  Greek, Cyrillic, and the punctuation, currency and symbols a UI writes,
  and any codepoint ranges of the game's own;
- **fallback faces**: a character the face has not is taken from the next
  face that has it, scaled to the face's em;
- **rich text** in the overlay: `<b>`, `<i>`, `<color=#rrggbb>` and
  `<icon=name>` inline, wrapped in a box with its lines' spacing, and a
  paragraph builder that says one piece after another with an outline or a
  shadow.

```aether,fragment
import ae3d.hud
import ae3d.glyphs

// Once: the face, what it holds, and what it falls back to.
hud.font(ui, "resources/fonts/PT_Sans-Web-Regular.ttf") {
    charset(glyphs.SET_LATIN_EXT | glyphs.SET_CYRILLIC | glyphs.SET_PUNCTUATION)
    codepoints(0x4E00, 0x4E2F)                    // a game's own few CJK characters
    fallback("fonts/NotoSansCJK-Regular.ttf")     // for what PT Sans has not
}

// Every frame, as every overlay call is:
hud.paragraph(ui, 40.0, 40.0, 420.0, 22.0) {
    align(hud.ALIGN_LEFT)
    spacing(1.25)
    ink(hud.rgba(0.95, 0.92, 0.85, 1.0))
    shadowed(hud.rgba(0.0, 0.0, 0.0, 0.6), 2.0)
    say("<b>The ferryman</b> waits by the <color=#7fd3ff>river</color>.")
    gap(0.5)
    say("<i>Bring him three coins.</i> <icon=coin>")
}
hud.rich(ui, 20.0, 400.0, 24.0, "Press <icon=pad_a> to <b>jump</b>", white)
```

Every builder call is a plain function too: `hud.font(ui, path)` returns the
font asked for and `hud.charset(f, sets)`, `hud.codepoints(f, a, b)`,
`hud.fallback(f, path)` add to it; `hud.paragraph(ui, x, y, w, size)`
returns the paragraph and `hud.align(p, a)`, `hud.say(p, s)` and the rest
act on it (`tests/test_fonts.ae` holds the two forms to the same atlas and
the same vertices).

`examples/fonts.ae` draws a page of it -- a Polish, a Russian and a Greek
line, a quest's paragraph with its icon, rarity-coloured item names, and a
fallback face's characters -- on Vulkan or OpenGL.

## Character sets

| Set | Codepoints | PT Sans has |
| --- | --- | --- |
| `SET_LATIN1` (always) | printable ASCII, U+00A0 to U+00FF | 191 |
| `SET_LATIN_EXT` | Latin Extended-A and -B, U+0100 to U+024F: Polish, Czech, Slovak, Hungarian, Turkish, Romanian, the Baltic languages | 108 |
| `SET_GREEK` | U+0370 to U+03FF | 4 (Ω, π, ...) |
| `SET_CYRILLIC` | U+0400 to U+04FF: Russian, Ukrainian, Belarusian, Serbian, Bulgarian | 210 |
| `SET_PUNCTUATION` | U+2010 to U+21FF: dashes, curly quotes, the ellipsis, the bullet, ‰, currency signs (€), ™ and the letterlike symbols, arrows | 53 |

A set holds the codepoints of its blocks a face has (or a fallback has);
`codepoints(first, last)` adds a range (up to `glyphs.MAX_RANGES`), which is
how a game with CJK text holds the characters it uses -- a few hundred or
a few thousand, not the 20,000 of the block. An atlas of every set over PT
Sans is 567 glyphs (192 for Latin-1 alone).

`glyphs.missing(atlas, text)` counts the characters of a text an atlas would
draw as the missing box, and `hud.font_missing(ui, text)` asks the
overlay's: a game's localisation check, run over its string table.

## Fallback faces

`fallback(path)` names a face a character is taken from when the face has
it not -- in order, up to `glyphs.MAX_FALLBACKS`. A fallback's glyph is
baked at the atlas's pixels to *its own* em (so a font of 2048 units sits
with one of 1000 at the same size), and its advance and box are put in the
face's units; it is laid out as the face's own are, kerned with nothing
(kerning is a face's own pairs). `glyphs.from_fallback(atlas, c)` says
where a glyph came from. The face's own characters stay its own: a fallback
that has an 'A' does not replace the face's.

## Rich text

| Markup | What it does |
| --- | --- |
| `<b>...</b>` | bold: the glyph grown by its field, `hud.BOLD_GROW` (0.021) of the em each side, and set wider by twice that -- what FreeType's emboldening does |
| `<i>...</i>` | italic: the glyph slanted by `hud.ITALIC_SLANT` (0.2, about 11 degrees) about its baseline |
| `<color=#rrggbb>` or `#rrggbbaa` ... `</color>` | the run's colour; nested, the innermost |
| `<icon=name>` | an icon from the overlay's image page (`icon_from_svg`, `icon_from_path` or `image_load`'s name), an em square sitting on the baseline, in the run's colour |

A tag closes the last of its kind; a `<` that begins none of these is a
character, so "a < b" and "<3" are written as they are. Tags take no room
and do not break kerning: "A<b></b>V" is kerned as "AV".

| Call | What it does |
| --- | --- |
| `rich(ui, x, y, size, s, colour)` | the text at x, y, its newlines starting lines; its widest line's width |
| `rich_box(ui, x, y, width, size, s, colour, align, spacing)` | wrapped to `width` at its spaces, and between two CJK characters (which are not spaced); each line aligned; lines `spacing` line heights apart; the height it took |
| `rich_width`, `rich_height` | what the two would take, drawing nothing |
| `paragraph(ui, x, y, width, size) { ... }` | a box said into piece by piece: `align`, `spacing`, `ink` (its colour), `outlined(colour, px)`, `shadowed(colour, px)`, `say(text)`, `gap(lines)`; `paragraph_height(p)` how far it has said |

The faux bold and italic are a distance field's: one atlas, any size, at no
cost past the quads. They are not a family's own bold and italic, which
are drawn differently (a bold's counters, an italic's single-storey a); a
game that wants those bakes the face and draws its headings in it.

## What it reuses, and what is new

- **`ae3d.glyphs`**'s atlas is the one atlas: a spec's bake
  (`glyphs.bake_spec`) is the plain bake with a longer list of codepoints
  and, for a fallback's glyph, another face's outline through the same
  flattening and the same field. A spec of Latin-1 and no fallback bakes
  the plain atlas to the texel. The bake cache keys a spec's bake by its
  sets, its ranges and each fallback's path, size and modification time
  besides the face's, so a game's second run reads it back.
- **`ae3d.hud`**'s quads are the ones its text was always drawn with: a
  rich glyph is the same quad from the same atlas at the same threshold;
  bold lowers the threshold (`grown_edge`, as `text_outlined` grows its
  outline), italic draws the quad turned (`corners`, as the shapes do), an
  icon is `icon`. Nothing in the shaders or the renderers changed, so a
  rich text is drawn by both renderers in the overlay's one draw call.
- What is new is the markup, the line breaking over styled runs (the
  overlay's `text_box` wraps one style's text by measuring substrings; the
  rich layout walks glyph by glyph so a line can change style mid-word),
  and the paragraph.
- Nothing changes for a program that does not ask: the default font is
  baked as before, `text`, `text_box`, `text_outlined` and the world text
  draw as before (`examples/game_hud.ae` and `examples/world_labels.ae`
  draw 0 pixels differently from before, on both renderers).

## What it does not do

- **Complex scripts**: Arabic's joining, Indic's reordering and conjuncts,
  Thai's stacking need a shaping engine (HarfBuzz's job) and GPOS/GSUB,
  which `std.truetype` does not read. Text is laid out a codepoint a glyph,
  left to right.
- **CFF outlines** (`.otf` with PostScript curves) are not read; most
  game fonts ship as TrueType, and many OpenType families have a TrueType
  build.
- **On-demand paging**: an atlas holds what its spec asked for, baked
  before its first draw. A game whose text is open-ended in CJK (chat)
  bakes the characters it expects; a page baked as characters arrive is
  future work.
- **Multi-channel distance fields** (MSDF) keep a glyph's corners sharp
  when it is drawn far larger than it was baked; the single-channel field
  baked at 64 px rounds a corner a little past about 200 px.

## Tests

`tests/test_fonts.ae`:

- a spec of Latin-1 alone bakes the plain atlas to the texel and the glyph;
  each set adds exactly the glyphs PT Sans has of it (108, 210, 4 and 53,
  counted separately with fontTools); a Polish and Turkish line, a Russian
  pangram, a typographic line and Greek lose their missing boxes; the
  face's kerning and measures are unchanged;
- a fallback test font of 2048 units to the em
  (`tests/fixtures/fonts/make_fallback_font.py`) gives alpha and U+4E2D and
  not 'A' or Omega, which PT Sans has; its advance and box in the face's
  units; its field the triangle and the cross it draws; no kerning across
  faces; the cache gives a spec's bake back whole and keys another's apart;
- rich text: tags take no room, bold is wider by twice its growth a glyph,
  italic not; unknown tags and a lone `<` are text; kerning holds across a
  tag; a box wraps to two lines and spaces them; colours, a bold's lowered
  threshold, an italic's slant (to 0.01 px) and an icon reach the vertices;
  a paragraph's pieces follow one another; block and plain calls draw the
  same; a font that cannot be read keeps the one in use;
- drawn on OpenGL and Vulkan: a bold word inks more than its regular, an
  italic leans right where an upright does not, red and green spans are
  red and green, a Cyrillic line and a fallback's cross are drawn, a box
  inks nothing past its width and wraps; Vulkan's frame against OpenGL's.
