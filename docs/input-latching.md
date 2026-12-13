# Taps shorter than a frame

`ae3d.input` reads the keyboard and the mouse once a frame, at its poll. A
key polled that way is down or up *at the poll*, so a tap that goes down and
up between two polls is never seen: a quick jump key at 30 fps, a trackpad's
tap-to-click (often under 10 ms from press to release), a click on a menu
button while the frame is long. Two taps in one frame are one at best.

The engine now counts every press and release as GLFW reports it, between
polls, and the poll reads those counts with the levels:

```aether
in = engine.engine_input(e)
input.bind_key(in, "jump", platform.KEY_SPACE)

if input.pressed(in, "jump") { ... }          // a tap inside the frame counts
taps = input.press_count(in, "jump")          // 2 for a double tap inside one frame
```

Nothing a game writes changes. What the actions read:

| Between two polls | `held` | `pressed` | `released` | `press_count` |
|---|---|---|---|---|
| down and held (as before) | this frame on | this frame | -- | 1 |
| down and up again (a tap) | this frame | this frame | the next frame | 1 |
| down, up, down, up (a double tap) | this frame | this frame | the next frame | 2 |
| held, then up and down again | yes | this frame | this frame | 1 |
| up (as before) | -- | -- | this frame | 0 |

A tap is latched: it reads as if the key were held for one frame, so every
game that polls `held`, `pressed` and `released` sees it the way it sees a
short press, and an axis bound to the key deflects fully for that frame. A
held key let go and pressed again inside one frame is released and pressed in
the same frame, where polling saw nothing at all.

The menus (`ae3d.menu`) read the devices under the block through
`raw_key` and `raw_mouse`, which are latched the same way: a click shorter
than a frame presses and then releases a button over two frames, and
activates it, and a Tab tapped inside a frame moves the focus.
`raw_key_presses` and `raw_mouse_presses` give the counts under the block (a
double click inside one frame is 2). The HUD and `ae3d.usable` take their
input from the game or the menus, so they get the same.

## How

- `ae3d.platform` sets a key callback and a mouse button callback on every
  window it makes. Each counts presses and releases per code (512 keys, 8
  mouse buttons) on the window's own record, beside the wheel's turns and the
  typed characters it already gathered the same way. A repeat is neither.
- `platform.edges_take(win)` moves the counts to the frame and starts again;
  `key_presses`, `key_releases`, `mouse_presses`, `mouse_releases` read the
  frame's. `input.poll` takes them once a frame, before the actions are
  worked out.
- An injected key or button (a test, the agent channel, a replay) counts its
  changes the same way: `inject_key(in, k, true)` then `inject_key(in, k,
  false)` before the next poll is a tap. `inject_clear` forgets taps not yet
  polled.

`platform.key_down`, `engine_key_down` and `engine_mouse_down` are the
device's level, as they were. A gamepad is polled (GLFW has no callback for
its buttons), so a press shorter than a frame on a pad is not seen.

## Checked

`tests/test_input.ae` injects taps, double taps inside a frame and across two,
a held key let go and pressed again, a tapped axis key, a tap under the menu's
block and a tap cleared before the poll; and calls GLFW's own callback
symbols on a hidden window between polls, with the key up at every poll, for
the window's path. `tests/test_menu.ae` clicks a toggle and taps Tab inside a
frame.
