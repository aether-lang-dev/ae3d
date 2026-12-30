### A start says where its time went

- `engine.start_sections`, `start_section_name`, `start_section_ms` and
  `start_ms` give a program its start's time by section once the first frame is
  drawn, and each other scene's after `engine.load`. The sections add up to the
  start. `AE3D_START_TIMES=1` prints them (#1392, #1443).
- New sections: the first frame, the device opened, the swapchain made, the
  pictures read one at a time, the textures' texels laid out, the meshes'
  cluster graphs and their ray structures. The table is printed after the first
  frame, which it now counts.
- `benchmarks/bench_start.ae` measures a whole start: spheres with three
  pictures each under a sky with clouds.
