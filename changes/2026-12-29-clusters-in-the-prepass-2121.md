### Occlusion under a finely divided skin no longer shows what lies beneath it (#2121)

- A mesh drawn as clusters (8,192 triangles or more) is in the opaque depth
  prepass, by the same cut as its lit draw. It was left out, so occlusion was
  worked out from what lay behind its skin: a part 30 mm under a painted panel
  showed through it as a dark block, and the panel had no occlusion of its own.
- `benchmarks/bench_cluster_prepass` times a view where nearly everything is
  drawn as clusters.
