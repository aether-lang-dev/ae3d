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
- `engine.cloud_cover_of(share)` is the cover `engine.set_clouds` takes to put a
  share of the sky under cloud.
