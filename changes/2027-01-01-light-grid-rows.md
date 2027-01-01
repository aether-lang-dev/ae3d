### Less CPU work to list lights and decals in each view

- The light grid skips slices a sphere misses sideways and avoids column
  tests within rows it covers completely. Each cell header is written once.
  For 51 views around a circuit, optimized single-threaded grid builds for
  1,122 road decals fell from 164 to 85 µs and for 144 lamps from 41 to
  13 µs (median of 11 runs of 800 builds per case). All 612 grids checked
  with two threads matched the old lists byte for byte (#2287).
- CI reuses the host name already read at startup. Replaying the build
  routes and memory gates removed eight repeated system probes across
  the four macOS shards and 552 across the six Linux suite shards.
