### Faster crowd measurements and ragdoll contact queries

- Enable a versioned static query cache for the plaza. Other worlds can
  opt in with `physics.set_static_query_cache(p, true)`. Ground probes
  skip moving bodies. Rebuilds cost memory and time when static geometry
  changes, so the default remains off.
- Reuse exact sole samples, rest-pose arm axes and struck body capsules.
  Reject separated figure pairs before detailed tests. Keep every tick
  and expose timings for each plaza measurement group.
- Run `python scripts/bench_plaza.py BEFORE AFTER` with Python 3.10+
  and two optimized plaza_showcase executables. On Windows x64 with an
  RTX 4070 Ti the mean time spent measuring 24 figures fell from 2.300
  to 0.765 ms per frame. The three seeds matched for 7,200 fixed-step
  hashes and 672 report lines after excluding wall-clock timings.
  Local builds ran concurrently. The 0.5 ms target in #1202 remains open.
- Query bone bounds, friction, reference orientation and posed mesh
  contacts through ae3d.physics. Use the exported bone constants with
  those queries. The existing height-only query remains available.
- Route 19 suites through the optimized engine library. On Windows the
  fall heap build dropped from 140 s to about 5 s with the library
  available. The prior macOS run spent 399 s compiling that suite.
  Keep tests that access backend worlds directly on source builds.
