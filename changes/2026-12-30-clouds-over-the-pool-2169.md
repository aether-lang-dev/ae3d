### A start under clouds waits less for them

- The clouds' three textures are baked over the engine's job pool, a slice a
  block, where one thread baked them at every start (`ae3d.cloudnoise`). The
  bytes are the same, held by `tests/test_clouds.ae`, which prints what both
  ways take.
- `AE3D_START_TIMES=1` tells the settings and the sky apart: the quality's
  settings, the passes', the grade and the environment's map, the clouds'
  noise, the sky (part of #2169).
