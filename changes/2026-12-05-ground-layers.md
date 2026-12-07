### Ground layers: up to four surfaces in one, blended by vertex weight and height (#1114; Vulkan)

- `core.model_set_layer(m, k, albedo, normal, scale, roughness)` and
  `material_set_layer`: up to four layers on one material, each with its own
  colour map (alpha its height), normal map, repeat and roughness;
  `core.mesh_set_splat(mesh, i, w0, w1, w2, w3)` weighs them per vertex.
- `core.model_set_layer_blend(m, depth)`: the border follows the layers'
  heights (grass over sand) instead of a linear fade; 0 for the weights
  alone.
- Triplanar mapping and hex tile-breakup apply to every layer; variation
  and detail to the result. A layer is read only where it has weight.
- Two array textures at draw-set bindings 14 and 15. Shaders gain
  `TextureArray`, `texture_layer` and `texture_layer_grad` (GLSL, MSL and
  the CPU evaluator), and `vktexture.texture_create_array`.
- `picture.resample(handle, w, h)` brings a repeating texture to a size
  (box halvings, then wrapping bilinear).
- The draw set holds nine samplers (the surface maps of #1113 packed into
  one), so the lit shaders stay within the sixteen a Metal stage has.
- Scene files keep a material's `layers` (`albedo`, `normal`, `scale`,
  `roughness` each) and `layer_blend`; a generated mesh's file keeps its
  second UV, vertex colours and layer weights after its instances (flags 2,
  4 and 8), so a terrain saved with them comes back as it was; files
  written before read the same. `tests/test_scene_io.ae` checks them back
  to the bit.
- `tests/test_ground_layers.ae`.
