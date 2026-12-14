# The game's clock: pause, slow motion, a step at a time

One clock for the game beside the wall's. The engine runs every frame's
seconds through it: the world takes the game's seconds, and what has to keep
real time -- the input, the menus, a camera flown about a paused scene, the
sound -- takes the real ones. Pause, bullet time eased in and out, fast
forward, and single steps for looking at a simulation one fixed step at a
time are calls on it.

```
c = engine.engine_clock(e)

gametime.slow_motion(c, 0.15) {      // a burst of bullet time
    ease_in(0.2)                     // real seconds down to 0.15
    hold_for(1.2)                    // real seconds at it
    ease_out(0.5)                    // real seconds back to where it was going
}

gametime.pause(c)                    // the pause menu opened
gametime.step(c)                     // one fixed step, then held again
gametime.resume(c)
gametime.scale_to(c, 2.0, 0.4)       // eased to double speed in 0.4 s
gametime.set_scale(c, 1.0)           // at once
```

`examples/time_control.ae` is a meadow with swaying trees, a flock, a
bouncing ball and a turning crate on the game's clock, and a HUD and a pause
menu on the real one: B for a burst of bullet time, 1 to 4 for speeds, N for
a step, Escape for the pause menu, whose list of speeds scrolls while the
game stands still.

## What runs on which clock

The loop's real seconds are what they were: the wall's between frames,
through the frame pacer under vsync (`ae3d.pacing`), clamped at a quarter
second, or the fixed tick (`AE3D_TICK`). The game's clock turns them into
the game's seconds; at a scale of 1, not paused, they are the real ones to
the bit (`clock_frame` hands back the very value), so a game that never
touches the clock runs as it did.

| On the game's seconds | On the real seconds |
|---|---|
| the fixed steps (physics, particles, everything in `fixed_update`) | the input (`input.poll_frame`), its repeats and edges |
| the clips (`anim.registry_advance`) | the menus (`menu.advance`: a list flung in a pause menu glides) |
| every behaviour's `update` and `late_update`, and `engine_delta_time` | the engine's fly camera and its wander |
| the wind's clock, and with it the swaying, the gust drift, the cloud and sky drift (`core.wind_advance`) | the eye's adaptation to the light |
| the pushers and their fading marks (`core.pushers_advance`) | the frame rate the engine reports |
| the renderers' scene clock, the shaders' time: caustics, embers (`platform.scene_time`) | a behaviour marked `engine.behaviour_real_time(b, true)` |
| what a program advances from its update with the `delta` it is handed: creatures, water and its ripples and wakes, ribbons, weather | `engine_real_delta_time(e)` |

Marked real time by the engine: the audio mixer's late update (`ae3d.audio`:
fades, ducks, placing), the synth's feed (`ae3d.synth`: fed by the game's
seconds a pause would starve the stream), and the orbit camera
(`ae3d.orbitcam`: it turns at the player's speed in a slow motion and while
paused, a photo mode). A program marks any of its own the same way, or turns
one of those back with `behaviour_real_time(b, false)`.

A real-time behaviour's `fixed_update`, if it has one, still runs on the
game's fixed steps: a fixed step is the game's.

Paused, the updates still run, with no seconds: a game's script sees its
input and can resume. The fixed steps do not, the clips stand, and the
frame's share of the next step (`engine_step_fraction`) stands with them, so
what the steps moved is drawn where it was. A frame drawn while paused is the
frame drawn before it, to the pixel (on both renderers, `tests/test_time.ae`).

The shaders' time: at a fixed tick the engine's clock is the ticks' sum,
and it adds the game's seconds now. On the wall's clock it is the monotonic
clock held back by the seconds the game did not take
(`platform.scene_clock_lag`); at a scale of 1 it is held back by nothing,
and is the clock it was.

## The clock (`ae3d.gametime`)

| Call | |
|---|---|
| `engine.engine_clock(e) -> *GameClock` | the engine's clock |
| `set_scale(c, s)` | the game's seconds a real second, at once; 0 .. `MAX_SCALE` (16); ends a ramp or burst |
| `scale_to(c, s, seconds)` | eased there over real seconds (smoothstep unless `easing(c, EASE_LINEAR)`) |
| `scale(c)`, `target_scale(c)`, `ramping(c)` | now, where it is going, whether a ramp or burst is under way |
| `pause(c)`, `resume(c)`, `set_paused(c, on)`, `toggle_pause(c)`, `paused(c)` | a pause keeps the scale to go back to, and holds a ramp where it is |
| `step(c, count = 1)` | the next `count` frames each advance exactly one fixed step and no more, then it is held; pauses a running clock; `resume` forgets steps owed |
| `steps_owed(c)` | |
| `slow_motion(c, low) -> *GameClock` | a burst: `ease_in(s)` (0.1), `hold_for(s)` (1.0), `ease_out(s)` (0.3), `return_to(scale)` (where it was heading), `easing(kind)`; in the block or as plain calls on what it gives back; starts on the next frame |
| `burst_phase(c)` | `BURST_NONE`, `BURST_WAITING`, `BURST_IN`, `BURST_HOLD`, `BURST_OUT` |
| `game_seconds(c)`, `real_seconds(c)`, `game_delta(c)`, `real_delta(c)`, `frames(c)` | what the frames came to |
| `clock_frame(c, real, fixed_step) -> float` | a frame through it (the engine calls it; a program with a loop of its own can) |
| `clock_new()`, `clock_free(c)`, `clock_reset(c)` | |
| `engine.engine_delta_time(e)`, `engine.engine_real_delta_time(e)` | the frame's game and real seconds |
| `engine.behaviour_real_time(b, on)`, `engine.behaviour_is_real_time(b)` | a behaviour's update and late update on real seconds |

