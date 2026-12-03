### Masked models join the depth prepass (#1128)

- A model with a mask or damage (`model_enable_mask`, `model_enable_damage`)
  is drawn in the Vulkan opaque depth prepass: its mask changes a pixel's
  colour, never whether it is drawn. Runtime ground masked for its blends
  was lit again under everything on it. A cutout still keeps a model out.
- The water is now left out by name: its vertex shader raises its waves and
  its draw is its own pass, and only its ripples' mask had kept it out.
- 120 masked layers at 480x270 (`test_vk_prepass`, M1 Pro): the scene pass
  2.10–2.32 ms off and 2.00–2.28 ms on before; 1.82–2.18 ms off and
  0.99–1.19 ms on now. The picture with the prepass is the one without it,
  a masked cube and a damaged sphere among the surfaces compared.
- Masked models are still not merged into one draw: each reads its own mask
  texture at its own place, and a merged draw binds one texture.
