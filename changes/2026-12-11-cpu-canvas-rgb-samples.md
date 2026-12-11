### Added

- `ae3d.cpucanvas.pair_flat_rgb` draws opaque constant-RGB pairs without
  calling a pixel closure. `pair_mesh_color` and `pair_mesh_flat_rgb` read
  per-vertex RGB from a mesh's `STREAM_COLOUR` data, with an opaque white
  fallback when the mesh has no colour stream.
- `ae3d.cpucanvas.new_samples` renders to a 1x1, 2x2, or 3x3 sample grid
  and resolves it to the requested logical dimensions. The existing `new`
  constructor remains the 1x1 path. CPU-only checks in
  `tests/test_cpucanvas.ae` cover exact flat-pair parity, mesh colors, invalid
  sample sizes, logical dimensions, and partial triangle-edge coverage at 2x
  and 3x; the existing Vulkan parity checks continue to cover the 1x path.
