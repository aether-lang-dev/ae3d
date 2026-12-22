### The static world's several models can be one collider

- **#1709 (part).** `physics.mesh_collider_of_models(o, models, materials,
  count)` makes one static collider of several models, each triangle with its
  model's surface. A circuit built as a mesh a material gave each its own
  collider, each spanning all of it, and every moving shape stood in a pair
  with nearly every one: 19,465 pairs for 24 cars of 101 hulls, none touching.
- A `Collision` says what it met: `material`, the `user_material_id` of the
  other's surface at its point, and `material_index`, which of the collider's
  surfaces it is. Rays and wheels already read it by triangle.
- `physics.collider_set_material(id, i, m)` changes one surface of a collider
  and leaves the others: a road gone wet.
- `tests/test_mesh_materials` (20 checks): models scaled, mirrored, and in a
  moved and turned group are where they are drawn, with their own marks and
  friction (a crate at 5 m/s stops within 5% of v^2 / 2 mu g on each), and a
  crate slides over two joins at 10 m/s without losing any.
- aephysics is pinned at a7e0e054.
- Not in it: the scene file still keeps one model's collider an object, and
  there is no debug draw of surfaces.
