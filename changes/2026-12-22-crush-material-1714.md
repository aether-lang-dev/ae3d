### A crash and a static ray say which surface they met

- **#1714.** `ae3d.crumple`'s `Crush` carries `material` and `material_index`,
  as a `Collision` does, so a dent against a circuit that is one collider still
  tells a wall from a kerb. `StaticRayHit` (`ray_static_hit`,
  `ray_static_ground`) carries them too.
- `tests/test_mesh_materials` crushes a body on two surfaces of one collider
  and casts rays on two.
