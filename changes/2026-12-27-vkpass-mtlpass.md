### A quoted shader on Vulkan and on Metal, in a toolkit's window

- `ae3d.vkpass` and `ae3d.mtlpass` are `ae3d.glpass` on Vulkan and on Metal,
  their calls named alike: `pass_draw` paints a window a toolkit owns
  (`view_new`) or a picture with none (`picture_new`, read by `view_pixels`),
  and `pass_run` reads a number a pixel back. Whatever `ae3d.glpass` draws they
  do, and they read an `Ints`, and a list by `floats_at` and `vec4s_at`, as
  OpenGL cannot. Vulkan's takes the shader's SPIR-V from
  `quotegen.add_pass`; Metal's needs nothing made beforehand.
- `tests/test_vkpass.ae` and `tests/test_mtlpass.ae` draw the shaders
  `tests/test_glpass.ae` does, within 6e-6 of the same functions run in Aether
  on an Apple M6, and on an AMD Vega 8 for Vulkan.
- `examples/ui/shader_view_vulkan.ae` and `shader_view_metal.ae` show one in an
  aether-ui window: in a `native_view`, or on GTK4, which has none, as a picture
  on a canvas.
- `gpu.emit_msl` declares an `Ints` a buffer of ints. It was one of floats,
  which Metal refused to hand to a helper and read as floats elsewhere.
- `ae3d.vkdevice` no longer needs GLFW, so a program of `ae3d.vkpass` or
  `ae3d.vkcompute` links without it. `ae3d.vkwindow` has what it took.
