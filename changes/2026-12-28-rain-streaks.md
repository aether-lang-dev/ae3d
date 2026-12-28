### Rain comes at a camera that drives (#1905)

- **Streaks.** `core.model_set_streak(m, streak, rest, nearest)` draws a
  model's points as the lines they cross past the eye while the shutter is
  open. One vector, a point's velocity less the camera's by the shutter's
  time, gives every streak its length and its slant on the screen. A longer
  one is fainter, none is drawn nearer the eye than `nearest`.
- **The weather draws rain, snow, dust and storms so**, from the wind, the
  fall and the camera's own velocity: rain falls upright past a camera that
  stands and comes from the point it drives at when it moves. Before, a drop
  was an upright line half a metre tall at any speed, and a flake a dot.
  `weather.set_shutter`, `weather.set_nearest` (0.5 m).
- **Dry inside.** `core.dry_box_set(k, centre, turn, half)`, or
  `weather.set_dry_box`: up to four turned boxes nothing falls in, for a
  cabin, a tent or a porch. A streak half in one is drawn by its other half.
- **A drop is as bright as what is around it** (it passes on 94 % of the light
  it gathers): pale on a road and faint on the sky, where it was a dark line
  on the sky and hardly seen on the road.
- **The cost does not follow the speed.** The same light comes from fewer
  streaks far off, where they are under a pixel wide.
- `AE3D_PERF=1 AE3D_FRAGMENTS=1` counts the blended draws' pixels as well,
  and a pixel of a particle that would change nothing in an eight bit picture
  is no longer lit.
