# Wakes: what moves through water stirs it

A boat, a swimmer, a duck, a heron wading, a ball thrown in: each stirs the
water it moves through. `ae3d.wakes` does it for a body of water that asks
for it, over the ripples that water already draws
([ae3d.ripples](rendering.md), `water.simulation_set_ripples`), and it
reads the world's **pushers** ([pushers.md](pushers.md)). The pusher that
parts the reeds round a walker stirs the pond when the walker wades in.

```aether,fragment
import ae3d.ripples
import ae3d.wakes

// The pond's ripples, 32 m round its middle, and the wakes on them.
waves = ripples.ripples_new(256, 32.0, 0.0, 0.0)
water.simulation_set_ripples(sea, waves)
pond = wakes.wakes(waves) {
    wake_fade(5.0)                   // seconds a wake takes to die away
    wake_length(18.0)                // metres the V trails behind
}

// A boat: a pusher of strength 0 bends nothing, and still stirs the water.
boat_push = core.pusher(0.0, 0.0, 0.0) {
    pusher_reach(1.0)                // its size on the water
    pusher_strength(0.0)
    pusher_follow(boat, 0.0)
}

// Each frame, as before: the water's update stirs its wakes, then steps
// the ripples.
water.simulation_update(sea, delta)

// Something dropped in by hand: rings.
wakes.wakes_splash(pond, x, z, 0.3, 6.0)   // radius, metres a second
```

`examples/wakes_ribbons.ae` is a pond in a hollow: a boat running round it,
a duck paddling and bobbing, a ball dropped in every few seconds, and a
footpath and cart tracks on the bank ([ribbons.md](ribbons.md)).

## Two parts

**Rings.** Where a source touches the water it pushes a dip into the
ripples' field: as it moves (0.05 m for each metre it goes, stamped along
its path at most half its reach apart), as it bobs (0.25 m for each metre
it sinks), and as a splash where it drops in from above (the faster and
the wider, the bigger). The ripples' damped wave equation spreads each dip
as a ring and lets it die. That is what `ae3d.buoyancy` already did for a
floating body, now done for any pusher.

**The Kelvin wake.** A body moving through deep water leaves a V whose arms
open at 19.47 degrees (`KELVIN_ANGLE`, asin 1/3) either side of its track,
whatever its speed (Kelvin, 1887). The angle comes from dispersion, which
the ripples' non-dispersive field cannot model: its V is a Mach cone,
asin(c / v), and there is none at all below the ripple speed. So the wake
is drawn rather than solved. Each source keeps a **trail** of where it
went: a point every 0.35 of its reach, at most `TRAIL_POINTS` (96) of
them. Every frame the pattern is laid along that trail as an **overlay**
on the waves (`ripples.ripples_overlay`): the two arms, and the
transverse waves between them. Its crests are Kelvin's wavelength apart,
2 pi v^2 / g (`wakes_wavelength`), at the speed the source had at that
point. The pattern follows the track round a turn and grows in over the
source's reach. It thins as it spreads, fades over `wake_fade` seconds
behind a source that stops or goes, and ends `wake_length` metres back. A
faster source and a bigger one (by its reach, up to 2 m) make a bigger
wake.

The overlay is not stepped: it is made again each frame. It is drawn with
the waves (`ripples_encode` sums the two), and `ripples_height` reads it,
so a floating body rides a passing wake.

**Touching the water.** A source stirs the water when it is no more than
its reach above the level and no more than `wake_depth` metres below it. It
stirs most at the level and less the further it is either way. A walker on
the bank stirs nothing, and neither does a fish deep down. A heron wading,
with its pusher at its feet, does. The level is the water's resting level
(its model's height), handed in by `water.simulation_update`.

**Which pushers.** Every live pusher, each followed by its slot
(`core.pusher_in_slot`). A slot given to a new pusher, or a pusher moved
further in a frame than anything moves, is followed afresh from where it
now is, not swept across the pond. A pusher that is removed leaves its
wake to fade. For the creatures in a flock (`school`, a herd wading),
move a pusher of strength 0 to each one that should stir the water:
`core.pusher_move(p, creatures.position(...))`.

## Calls

| Call | What it does |
|---|---|
| `wakes.wakes(waves) { ... } -> *Wakes` | Wakes on the ripples `waves`, stirred by the world's pushers. The ripples carry it: `water.simulation_update` stirs it before it steps them. |
| `wake_strength(s)` | In its block: how big every wake is (1 by default, 0 for none, up to 4). |
| `wake_kelvin(share)` | The Kelvin pattern's share (1 by default, 0 for rings alone). |
| `wake_rings(share)` | The rings' share (1 by default, 0 for the pattern alone). |
| `wake_fade(seconds)` | How long a wake takes to die away behind its source (4 s by default). |
| `wake_length(metres)` | How far the V trails behind its source (24 m by default). |
| `wake_depth(metres)` | How far under the level a source still stirs the water (1 m by default). |
| `wake_pushers(on)` | Whether the world's pushers stir it (true by default). |
| `wakes.wakes_new(waves)` | The same without a block; the settings are then called with the wakes first. |
| `wakes.wakes_stir(wk, level, seconds)` | The frame's stir (see above). A program stepping ripples of its own calls it before `ripples_step`. |
| `wakes.wakes_splash(wk, x, z, radius, speed)` | A splash: rings from something `radius` across dropping in at `speed` m/s. |
| `wakes.wakes_free(wk)` | Gone: the ripples are no longer stirred, and the overlay is cleared. |
| `wakes.wakes_touching(wk)`, `wakes_trail_points(wk)`, `wakes_level(wk)` | The sources touching the water at the last stir; the trail points held; the level. |
| `wakes.wakes_wavelength(v)` | Kelvin's wavelength at `v` m/s. |
| `ripples.ripples_overlay(r)`, `ripples_overlay_height(r, x, z)` | The overlay field (float[n * n]); its height alone. |

## Cost and determinism

All of it runs on the CPU. The rings are a few `ripples_disturb` stamps a
source a frame. The pattern is a sum of small Gaussian patches over the
overlay's cells along each trail: eight boats with 24 m wakes on a 256-cell
field cost about 2 ms a frame here (test_wakes measures it). Nothing is
random. The same steps give the same water to the bit, so a game at a
fixed tick draws the same frames on Vulkan and OpenGL. The drawing is the
sea's own (the ripples' mask), so no shader changes.

`tests/test_wakes.ae` checks the numbers:

- the pattern is heaviest at 19.5 degrees off the track and next to
  nothing at 40, its two arms are alike, and nothing lies ahead of the
  boat;
- its crests are Kelvin's wavelength apart;
- it follows a curved track;
- it fades and is then gone;
- rings come from moving, bobbing and dropping in, and nothing from
  standing still, from the bank or from deep down;
- two runs give the same water;
- the water's update stirs it.

The suite also draws the wake on both renderers.
