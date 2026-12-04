### glTF alphaMode, and a cutout's shadow (#1185)

- **`alphaMode` is read.** `MASK` is the engine's cutout at `alphaCutoff`
  (0.5 when absent), divided by the base colour factor's alpha so the texels
  the spec cuts are the ones cut; `BLEND` blends; `OPAQUE` ignores the
  colour's alpha, so a factor alpha under 1 on an opaque material no longer
  makes it blend. `model_clone` keeps a model's blend mode.
- **A cutout's holes are holes in its shadow.** `lit_depth_pixel` reads the
  colour at the surface's uv against the material's cutout, in the sun's
  cascades and the lamps' faces, on Vulkan and OpenGL; a model's groups cast
  each with its own colour and threshold, and a cutout caster is kept out of
  the merged shadow batches. Measured by `tests/test_alpha_mask.ae`: a card
  whose texture is half transparent casts 2814 of the 5502 shadowed pixels of
  the same card uncut, the same on both renderers.
