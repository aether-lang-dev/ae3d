### Textures take a quarter of the device's memory (#1562)

- A scene's texture of 256 by 256 texels or more is held in BC7 blocks on
  Vulkan: a 4096 picture takes 22 MB in place of 89. Colours, normals,
  surface maps, cutouts, streamed textures and a ground's layers alike.
  There is nothing to convert: the device packs each picture as it is taken
  up, 23 ms at most for one of 4096 and 6 for one of 2048 (RTX 4070 Ti).
- The loss is under 1 of 255 on skies, paint, lettering and noise.
- To hold every texture whole, `engine.set_texture_blocks(e, false)` before
  the run, or `AE3D_BLOCKS=0` for any program. `vulkan.texture_bytes()` says
  what the scene's textures take. OpenGL holds them whole.
- A native kernel's module can import the structs its functions use:
  `quotegen.native_uses(g, "my.module (Pair)")`.
