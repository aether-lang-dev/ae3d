### A surface's roughness, metallic and occlusion maps (#1113; Vulkan)

- `core.model_set_roughness_map(m, path)` / `material_set_roughness_path`:
  roughness from the map's G and metallic from its B, times the material's
  roughness and metallic, as glTF's `metallicRoughnessTexture` is.
- `core.model_set_occlusion_map(m, path, strength)` /
  `material_set_occlusion_path`: baked ambient occlusion from its R,
  darkening the sky's light on the surface by `strength`, as glTF's
  `occlusionTexture` is; the lights' are left.
- glTF materials read both (an ORM image once); scene files keep
  `roughness_path`, `occlusion_path` and `occlusion_strength`.
- Vulkan draws them as one texture in glTF's ORM layout at draw-set binding
  12: an ORM image as it is, two images packed into one at load (the
  default texture when a material has neither, unread). `tests/test_surface_maps.ae`: a G of 1 is the
  factor's roughness to the last digit, a G of 0.1 gathers the sun's
  highlight from 168 to 195, a B of 1 makes a metallic material metal and a
  B of 0 leaves it not, an occlusion R of 0 darkens the frame from 133 to
  129, and none at strength 0.
