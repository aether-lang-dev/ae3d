# Menus that scroll

Inventories, save-game lists, shop lists, quest logs and settings pages are
often longer than the panel they sit in. `ae3d.menu` scrolls two kinds of
thing, both clipped to their box with the overlay's clip stack (no shader
changes, so both renderers draw them the same way):

- **A list** (`scroll_list`): rows in a box of their own, laid out like any
  widget (anchor, offset and size in points). It is one widget of the menu,
  focused, hovered and activated like the others. Its rows can be any
  height, and only the rows in view are laid out and drawn.
- **A panel that scrolls** (`scroll_panel`): the menu's own widgets, placed
  as if the panel were tall enough for all of them. Whatever runs past the
  panel's bottom scrolls up into it.

Either one scrolls by the wheel, by a drag (which carries on with momentum
when you let go and springs back from past its ends), by its scrollbar's
thumb, and by the keys and pad, which keep the selected row or focused
widget in view.

## A list

The trailing block configures the list in the same style as
`creatures.flock` and `core.pusher`: `scroll_list` returns the list, and the
calls in its block configure it through `_ctx`. Every call in the block can
also be made as a plain call on the returned list.

```aether
bag = menu.menu_new("inventory")
menu.set_panel(bag, hud.CENTRE, 0.0, 0.0, 420.0, 470.0)
items = menu.scroll_list(bag, hud.CENTRE, 0.0, -15.0, 380.0, 330.0) {
    rows(240, 30.0)                // 240 rows, 30 points tall
    gap(2.0)                       // 2 points between rows
    draw_rows(draw_item, null)     // the program draws each row in view
    scrollbar(6.0)                 // a bar 6 points wide; 0 for none
    friction(2.5)                  // a fling slows by e^(-2.5 t)
    bounce(true)                   // past the ends and back; false clamps
    smooth(14.0)                   // glides to where it is sent; 0 jumps
    start_row(1)                   // selected, and scrolled to
}
menu.row_height(items, 0, 40.0)    // one row taller: a heading
...
if menu.picked(items) >= 0 { equip(menu.selected(items)) }
```

Rows are set in one of three ways:

| Call | What it does |
|---|---|
| `rows(count, height = 28.0)` | `count` rows, each `height` points tall |
| `row(text, height = 0.0)` | one more row showing `text`, drawn by the list itself; `height` 0 uses the list's row height |
| `row_height(index, height)` | one row's own height. The list keeps per-row heights only once a row differs from the rest |

`set_row_count(list, n)` grows or shrinks the list. Rows added this way
take the list's row height.

**Drawing rows.** With `row(text)`, the list draws each row itself in the
menu's theme: the face colour (lighter under the cursor, darker while
pressed), the text, and an accent bar at the left of the selected row.
`draw_rows(drawer, context)` hands every row in view to the program:
`drawer(context, overlay, row, x, y, w, h, state)`, in pixels, already cut
to the list's box. `state` is made of bits: `ROW_SELECTED`, `ROW_HOVERED`,
`ROW_PRESSED`, `ROW_FOCUSED` (the list has the focus). A slot's icon and
count, or a save's picture and date, go here.

**Reading it.** `selected(list)` is the selected row (-1 for none), and
`set_selected(list, row)` selects one and scrolls it into view.
`picked(list)` is the row activated this frame (-1 for none): a click
(a press and release on the same row, without a drag) or Enter / Space /
A on the selected row. The list's widget (`list_widget(list)`) reads
`activated` in the frame a row is picked and `changed` in the frame the
selection moves. Pass it to `set_focus` to focus the list.

## A panel that scrolls

```aether
page = menu.menu_new("settings")
menu.set_panel(page, hud.CENTRE, 0.0, 0.0, 360.0, 260.0)
// ...eighteen rows of toggles, sliders and choices, placed 40 points apart,
// running well past the panel's bottom...
menu.scroll_panel(page) {
    scrollbar(6.0)
    smooth(14.0)
}
```

