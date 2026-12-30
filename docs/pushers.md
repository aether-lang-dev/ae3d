# Pushers: what moves through the plants

A walker crossing a meadow, a car down a verge, a ball rolled through wheat,
a blast: each bends the plants round it aside, and they stand again behind
it. The world's **pushers** are one list, as the wind is one field
([wind-and-grass.md](wind-and-grass.md)), and everything that bends reads it:

- the engine's grass ([ae3d.grass](wind-and-grass.md)) bends away from
  them, every blade from its root, on the CPU's cells and on the device's;
- a model the program marks as foliage (`core.model_set_pushable`) bends
  away from them from its origin up: bushes, reeds, a row of stalks drawn
  as instances;
- a program's own lit hooks ([lit-hooks.md](lit-hooks.md)) are handed them,
  and bend by them as they like.

A pusher touching a body of water that has wakes stirs it as well
([wakes.md](wakes.md)): a pusher of strength 0 bends nothing and only
stirs.

Nothing is bent unless a program adds a pusher: with none, and with no model
marked, every frame is drawn as it was.

```aether,fragment
// A pusher that follows the hero wherever it goes, and one dropped by a
// blast for a moment.
hero_push = core.pusher(0.0, 0.0, 0.0) {
    pusher_reach(0.9)                 // metres round it
    pusher_strength(1.0)              // 1 lays a plant over at its middle
    pusher_recover(1.5)               // seconds what it bent takes to stand again
    pusher_follow(hero, 0.0)          // stood on the hero's origin every frame
}
blast = core.pusher(x, 0.0, z) {
    pusher_reach(6.0)
    pusher_strength(2.0)
    pusher_recover(4.0)
}
core.pusher_remove(blast)             // the grass flattened by it rises over 4 s

// A bush that the pushers bend, 1.2 m tall.
core.model_set_pushable(bush, 1.0, 1.2)
```

## The list

A **pusher** is a place `(x, y, z)`, a reach in metres, a strength, and a
recovery in seconds. Its strength is the lean it gives a plant at its very
middle: 1 lays a plant over (to about 75 degrees), 0.3 brushes it, up to 4
for a blast that flattens a wide ring at full lean. A plant is leaned away
from it across the ground by `(1 - r / reach)^2` of its strength at `r`
metres, none past its reach; and by less the further the plant's foot is
above or below it, none past twice its reach (a pusher on a bridge does not
part the grass under it). Put a walker's pusher at its feet, a ball's at the
ground under it.

**Recovery.** A pusher bends what it is over at full strength. As it moves
it leaves **marks** behind it, one each time it has gone 0.6 of its reach
from the last: a mark is a press where it was, whose strength falls to
nothing over the pusher's recovery, `(1 - t)^2` of it `t` of the way
through, so the plants spring up quickly and settle. A pusher removed leaves
a last mark where it stood, so what it bent rises rather than snapping up.
A recovery of 0 leaves no marks.

A plant under a press and the marks behind it is leaned the way of their
sum, but no further than the strongest of them alone: a pusher and the
mark it just left do not bend a plant twice as far, and two pushers either
side of a plant hold it up between them.

**The limits.** Up to `PUSHER_SLOTS` (64) live pushers and `PUSHER_MARKS`
(128) fading marks are kept; each frame at most `MAX_PUSHERS` (32) presses
reach the shaders: the live pushers first, in the order they were added,
then the marks, the newest (the strongest) first, as many as there is room
for. A pusher added past 64 is refused (null, said once); a mark past 128
takes the place of the most faded. 32 presses is a dozen walkers with
their trails at a walking pace, or a few cars at speed.

