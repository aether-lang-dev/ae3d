### Spread the reflection suites across Linux workers

- Keep GI and its validation pass on linux-2 and move glossy reflections
  to linux-3 and lamps in gloss to linux-5. The two checks took 182 and
  155 seconds on run 53118346494, which ran out of time in the benchmark
  smoke tests (#2295). All other suite and benchmark assignments stay put.
- On macOS the four workers keep the existing five-bucket hash without
  first computing a bucket that gets overwritten. Listing both CPU and
  drawn suites now takes 2,084 remainder operations instead of 4,168.
