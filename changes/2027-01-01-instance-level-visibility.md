### Fewer visibility tests for instanced distance levels

- Skip other levels' cluster tests when they cannot affect which runs
  are joined (#2289). A synthetic CPU probe with 128 four-level streams
  took 8,800 instead of 33,664 sphere tests for the camera, 9,296 on
  average for a sun cascade. Median time fell from 149 to 59 µs and
  from 300 to 110 µs respectively over 15 trials of 100 passes.
- The macOS suite lists convert the fixed file suffix to bytes once
  per listing. Across four shards this reduced byte conversions from
  27,176 to 20,948 with identical suite assignments.
