### A start's textures are laid out many at once

- On Vulkan, the textures a scene's models name are laid out for the device over
  the job pool before the models are taken up, at a start and at `engine.load`.
  Each was laid out on the thread that starts, one after another, as its model
  came. The textures are the same to the byte, held by
  `tests/test_texture_lay.ae` (#2169).
- What cannot be laid ahead is taken up by its model as before: a ground's
  layers, the pictures of an anisotropy or of what a material reflects, a surface
  whose maps are not of one size, and a picture larger than the device takes.
- It asks for the memory of up to 256 MB of textures at a time.