The page's height is measured from its widgets: everything from the
panel's top to the lowest widget's bottom, plus the same margin at the
bottom as above the first widget. When the keys or the pad move the focus
(Tab, the arrows, the d-pad), the panel scrolls the focused widget into
view with 8 points of room around it. A click does not scroll, so the
widget stays under the cursor until the button comes up. A drag that starts on a button or a toggle
scrolls the page and does not click it. A drag that starts on a slider
still moves the slider. Page Up and Down (and the pad's bumpers) move the
page by 90% of its height, and Home and End go to its top and bottom,
unless a text field has the focus. A menu whose panel scrolls is never
shrunk to fit the screen because of its widgets, only because of its panel.
`panel_scroll(m)` returns the Scroll back from a menu.

## How it moves

Everything a Scroll keeps is in points, as the menu is laid out, and is
turned into pixels only where it is drawn and hit. So it scrolls the same
way at any UI scale, and when its menu is made smaller to fit the screen.
`scroll_offset` is the number of points scrolled down from the top. It runs
from 0 to `scroll_max` = content - view.

- **The wheel.** Each notch moves `wheel_step` points (48 by default) over
  the list under the cursor, or over the panel when the cursor is in it but
  not over a list. A second notch during a glide adds on from where the
  first was heading.
- **A trackpad.** Precise scrolling -- a trackpad, a Magic Mouse, a wheel
  that spins free -- moves `precise_step` points a unit (10 by default) and
  follows at once, without gliding; the system's momentum after a flick
  arrives as more of it. GLFW's Cocoa backend gives a trackpad's travel
  times 0.1, so ten pixels of finger travel is a unit, and 10 points a
  unit is about a point a point -- as macOS's own lists move. At 48 points
  a unit, a trackpad scrolled about five times too fast. The platform sorts
  each GLFW event as it comes (`platform.scroll_is_precise`): a whole number
  of notches (1, -1, 2) is a wheel's, and anything with a fraction, or
  under one, is precise. A frame with both moves by each at its own rate.
  The constants are `menu.SCROLL_WHEEL` and `menu.SCROLL_PRECISE` in
  `src/ae3d/menu/module.ae`, and nobody has yet felt the 10 on every
  trackpad: tune it there, or per list with `precise_step`. A Windows mouse
  with a high-resolution wheel gives fractions of a notch too, and is read
  as precise.
- **Sideways.** The platform keeps the sideways scroll as well
  (`platform.scroll_delta_x`, `input.scroll_x`, `input.raw_scroll_x`); a
  list scrolls down and up only, and leaves it to the game.
- **A drag.** The content follows the cursor exactly, once the press has
  moved 6 points (before that it is still a click). Past an end it goes on
  a rubber band: `over * r / (over + r)` with `r` a quarter of the view, so
  it never goes more than a quarter of a view past the end. A list that
  clamps (`bounce(false)`) stays at its ends.
- **A fling.** While dragged, the speed is a running mean of each step's
  speed, with the last 40 ms counting most. Once released, the list keeps
  that speed. Each step moves it `v * t` and then slows it by
  `e^(-friction t)`, and it stops below 8 points a second. Moving out past
  an end, it slows by `e^(-24 t)` instead and never goes further than a
  drag could take it. Then the spring brings it back:
  `(offset - end) * e^(-spring t)` (12 a second), without overshooting,
  and settles exactly on the end. A press on a moving list catches it:
  the list stops, and that press clicks no row.
- **A glide.** The wheel, the page keys, the selection and `scroll_to(list,
  points, true)` send the list to a point, clamped to its ends. The
  remaining distance shrinks by `e^(-smooth t)` and the list settles
  exactly on the point once it is within a quarter of a point. With
  `smooth(0.0)` (or `scroll_to(..., false)`) it jumps.
- **The scrollbar.** The thumb's length is the share of the content in view
  (`view * view / content`, at least 20 points), and it sits as far down the
  track as the list is scrolled. Dragging the thumb moves the list in
  proportion. A press on the track above or below the thumb moves the list
  one page that way. Neither one selects a row or clicks a widget. The bar
  shows only when the content is taller than the view. A list's rows give
  up the bar's width to it. A panel's bar lies over the right edge of its
  panel.
- **The keys and the pad on a focused list.** Up and down (and the d-pad)
  move the selection one row. At the first row, up moves the focus to the
  widget before the list; at the last row, down moves it to the widget after.
  Page Up and Down (and the bumpers) move the selection by 90% of the view,
  and Home and End go to the first and last rows. The selected row is
  scrolled into view the shortest way. A list reached by the keys with
  nothing selected selects its first row.

**Time.** Nothing moves a Scroll in time except `advance(stack, seconds)`,
which steps every Scroll of every menu on the stack, or `scroll_step(scroll,
seconds)` for one. The engine calls `advance` every frame right after
`process`, under its own loop and under an owner's (the editor's). A
program that drives its own stack calls it as often. The same inputs and the
same steps always give the same scroll, bit for bit.

**Cost.** Each draw finds the first row in view (by arithmetic when every
row is the same height, by binary search over the row tops when they are
not) and lays out only the rows until the view is full. A list of 100,000
rows draws the same 9 rows and the same quads as a list of 20.
`rows_laid(list)` and `first_laid(list)` report what the last draw did.
Rows with their own heights cost one pass to recompute the tops after a
height changes.

## Queries and calls

