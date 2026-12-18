### Adaptive ray updates and shared engine builds

- Use `engine.set_refit_target(e, 0.17)` to give animated ray geometry a
  soft 0.17 ms GPU target. The renderer reads completed frames and
  adjusts how many of the nearest figures it poses for rays. Set zero
  for fixed counts, also the default on devices without timestamps.
- On an RTX 4070 Ti the eight-grid `bench_skin` test averaged 0.279 ms
  for the ray stage at a fixed eight updates and 0.180 ms at that target
  with 4.19 updates per frame. The camera drew all eight. These are five
  alternating pairs of 180 frames after 16 warmup frames per block.
- Six animation, morph, movement and save suites can now use the compiled
  engine. Their local Windows consumer builds took 26.8 seconds in total
  after the library was ready. The same suites built from source took
  282 seconds in total. CI still runs their full checks.
- On headless multi-worker macOS jobs, run the isolated knockdown leak
  sweep alongside its ordinary checks. Both sweeps retain every seed and
  landing. Run 50229091230 took 422 and 717 seconds in series. Locally
  one uninstrumented Windows sweep took 130 s and two concurrent sweeps
  took 136 s together. The Mac leak checker adds its own overhead.
- For Aether 0.993.0, detect quoted shader helpers in test fixtures before
  trying the library. Six more known failures go directly to source.
