### Clear coat (#1232)

- `model_set_clearcoat(m, amount, roughness)` / `material_set_clearcoat` lay a smooth dielectric coat over a
  surface, as glTF's `KHR_materials_clearcoat` does; the glTF loader reads its factors and the scene file keeps
  them.
- The coat is one physically layered lobe for the sun, the lamps and the sky: GGX at the coat's roughness off the
  geometry's smooth face, at reflectance 0.04, over a base scaled by what the coat's Fresnel lets through. The old
  shading preset's clear coat is drawn by the same lobe.
- The roughness map's alpha is the coat's amount per texel (glTF's clearcoatTexture), so wear composed at load
  (grime, soot, hand marks) dulls the coat and shows the surface under it. An in-memory map is a picture
  registered by name (`picture.register_rgba`).
- Measured by `tests/test_clearcoat.ae`: the sun's peak 192 under a smooth coat against 68 bare, 152 under a
  rough coat; the map's alpha keeps the coat whole when opaque and wears it off when clear.
