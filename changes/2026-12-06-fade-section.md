### Occluders seen through: a fade and a section (#1115)

- `core.model_set_fade(m, amount)` thins a model out, 0 whole to 1 gone, by an opaque screen-door of interleaved
  gradient noise: no sorting, and it still hides what is behind it. Under the temporal pass the pattern turns each
  frame and resolves to an even veil. A pick goes through what it drops.
- `core.model_set_section(m, normal, distance, cap)` / `model_clear_section` cut a model by a plane in the world:
  above it nothing is drawn, and its inside shows through the cut as a flat matte cap of the colour given, so a
  building cut at a storey shows its rooms and does not look hollow.
- Both are the camera's view only: the model's shadow stays whole. Both run on Vulkan (raster and ray query) and
  OpenGL, in the lit and pick shaders; a faded or sectioned model draws on its own and skips the depth prepass.
- `core.model_cut(m)` says whether a model has a cut of its own (gore cut, fade or section); `core.model_culls`
  whether its surfaces of a material have their back faces culled.
- Measured by `tests/test_fade_section.ae` (Vulkan; lavapipe with validation clean).
