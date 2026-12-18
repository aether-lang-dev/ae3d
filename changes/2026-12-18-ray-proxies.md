### Ray geometry and pose selection

- Give an opaque model an independent ray mesh with
  `core.model_set_ray_mesh(m, mesh)`. Use the same joint palette for
  animated meshes. Clear it with `null`. See the [rendering guide](../docs/rendering.md#simpler-geometry-for-ray-shadows).
- Skinned ray slots now follow the nearest visible figures when the
  active set changes. GPU resources survive until the corresponding
  frame fence retires. The hard per-frame ceiling stays at 64.
- The GPU ray checks cover three disjoint groups of 64, equal-distance
  ties, incompatible proxy skeletons and morph readback.
- Run `AE3D_BENCH_RAY_PROXY=1 ./build/bench_skin` to profile refits.
  Six alternating 80-frame blocks on an RTX 4070 Ti gave median ray
  stage times of 0.227 ms and 0.086 ms for the same visible grid with
  full and reduced ray geometry respectively.

### Shader execution and CI

- The CPU shader evaluator reuses helper frames and local bindings.
  In three alternating Windows runs, median sky test time fell from
  39.44 to 34.02 seconds and SSAO from 19.47 to 16.28 seconds.
- The pinned compiler schedules 26 shader suites directly from source,
  avoiding failed package builds. Compiler upgrades retry the library.
- Vehicle impacts and physics now run against the shared engine.
  Read simulation state with `physics.rigidbody_position`,
  `physics.rigidbody_enabled` and `physics.ragdoll_bone_linear_velocity`.
  Use `physics.rigidbody_set_enabled` to park or reactivate a body.
  Release an unattached collision hull with `physics.hull_free`.
