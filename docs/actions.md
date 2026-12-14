# Actions: what the player can do here, and the prompt for it

Open this gate, pull this lever, pick up this key: the thing in reach and
in view that the player can use, its key and its label for the HUD ("E —
Open gate"), and the key held for it. They live in `ae3d.usable`, beside
the usable objects' slots, in the registry a world already keeps of what
can be used.

```aether,fragment
import ae3d.usable
import ae3d.physics

u = usable.usables_new(2.0)
gate_open = usable.action(u, gate, "E", "Open gate") {
    action_at(core.vec3(0.0, 1.1, 0.0))          // the handle, in the gate's frame
    action_reach(2.0)                            // metres from the eye
    action_angle(0.7)                            // radians off the look
    action_side(core.vec3(0.0, 0.0, 1.0), 1.4)   // used from in front
    action_hold(0.6)                             // the key held 0.6 s
    action_priority(1)
}
usable.sight(u, physics.sight_clear, p as ptr)    // not through walls

// Every frame:
a = usable.focus(u, eye, look)                    // the one to prompt for, or null
if usable.hold(u, a, input.down(i, "use"), delta) { open_gate() }
if a != null {
    hud.text(hud, x, y, 24.0, usable.action_prompt(a), white)    // "E — Open gate"
    ring(usable.hold_progress(u))                                 // 0 to 1
}
```

## What `ae3d.usable` was, and what is added

`ae3d.usable` (#908) is smart objects for figures: an object's slots (sit
here, work there) read from a kind file, found by tag within a reach,
claimed by one figure at a time, with the takes to play. It had no idea of
the player's view, a key or a label, a priority, an object being switched
off, line of sight or a key held for a time. Actions add those, in the same
registry: they are kept on the same `Usables`, gridded the same way (the
same cell keys and sorted runs), go with their object on `usable.remove`
and are found again where it is after `usable.moved`. A slot is where a
figure goes; an action is what the player does from where they stand.

## Focus

`focus(u, eye, look)` weighs the actions that are enabled, within their
reach of the eye (to their point, `action_at` in the object's frame),
within their view angle of the look and, for one with a side, with the eye
within that side's angle (measured level). Of those:

1. the highest priority;
2. the lowest score, distance over reach plus `view_weight` times the angle
   off the look over the view angle (`view_weight` 1 by default, 0 for the
   nearest alone);
3. the first added.

When a sight check is given (`usable.sight(u, check, context)`) the ranked
ones are asked in that order until one is seen: one or two checks a frame,
not one an action (`sight_asked` says how many). `physics.sight_clear` is
one: a ray from the eye to the point that meets nothing before it, within
2 cm, but the action's own object's colliders. An action that needs no
sight (`action_sight(false)`) is never asked about.

## Holding

`hold(u, a, pressed, delta)` takes the focused action and the key's state
each frame and is true the frame it is used: at the press for a press
action (`action_hold(0)`), once held its seconds for a held one. The key
must be let go before it is used again; a key already down when the focus
arrives must be let go first, so walking up to a lever with the key down
does not pull it. Letting go early, the focus moving, or the action being
switched off starts the hold again. `hold_progress(u)` is how far through
it is, 0 to 1, for a ring on the HUD.

## The API

| Call | What it does |
|---|---|
| `usable.action(u, o, key, label) { ... } -> *Action` | An action at `o` with its key and label: at the object's origin, 2 m reach, 40 degrees of view, any side, a press, priority 0, needing sight |
| `action_at(point)` | The point used, in the object's frame |
| `action_reach(metres)`, `action_angle(radians)` | Reach from the eye; view half angle (pi: any way) |
| `action_side(direction, radians)` | Used from one side only (a zero direction: any) |
| `action_hold(seconds)` | Held for it (0: a press) |
| `action_priority(n)` | Over any lower in reach and view |
| `action_enabled(on)` | Off: never focused (a locked gate, a spent lever) |
| `action_sight(needed)` | Whether the eye must see it |
| `action_data(ptr)` | The game's own, read back with `action_get_data` |
| `action_key_label(a, key, label)` | Its key and label changed |
| `action_remove(a)` | Gone (an object's all go with `usable.remove`) |
| `action_prompt(a)`, `action_key(a)`, `action_label(a)` | The HUD's line, kept on the action (nothing made a frame) |
| `action_point(a)`, `action_object(a)` | Where it is now, for the prompt's place on screen |
| `focus(u, eye, look) -> *Action` | The one to prompt for, or null; `focus_every` the same without the grid |
| `hold(u, a, pressed, delta) -> bool`, `hold_progress(u)`, `held_action(u)` | The key held for it |
| `sight(u, check, context)`, `view_weight(u, w)`, `sight_asked(u)` | The registry's settings |

## What is checked

`tests/test_usable_actions.ae` (no window): the prompt and relabelling; the
lever looked at straight on before a nearer crate off to the side, and the
crate with the view weighed nothing; reach to the millimetre, the view
angle to a tenth of a degree, a side and a turned object, priority, ties to
the first added, an object removed and moved; sight passing over blocked
actions for the next with one check each and `physics.sight_clear` seeing a
chest past its own collider and not through a wall; 2,000 actions over
200 m by 200 m focused from 2,000 eyes giving what looking at every action
gives, every time, faster; and holding: a press used once a press, a 0.5 s
hold on its fifth 0.1 s frame, progress, letting go early, the focus moving,
a key down before the focus, and an action switched off while held.