| Call | |
|---|---|
| `scroll_list(m, anchor, x, y, w, h) -> *Scroll` | a list, one widget of `m` |
| `scroll_panel(m) -> *Scroll` | `m`'s panel scrolls its widgets |
| `list_widget(list)`, `list_scroll(m, id)`, `panel_scroll(m)` | between a list and its widget |
| `rows`, `row`, `row_height`, `gap`, `draw_rows`, `scrollbar`, `friction`, `bounce`, `spring`, `smooth`, `wheel_step`, `precise_step`, `start_row` | its settings, in the block or as plain calls |
| `selected`, `set_selected`, `picked`, `row_count`, `set_row_count`, `row_top`, `row_size`, `row_label` | the rows |
| `scroll_offset`, `scroll_max`, `scroll_view`, `scroll_content`, `scroll_velocity`, `scrolling`, `scroll_held` | where it is and how it moves |
| `scroll_to(s, points, animate)`, `scroll_by(s, points, animate)`, `scroll_into_view(list, row)` | sending it somewhere |
| `viewport_rect(o, s)`, `row_rect(o, list, row)`, `row_under(o, list, x, y)`, `thumb(s)`, `thumb_rect(o, s)` | where things are, in pixels (`thumb` in points) |
| `viewport_x` .. `viewport_h`, `row_x` .. `row_h`, `thumb_top`, `thumb_length`, `thumb_x` .. `thumb_h` | the same, one value a call (for a program built against libae3d) |
| `rows_laid`, `first_laid` | what the last draw laid out |
| `advance(stack, seconds)`, `scroll_step(s, seconds)` | time |

The calls that return several values (`viewport_rect`, `row_rect`,
`thumb`, `thumb_rect`, like `widget_rect` and `panel_rect`) are not part
of the engine built as a shared library (`--emit=lib` leaves tuples out of
its ABI), so each has a call per value that is: `viewport_x`, `viewport_y`,
`viewport_w`, `viewport_h`; `row_x(o, list, row)` .. `row_h`; `thumb_top`
and `thumb_length` (points); `thumb_x` .. `thumb_h`; `widget_x(o, m, id)`
.. `widget_h`; `panel_x(o, m)` .. `panel_h`. `tests/test_menu.ae` and
`tests/test_menu_scroll.ae` use those, and CI builds both against the
library.

The block's settings resolve the way every trailing block's do: a name the
program defines itself (a local `rows`, say) shadows `menu.rows` inside the
block. If that happens, rename the local or write `menu.rows(...)`.

`ae3d.input` gives the menu the wheel through the block that a menu puts on
the game's input (`input.raw_scroll`, and of it `input.raw_scroll_precise`
the precise share), the same way it gives keys through `raw_key`. A test
injects a wheel's notches with `input.inject_scroll` and a trackpad's
units with `input.inject_scroll_precise`. `ae3d.platform` names Page Up, Page Down, Home and End.

## Example and tests

`examples/menu_scroll.ae` opens an inventory of 240 items whose rows the
program draws (a swatch, a name, a count), with a taller heading row for
each category. Clicking an item or pressing Enter on it equips it. Its
Settings button opens a page of eighteen rows in a panel with room for six.

`tests/test_menu_scroll.ae` drives lists and panels with injected wheel,
cursor, key and pad events, at 60 steps a second, at UI scales 1 and 2:

| What | Number |
|---|---|
| 100 rows of 20 in a view of 160 | content 2000, scrolls 0 to 1840; a notch 48; 5 notches up stop at 0, 100 down at 1840 |
| A smooth notch | `48 - 48 e^(-14/60)` after a step, by the formula; two notches settle on 96 exactly |
| A trackpad swipe of 70 pixels (ten events, GLFW's 0.1 a pixel) | every event read as precise; 70 points at once, no glide (not 336); an event a frame, the list where the fingers are each frame; notches -1, -1, -2 read as a wheel's and glide to 192; a notch and half a unit in one frame 53; `precise_step(20)` 30 for 15 pixels; sideways read, blocked from the game, moves no list |
| A drag of 60 points over 6 frames | moves 60; let go, about 530 points a second; a step moves `v t` and slows by `e^(-2.5 t)` exactly; stops; the same run again is the same to the bit |
| A tap on a flung list | stops it, picks nothing |
| Pulled 100 points past the top | under 40; springs back to exactly 0, never past it |
| Flung past the bottom | at most 40 past, back to exactly 1840; a list that clamps never leaves 0 to 1840 |
| 20 Downs, 10 Ups, End, Home, Page Down x2, LB, d-pad | rows 19, 9, 99, 0, 7, 14, 6, 8; scrolled 240, 180, 1840, 0, 0, 140; Up at row 0 and Down at row 99 move the focus out, and Up comes back with the selection kept |
| Thumb of 10 rows of 20 in 160 | 128 long; at the bottom at the end; dragged half its run, the list is half way; a long list's thumb is 20, and a press on the track pages 144 |
| Rows of 20, one of 60, gaps of 2 | row 11 at 282, content 1138; the tall row under a pixel, none in a gap; Down to it scrolls all 60 into view |
| 100,000 rows | 9 laid out and drawn, the same quads as 20 rows; far down, row 61728 first; with every tenth row 40 tall, the row at the top of the view first |
| A settings page of 10 toggles in a panel of 120 | holds 432; every focused widget scrolled wholly inside; the wheel, Page Down and Home; a click hits the scrolled widget; a drag from a toggle scrolls and flips nothing |
| Drawn on both renderers | rows only inside the list's box (none outside), cut at its edges, each where `row_rect` says; the thumb where `thumb_rect` says; a list in a scrolled panel cut to both; no text above the list; Vulkan within 0.1% of OpenGL |

Set `AE3D_MENU_SCROLL_PNG` to a directory and the test writes its frames
there as pictures.
