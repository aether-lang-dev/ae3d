### A mesh simplified past its own size is not given back whole

- **`geometry.mesh_simplify` keeps the last triangles there are** (#2086).
  Allowed to move the surface farther than the mesh is large, its last
  collapse left nothing, and the caller got the whole mesh: the far levels of
  small things were drawn at full detail. A material group of a level, and a
  cell of a far-scenery model, had the same.
- No fewer triangles are left than `target` asks for: 12 gave 11.
