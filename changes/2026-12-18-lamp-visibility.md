### Shadow atlas visibility and profiling

- OpenGL and Vulkan now test a caster against all six lamp faces together
  when validating cached tiles. The CPU visibility loop in
  `bench_lamp_instances` took 9 to 10 ms for 5,000 passes on Windows,
  down from 44 to 45 ms for six separate tests. All three runs produced
  the same checksum and the scene still issued 125 draws per frame.
  Whole-frame timings were too close to claim a speedup.
- Read the last view's atlas work with `engine.lamp_shadow_stats(e)` or
  the averages with `AE3D_PERF=1`. Night Line toggles lamp shadows with
  L and the live counters with H.
- Compile the sky test with the optimised interpreter. On Windows with
  Aether 0.993, two runs took 32.0 and 32.4 s against 38.7 s each at
  -O0. Compilation took 4 s against 1 s. All 23 checks still run.
