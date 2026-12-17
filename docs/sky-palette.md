# The sky palette: a day's colours by the hour

A day is not one look: a pink dawn, a white noon, an orange dusk and a
blue night, with a fog and a grade to each. `ae3d.skypalette` keys the
look of the hours that matter and eases every hour between them, on top of
the engine's own day (`engine.set_time_of_day`), on Vulkan and OpenGL.

```aether,fragment
import ae3d.skypalette

day = skypalette.palette() {
    key(6.0) {                           // dawn
        sun(1.0, 0.62, 0.42, 0.9)        // the key light's colour, and its strength: a share of the hour's own sun
        tint(0.95, 0.55, 0.60, 0.30)     // the sky pulled 30% of the way toward pink
        fog(0.85, 0.62, 0.58)            // the fog's colour
        fog_range(40.0, 900.0)           // and its reach, metres (turns the fog on)
        look(1.05, 0.95, 0.92, 1.1, 1.0) // a grade: multiplied by (1.05, 0.95, 0.92), saturation 1.1, contrast 1
    }
    key(12.0) {                          // noon: what it leaves out is the hour's own
        look(1.0, 1.0, 1.0, 1.05, 1.03)
    }
    key(18.5) {                          // dusk
        sun(1.0, 0.50, 0.25, 1.2)
        tint(1.0, 0.5, 0.25, 0.35)
        grade_with(dusk_grade)           // a grade the engine loaded (engine.load_grade)
    }
    key(23.0) {                          // night
        sun(0.5, 0.6, 1.0, 1.0)          // the key light is the moon by now
        ambient(0.2, 0.25, 0.5, 0.004)   // a fill from overhead, a share of a clear noon sun
    }
    clock(6.0, 0.05)                     // from six, an hour every 20 seconds
}
skypalette.palette_attach(day, e)        // the engine's frames move the clock and apply it

skypalette.palette_apply(day, e, 17.25)  // or the hour of the program's own clock, each frame
m = skypalette.palette_at(day, 17.25)    // the look at an hour, without an engine
```

Each setter is a plain call too, the key or the palette first:
`skypalette.sun(k, 1.0, 0.6, 0.4, 1.0)` on `k = skypalette.key(day, 7.0)`.

## Presets

`preset_clear()` (the engine's clear day, graded: a cool dawn, a plain
noon, a warm dusk, a blue moonlit night), `preset_golden()` (long warm
hours, amber haze, an ochre night) and `preset_storybook()` (a pink dawn,
a saturated noon, a violet dusk, a teal night, each fog the key's colour);
`preset_named("golden")` by name. Each is a palette like any other: add a
key to it, or change one, before attaching it.

## What a key sets

| Part | Setter | Applied as | Left out |
|---|---|---|---|
| Sun | `sun(r, g, b, strength)` | the key light's colour; its intensity the hour's sun (`sky.sun_intensity`, the moon's at night) times `strength` | the sky's sun colour for that hour, strength 1 |
| Sky | `tint(r, g, b, amount)` | the sky's overcast (`engine.set_sky_overcast`): the sky pulled `amount` of the way toward the colour at its own brightness | no tint |
| Fog | `fog(r, g, b)`, `fog_range(start, end)` | the engine's fog (`engine.set_fog`); a range turns it on | the horizon's colour for that hour, as the engine's day gives it; the scene's own reach |
| Ambient | `ambient(r, g, b, strength)` | a shadowless light of the palette's own from straight overhead | none |
| Grade | `look(r, g, b, saturation, contrast)` or `grade_with(handle)` | the frame's grade (`engine.set_grade`): the two keys' grades blended | the neutral grade |

A part no key sets is never touched: a palette of looks alone grades the
engine's day and leaves its sky, fog and light as the hour makes them. A
part some keys set and others leave out takes, at the keys that leave it
out, the value the hour would have had there.

## Between the keys

Each colour and strength is eased along a uniform Catmull-Rom curve
through the two keys about the hour and the one on either side, round the
day (the last key goes on to the first, so 23:00 to 05:00 is one span),
with no corner at a key where the straight line has one; negative values
are held at 0. `smooth(false)` in the block (or `palette_set_smooth`) is
straight from key to key. A tint and an ambient are eased premultiplied by
their amount, so a tint fading toward a key without one keeps its colour
to the end instead of passing through grey. The grade is blended straight
from one key's grade to the next's, by the share of the span gone.

## What it builds on

- **The engine's day** (`engine.set_time_of_day`, `ae3d.sky`): the sun's
  way across the sky by the hour, the procedural sky (Preetham's) drawn
  from it, the moon as the key light at night, the fog taking the
  horizon's colour. The palette sets the hour first, then colours what the
  hour made; nothing of the day's model is written again.
- **The overcast** for the sky's tint: it already pulls a painted or
  procedural sky toward a colour at its brightness, on both renderers.
  The scene's sky light is captured each frame from that sky, so the
  light the sky casts (#655) takes the tint too. A palette is the second
  writer of the overcast after `ae3d.weather`; under a storm, leave the
  tint out of the palette.
- **The grade** (`ae3d.grade`, `engine.set_grade`), which blends two
  grades and was made for exactly this. `grade.toned(size, tint,
  saturation, contrast)` is new: a grade from numbers, so a preset needs
  no file. The looks are made into the engine's grades the first time the
  palette is applied, with one neutral grade for the keys without one,
  and freed with the palette.
- **The fog** (`engine.set_fog`) as it is.
- The ambient fill is the one new light: the scene's ambient proper is its
  sky light, which the tint already reaches, and the engine has no flat
  ambient term to scale (no shader was changed). A shadowless directional
  light from overhead lights what faces up and nothing beneath, which is
  what a moonlit night's blue wants; `palette_fill(p)` is it.

The clock is the palette's own and goes nowhere else: `clock(hours,
hours_per_second)`, moved by the engine's frame seconds when attached. A
game with a clock of its own leaves the rate at 0 and calls
`palette_apply(p, e, hours)` with its hour.

## The suite

`tests/test_sky_palette.ae`: the keys (empty is the hour's own; at a key
it is the key's; straight halfway is the mean; the day wraps; eased it has
no corner or step at a key and the straight line has one; order and a
second key at an hour; a tint fading keeps its colour; a part left out is
the hour's); on an engine (the light's colour and strength, the fog, the
overcast, the hour, the grades made once and blended, the fill, the clock,
the presets; `grade.toned` against the neutral grade, grey and a tint);
and drawn through an engine over each renderer: a tinted dusk's sky
bluer, a look's frame redder, the fill lifting the night, the two
renderers moving alike. `examples/sky_palette.ae` runs a day in two
minutes over a village, the presets on 1, 2 and 3.
