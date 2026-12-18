### Optimized test consumers

- Seven timed suites now compile their own code with -O2 against the
  optimized engine. The standard consumer stays at -O0. Separate
  manifests prevent workers from changing another build's flags.
  Source fallback remains optimized on every platform.
- Handover and matching database took 520 s and 346 s to build in the
  macOS job on #1582. Local Windows consumer builds took 4.1 s and
  3.9 s with the engine already built. These are separate hosts, so
  measure the effect on macOS with the next run.
- Keep the horde scale test in one compilation unit. Its 500,000-entity
  step took 2.85 ms with inlining and 34.89 ms across the library
  boundary. Both measurements use the same 12 ms threshold.
