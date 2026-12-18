### Ragdoll probes and CI

- Read a body's transform and local capsule with
  `physics.ragdoll_capsule_pose(r, bone)`. The existing segment query
  uses the same snapshot. Get-up reports also expose the entry offset
  and the time held there, in seconds.
- The paired get-up, walk around a fallen body and falls suites now
  use the optimized engine library. The source fallback stays optimized.
  Local Windows consumer builds took 5.45, 5.14 and 4.77 seconds after
  the library build. All 34 checks passed on both paths.
