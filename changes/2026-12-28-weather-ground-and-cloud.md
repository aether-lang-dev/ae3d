### A program's own water on the ground, and clouds by eighths (#1940, #1941)

- `weather_give_ground(w, film)`: a program that simulates the water on its road
  gives it to the weather, every frame if it likes. The scene is as wet as given,
  and a turn eases only the sky and what falls. `weather_take_ground(w)` hands the
  ground back, from the water there is.
- `OVERCAST`'s intensity is the share of the sky under cloud: 7.0 / 8.0 is seven
  eighths. It stopped at five, and its first fifth showed nothing. Between the
  clouds the sky stays blue; it goes grey as they close.
- Rain, snow and storms fall from a closed sky. The hardest rain left a fifth of
  it open.
- The sun goes with the clouds: its light on the ground, the water, the fog and
  the probes, and the shadows it casts, thin from half the sky under cloud and
  are gone when it closes, on both renderers. Only patches of cloud shadow
  drifted over a ground as sharply shadowed as under a clear sky. A program sets
  the clear sky's sun and no longer dims it for cloud.
- Under a closed sky the sun's shadow maps are not drawn. A light's
  `under_clouds` keeps the clouds off it; a storm's lightning sets it.
- The sky's light is taken again when what the ground gives back of the sun has
  moved by a level beside the sun itself, not when the sun on the ground has:
  294 times while a sky goes from one eighth of cloud to seven in 3,000 frames.
- `engine.cloud_cover_of(share)` is the cover `engine.set_clouds` takes to put a
  share of the sky under cloud.