**The frame.** `core.pushers_advance(seconds)` makes the frame's presses:
each pusher following a model put where the model is drawn (after the
fixed steps' interpolation), the marks aged by the frame's seconds and new
ones dropped. The engine runs it once a frame just before it draws (a held
or paused frame ages nothing); a program driving its own loop or a backend
of its own calls it itself, before it renders. Each press is handed to the
shaders with last frame's place and strength, so a bend has its motion
vector, as the wind's sway has.

| Call | What it does |
|---|---|
| `core.pusher(x, y, z) { ... } -> *Pusher` | A pusher at reach 1, strength 1, recovery 1.5 s, the block's calls setting the rest. Null past `PUSHER_SLOTS`. |
| `pusher_reach(r)`, `pusher_strength(s)`, `pusher_recover(seconds)` | In its block: its reach in metres, its strength (0 to 4), and how long what it bent takes to stand again (0: at once, no marks). |
| `pusher_follow(m, lift)` | In its block: stood every frame on the model `m`'s world position, `lift` metres above it. A followed model freed leaves the pusher where it last stood. |
| `core.pusher_add(x, y, z, reach, strength) -> *Pusher` | The same without a block. |
| `core.pusher_move(p, x, y, z)` | Moved, from the next frame drawn. |
| `core.pusher_set(p, reach, strength)` | Its reach and strength changed. |
| `core.pusher_reach(p, r)` etc. | The block's calls, called with the pusher first. |
| `core.pusher_remove(p)` | Gone, leaving a last mark. Its record is reused by a later pusher: drop the pointer. |
| `core.pusher_live(p)`, `pusher_x(p)`, `pusher_y(p)`, `pusher_z(p)` | Whether it is live; where it is. |
| `core.pushers_clear()` | Every pusher and mark gone, nothing left bent (a scene ended). |
| `core.pushers_advance(seconds)` | The frame's presses made (the engine's, above). |
| `core.pushers_drawn()` | How many presses the shaders read this frame. |
| `core.pushers_at()`, `core.pushers_motion()` | Those presses, four f32s each: `(x, y, z, reach)` and `(strength, last strength, last x, last z)`. |
| `core.pushers_marks()` | Marks still fading. |

## What bends

**The grass.** Every blade of a grass field is leaned by the presses at its
root, bent from its root by the square of how far up it is, and swayed by
the wind on top. `grass.grass_field_set_pushable(f, response)` scales it: 1
as made, 0 for a field nothing walks through, up to 2 for a lush, whippy
grass. On the CPU's cells and on the device's blades alike, in the camera's
pass, the depth prepass and the cascades, so a parted field's shadow parts
with it.

**A model as foliage.** `core.model_set_pushable(m, response, height)`:
`response` how much (0, the default, not at all; 1 as the grass is),
`height` the height in metres above each copy's origin its bending is
measured against (a bush's, a stalk's). Each vertex is leaned by the
presses where it stands, at its copy's foot's height, and bent from that
copy's origin up -- its foot stays, its top goes furthest and sinks as it
goes over -- before the wind sways it. In every pass that draws the model:
the camera's, the prepass, the sun's cascades, the lamps' faces and the
pick, so what is picked, and its shadow, is where it is drawn. A pushable
model counts as moving for a lamp face's static layer, stays out of the
ray-traced shadows' static structure, and merges into a batch only with
models pushable alike.

A model with a lit hook bends after its hook and before the wind; a model
drawn through pipelines of its own (a crowd, the water) is not bent.

## In a program's own hooks

A hook that captures a `lithooks.WorldPushers` (`lithooks.world_pushers()`)
is handed the world's presses: the engine fills it each time it writes the
hook's values, on Vulkan and OpenGL, and its fields are placed when the hook
is made (no `field()` calls). `ae3d.shaders.lit` has the helpers:

| Helper | What it is |
|---|---|
| `pushed_lean_at(foot, time, clock, count, at, motion) -> vec2` | The lean the presses give a plant whose foot is at `foot`, for the frame `time` is (`v.time`: the lit pass runs a vertex hook for this frame and the last, `clock` saying which). |
| `pushed_lean(foot, count, at, motion, then) -> vec2` | The same for this frame (`then` 0) or the last (1). |
| `pushed_bend(p, foot, height, lean) -> vec3` | How far the vertex `p` of a plant `height` tall standing at `foot` moves under the lean. |

