### Distance levels for still instanced copies (#1120)

- **Levels**: an instanced model takes up to three coarser levels, each drawn
  past a distance in metres: a mesh (`core.model_add_instance_lod`, drawn in
  the model's material, or in its groups' by `model_set_instance_lod_group`),
  one made by decimating each material group on its own
  (`model_add_instance_lod_decimated`, `geometry.mesh_decimate_runs`), or a
  model of its own with its own materials, such as a far card in a glTF file
  of its own (`model_add_instance_lod_model`, a copy kept). The last level
  can hide the copies instead (`model_hide_instances_past`), for the other
  primitives of a glTF model whose far card one of them draws.
- **Chosen per cluster**, for the camera as each frame begins: by the
  distance to the nearest of the cluster's copies' places, so no copy is
  drawn coarser than its own distance asks, and every mesh drawn over the
  same places (one model's primitives) chooses alike. A cluster comes back
  finer only 10% inside the distance it went coarser at. The clusters are now
  cut by the copies' places, not their meshes' middles, for the same reason.
- **Every pass**: the camera's opaque draws, their depth prepass and the
  sun's cascades take each copy at the camera's level; a lamp's face
  chooses from the lamp, so its still layer stays as drawn. Both renderers.
  A level's runs never join across a cluster at another level.
- **Measured** (`benchmarks/bench_instance_lod`, M1 Pro, Vulkan, 2560x1440,
  7,500 copies of five kinds of 288 to 2,608 triangles, levels past 30 m and
  70 m, three runs): the scene pass 17.15–17.16 ms at full detail,
  9.35–9.38 ms by level; the shadow pass 2.94–2.95 ms and 1.35–1.36 ms;
  3.33M triangles in view and 0.65M.
- `core.set_instance_lods(false)` draws every copy at full detail without
  letting the levels go; `model_instance_lod_copies` counts each level's.
  `tests/test_instance_lod.ae` holds it on both renderers.
