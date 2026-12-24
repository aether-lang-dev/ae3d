### Cluster graphs are built beside the frames (#1776)

- A mesh of 8,192 triangles or more is drawn whole while its cluster graph is
  built, or read from `ae3d_clusters`, on the job pool. With a cold cache the
  frame that adds a sphere of 16,384 triangles takes 0.9 to 1.3 ms of CPU; it
  took 88 to 104.
- Graphs asked for before the first frame are waited for by it and built side by
  side: a cold run that starts with twelve of those spheres takes 3.5 s, not
  4.7.
- A model removed or given another mesh meanwhile drops what was being built.
- `clusterlod.build` keeps nothing in module variables, so it may run on several
  threads at once.
- Without a job pool, as in a program that never starts one, a graph is still
  built where it is asked for. `vkclusterlod.settle()` waits for all of them.