```aether,fragment
push = lithooks.world_pushers()
h = lithooks.hooks("reeds") {
    vertex() quote | v: HookVertex | {
        lean = pushed_lean_at(v.origin, v.time, push.clock, push.count, push.at, push.motion)
        moved = v.position + pushed_bend(v.position, v.origin, 1.4, lean)
        return HookVertex { position: moved, normal: v.normal, uv: v.uv, colour: v.colour, paint: v.paint,
                            local: v.local, origin: v.origin, extras: v.extras, eye: v.eye, time: v.time,
                            wind: v.wind, data: v.data }
    }
}
```

`examples/wheat_field.ae`'s hooks (`examples/lib/wheat`) add the lean to the
wind's in their own bend: the ball and the hare are two pushers following
their models, and the stalks they cross stand again behind them. A hook
calling the helpers with the capture's arrays has them as parameters in its
GLSL (`ae3d.gpu` writes a helper's fixed array parameter); on Metal a hook
that captures is not written yet ([lit-hooks.md](lit-hooks.md)).

## Where the presses are

They are the last struct of the world block (`ae3d.shaders.frame`'s
`Presses`, after `WorldState` and `Weather`): `at: vec4[32]` (x, y, z,
reach), `motion: vec4[32]` (strength, last strength, last x, last z) and
`count: int`, 1,040 bytes of a world block of 2,528. Only the vertex shaders
that bend by them declare them, padding past the Weather; the pixel shaders
declare the world block they did before there were pushers, every field at
the offset it had. (With the presses inside `WorldState` the Weather moved
a kilobyte on, and the masked layers of `test_vk_prepass` lost a fortieth of
what the depth prepass saves them on Venus, the same pixel shaders reading
the same values from a block laid out otherwise.) On Vulkan they are written
into every program's block with the wind (`wind_uniforms`) and reach set 2
once a frame; on OpenGL they are the uniforms `pushers`, `pusherMotion` and
`pusherCount` (`presses.at[0]` and the rest in the quoted shaders' names),
sent with the wind to each program that draws once
a frame. A model's push is the draw block's `sway.z` (response) and
`sway.w` (height), beside its wind sway, so the draw block is the size it
was. The lit, depth and pick vertex shaders test `sway.z > 0` and
`count > 0` before anything else, so a model not pushable, and every
model in a frame with no presses, runs what it ran before. Last frame's
y is taken to be this frame's: a press that rises or falls has a motion
vector across the ground only.

## What it does not do yet

- **The scene file and the agent channel** do not carry pushers or a
  model's push.
- **The water** does not read them: the presses are in the world block every
  shader of the scene's has, for a wake to read when the sea does.
- **More than 32 presses** in a frame drop the rest (the oldest marks first,
  then live pushers past 32); nothing picks the ones nearest the camera.
- **A plant's normal** is not turned as it bends, as the wind's sway does
  not turn it.
- **Metal** draws the scene's own bend (the lit shaders' MSL carries it);
  a hook reading `WorldPushers` captures, which Metal hooks do not do yet.

## Checked by

`tests/test_pushers_lean.ae`: the list (a press at full strength, a mark left
past the spacing that fades as `(1 - t)^2` and goes, a last mark on
removal, following a model and outliving it, at most 32 presses, cleared);
the lean run as plain Aether (away from a press, none past its reach or far
above it, a press and its mark no further than one, last frame's from last
frame's place, a lean of 1 lays a plant over no longer than it stood); a
hook's `WorldPushers` filled and written into its block.

`tests/test_pushers.ae`, drawn on OpenGL, on Vulkan and on Vulkan with the
blades placed on the device: a press bends the blades round it and not those 6 m off, half way through its
recovery they are rising and after it the frame is the one before any
pusher to the channel; a press bends a pushable stalk (the pick finding no
stalk where its top stood, its shadow moving) and not one 6 m away nor the
same stalk not pushable; and on OpenGL a hook reading the world's pushers
bends by them.