Ramps, holds and bursts are counted in real seconds, so one eased into a
scale of 0 still ends, and a burst of bullet time lasts as long for the
player whatever the scale. Every call is one value in and one out: none
returns a tuple, so all of it is in the engine built as a shared library.

The burst's block setters take `_ctx` and resolve as every trailing block's
do; they are named `hold_for`, `return_to` and `easing` rather than `hold`,
`back_to` and `ease` because a builder is registered by its bare name, and
the engine has a dozen functions called `hold`.

## What it is built on, and why it is new

- The loop's real seconds are `ae3d.pacing`'s and `AE3D_TICK`'s, unchanged:
  the clock takes them as they come. The pacer smooths the display's
  refreshes; the clock decides how much of that the game gets. Two separate
  questions, two modules.
- The agent channel's hold (`frame.pause`, `AE3D_HOLD`) stays what it was:
  a debugger's freeze of the whole frame, no updates at all, so an agent
  reads the same frame twice. The game's pause is the game's: its scripts
  run, its menus work, its sound plays. A step asked for while held waits
  for the hold to end.
- A held frame and a paused one both hand the world no seconds, so the
  systems were already safe with a frame of 0 (the wind, the pushers, the
  creatures, the mover and the IK guard it); nothing below the engine's
  frame changed.
- `ae3d.campath`, `ae3d.animator` and `ae3d.character` have a `pause` of
  their own for their own playheads; those are a path's or an animator's,
  and run inside the game's clock.

## Measured (`tests/test_time.ae`)

The clock alone, through `engine_simulate` with no window, and through the
loop at a 64 Hz tick on OpenGL and on Vulkan (lavapipe), each of the loop's
runs a process of its own (the test starts itself again: virgl makes one GL
window a process). 97 checks, built from source and against `libae3d`:

- at 1, seven frames of odd lengths give the game the same seconds to the
  bit; 0.25, 2, a negative scale (0), one past `MAX_SCALE`;
- paused: no game seconds, the real ones go on, the scale is kept; a step is
  exactly one fixed step once, three steps three; resume forgets them;
- a 0.5 s smoothstep ramp is half way (0.625) at 0.25 s and there at 0.5 s;
  linear a quarter of the way at a quarter; a pause holds a ramp; one into 0
  ends;
- a burst: in for 8 ticks, held 32 at exactly 0.2, out for 16, its game
  seconds the ramps' areas; two clocks given the same frames agree to the
  bit;
- the engine's frame: at 0.5 four fixed steps in eight frames, game
  behaviours half the seconds and real-time ones all; paused, no steps, the
  step fraction stands, the shaders' clock is held back by the paused
  seconds; a step is one fixed step and the frame after none;
- the loop, on each renderer: paused, the wind's clock, the shaders' clock
  and a flock stand, a real-time behaviour keeps its tick in its update and
  late update, a menu's list scrolls on; a step moves the wind exactly one
  tick; two frames drawn while paused are the same to the pixel; the frame at
  17 ticks of game is the same to the pixel at full speed, at half speed over
  twice the frames, and with a pause and a step on the way; the frame a step
  drew is the one its game time draws at full speed.

At a scale of 1 the engine's frames are the ones it drew before, to the
pixel: `caustics`, `creatures`, `wakes_ribbons` and `campfire` at
`AE3D_TICK=60`, against the engine before the clock, on both renderers.

## Not built

- Sound that follows the game's clock: a game's sounds slowing in pitch with
  a slow motion, or stopping with a pause. The mixer keeps real time so a
  pause menu's sounds play; a program pitches or pauses its own sources from
  `gametime.scale` and `gametime.paused`.
- A per-system scale other than real or game (a slow-motion player in a
  world at full speed): a behaviour can scale its own `delta` by anything.
- Networked games: a session's clock is the wall's (`ae3d.net` steps by
  `platform.time()`), and a scale every peer agrees on is the game's to send.
