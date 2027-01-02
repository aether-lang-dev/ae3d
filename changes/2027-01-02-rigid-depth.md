### Vulkan depth recording

- During solid depth replay, rigid meshes now stage their position and
  clear deformation state. Their lit pass still prepares shading and
  motion history. Both passes check cutout materials and distance levels
  once per draw. On an RTX 4070 Ti, Windows, 2560 × 1440, four workers,
  `bench_record` took 0.489 ms per frame to record depth before and
  0.387 ms after. With one thread it took 0.659 and 0.520 ms. Both
  revisions submitted 1,242 depth draws and returned the same picture.
- `bench_record` reports GPU stage timings and the depth and opaque
  draw counts separately. Set `AE3D_BENCH_RECORD_HEIGHT=1440`,
  `AE3D_BENCH_RECORD_FRAMES=180` and `AE3D_JOBS=4` to repeat this
  offscreen workload with the default 40 warm-up frames.
