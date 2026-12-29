### Rooms lit to real levels have their lamps' shadows (#2098)

- **A lamp's shadow is asked for where the picture shows its light**, over
  0.002 once exposed, 1.6 of the screen's 255 over black
  (`lightgrid.least_light`; the last frame's exposure where the eye adapts).
  It was 0.002 of the scene's own light, 100 cd/m2, and a room lit to 300 lx,
  however bright on the screen, had no shadow from any lamp, by map or by
  ray. The rays' own test goes by the same limit, so none is traced for an
  answer that is not used. Mist, grass and the sea too, on both renderers. A
  scene exposed at 1 is drawn as it was.
- What it costs is the shadows that were missing. A hall of 64 lamps of 3310
  cd over a hundred boxes, 1920 by 1080 on an RTX 4070 Ti, the opaque pass,
  in pairs run back to back:

  | | before | after |
  |---|---|---|
  | rays, each lamp kept to 12 m | 0.93 ms | 1.38 ms |
  | rays, 12 m and `set_ray_lamp_limit(e, 8)` | 0.91 ms | 1.13 ms |
  | rays, no lamp's reach set: all 64 on every pixel | 2.78 ms | 3.5 ms |
  | maps, 12 m | 0.88 ms | 1.05 ms |

  A lamp's reach (`core.light_set_reach`), the ray limit and the map limit
  bound it.
- `tests/test_dim_lamps.ae`: a box under a 3310 cd lamp exposed eight stops
  up, and the same 32 times brighter and five stops down. The shadow is 2789
  pixels in both by maps, 2761 and 2757 by rays; it was none in the first.
