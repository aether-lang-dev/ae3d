### Vertex colour and a static mesh's second UV set (#1125, #1126; Vulkan)

- **Vertex colour (#1126)**: `core.mesh_set_color(mesh, i, r, g, b, a)`,
  `mesh_has_colors` and `mesh_color`; glTF's `COLOR_0` (VEC3 or VEC4,
  floats or normalized integers) is read into it. It multiplies the
  material's colour, four bytes a vertex in the mesh's second stream beside
  the second UV set, so skinned figures keep theirs; decimation averages it.
  A mesh without colours pays nothing (`tests/test_vertex_colour.ae`).
- **A static mesh's second UV set (#1125)**: the second stream (joints,
  weights, second UV set, colour) is the mesh's whether or not a skeleton
  poses it. A mesh with no skeleton and a second UV set reads its damage
  mask through it; only a mesh with joints is posed, and only one without
  is built into the ray-tracing acceleration structures.
- **glTF `normalized` accessors are scaled**: the flag is a JSON boolean and
  was read as an integer, so every normalized accessor (byte colours, short
  UVs, byte weights) was read unscaled.
