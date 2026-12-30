# Fog that thins with height

The engine's distance fog (`engine.set_fog`, `core.fog_distance`) is the same
at every height: a hilltop 300 m off is as fogged as the valley floor at
300 m. Real mist lies in valleys. The fog now thins with height on request:
whole below a base height, thinning exponentially above it.

```aether
engine.set_fog(e, core.fog_distance(20.0, 400.0, core.vec3(0.7, 0.75, 0.8), 1.0))
engine.set_fog_height(e, 0.0, 0.04, 0.1)    // base, falloff a metre, floor
```

or on a `Fog` value, `core.fog_with_height(f, base, falloff, floor)`; or by the
hour in a sky palette's keys:

```aether
day = skypalette.palette() {
    key(6.0)  { fog_height(0.0, 0.08, 0.0) }      // a dawn mist in the valleys
    key(11.0) { fog_height(0.0, 0.0, 0.0) }       // burnt off by late morning
}
```

`AE3D_FOG_HEIGHT=base,falloff[,floor]` turns it on for any program, at the
scene's own fog (on at the scene's reach if it had none), to look at a world in
it. The Environment component keeps it with the scene (`fog height`, `fog
falloff`, `fog height floor`).

## What it is

The air's fog density at height `h` is 1 below `base` and
`exp(-falloff * (h - base))` above it; `floor` (0 to 1) of it is left however
high, so far mountains still haze a little. A falloff of 0.05 halves the fog
every 14 m, 0.01 every 70 m.

The distance fog is a ramp in distance, from `start` (none) to `end` (whole).
A sight line from the eye to a surface takes the mean density along it -- in
closed form, `(exp(-k h0) - exp(-k h1)) / (k (h1 - h0))` with the heights above
the base, the level limit `exp(-k h0)` -- and the ramp is read at the line's
length times that mean. So:

- in the valley, at the base, the fog is what it was;
- a tower's top stands out of the mist its foot is in;
- from a hill, the valley below is seen through clear air and then its mist.

The part of a line below the base is taken at the base (density 1), which is
exact for lines wholly above or below it and close for those that cross it.

`ae3d.shaders.lit`'s `fog_height_share` is the one function: the lit shader's
two fog sites (the scene's surfaces, its grass blades), its ray-query form,
and the sea's surface call it, on Vulkan and OpenGL alike, from the world
block's `Weather.fog_height` (x the base, y the falloff, z the floor; the
`fogHeight` uniform on OpenGL). The test runs it as Aether against the
density summed in 20,000 steps.

With a falloff of 0 -- every fog made before, and the default -- each site
computes exactly what it did before: the share is not taken, the distance is
the distance. Frames are unchanged to the pixel: `examples/lights` and `examples/wheat_field`, 30 ticked frames, 0 pixels apart from the base branch on OpenGL and on Vulkan (lavapipe). The volumetric
fog (`engine.set_volumetric_fog`, Vulkan's `vkfog`) had its own height
falloff already and is untouched; this is the distance fog both renderers
draw. The sky is not fogged by it.

## Its light from the sky (#1935)

A fog has a colour, and the sky has another at every hour, under every overcast
and to either side of the sun: what the fog hides ended in a band along the
horizon. `core.fog_with_sky(f, share)` takes that share of the fog's light from
the sky where the eye looks and the rest from its colour:

```aether
engine.set_fog(e, core.fog_with_sky(core.fog_distance(20.0, 400.0, core.vec3(0.7, 0.75, 0.8), 1.0), 1.0))
```

At 1 the far edge of the ground meets the sky, whatever the hour; in between, a
fog keeps a tint of its own. The default is 0, the fog as it was. The sky is
the one the scene is lit by (its clouds, its overcast, an environment map, or
the clear colour where there is none), read from the map the lit shader already
has: one read for a fogged pixel, none at 0. The scene's surfaces, its grass and
the water take it, on Vulkan and OpenGL, and so does the volumetric fog past its
reach (#1320); within it, and in the murk under water, the light is the fog's
colour. The Environment component keeps it (`fog sky
light`), and every weather's fog has all of it (`ae3d.weather`).

![The same rain an hour before sunset; left the fog of one colour, right the fog lit by the sky](images/fog-sky.png)

`tests/test_fog_sky.ae` draws the seam toward a low sun, away from it and across
it, where the sky's colours are 99 of 255 apart.

## Pictures

`examples/smooth_terrain` at its own camera on OpenGL, its fog brought in to
40..900 m (`AE3D_FOG_START=40 AE3D_FOG_END=900`, the example's own knobs):
left the distance fog alone, the island drowned in it from its foot to its
peak; right the same fog with `AE3D_FOG_HEIGHT=0,0.03`, whole at the sea's
level and thinning above it, the island standing out of a haze that lies on
the water (`docs/images/fog-height.png`).

![Before and after: the same island and sea; on the left the fog the same at every height hides the island's green, on the right the haze lies on the sea and the island stands out of it](images/fog-height.png)

## Checked

`tests/test_fog_height.ae`: the share against the summed density (level, up,
down, below the base, with a floor, across the base, nearly level); the
setting's clamping; the engine call; a sky palette eased from mist to none.
Drawn on OpenGL and Vulkan: a falloff of 0 the plain fog to the channel, a
tower far off clearer at its top with the thinning and as fogged at its foot,
a floor putting some back, a base above everything the plain fog, off again
live; the two renderers clearing the top alike.
