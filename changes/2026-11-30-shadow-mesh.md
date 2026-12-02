### A mesh for the shadow maps alone

- `core.model_set_shadow_mesh(m, mesh)` gives any model a mesh the sun's
  cascades and the lamps' faces draw in its place. The model owns it, the
  renderer uploads it with the model, and it is drawn through the model's
  instances and their clusters. Before, the way to it was
  `model_set_depth_proxy` with a hidden model added to the renderer only to
  have its mesh uploaded; that still works, and where a model has both the
  shadow mesh is drawn. With distance levels, a cluster casts with the
  shadow mesh or its level's mesh, whichever has fewer triangles.
- A caster with a shadow mesh casts on its own, not merged with others of
  its mesh. The camera's depth and the ray-traced shadow stay the model's
  own mesh. `tests/test_instance_lod.ae`: a shadow mesh a tenth of the
  copies' size shrinks their shadows to under a third on both renderers and
  leaves the copies as they were.
