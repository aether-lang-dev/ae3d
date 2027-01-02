### Per-material texture mip bias on Vulkan (#2207)

- A material can now select a coarser mip to suppress moving stripes on
  repeating textures. Use `core.material_set_mip_bias(material, 1.0)` to
  offset the extra detail applied by temporal upscaling. Scene files
  preserve the setting. Materials at the same offset share a sampler.
- On the panning fence test, adding one level reduced the mean slow-wave
  amplitude from 8.87% to 1.02% of wire coverage at 0.67 scale and from
  1.05% to 0.46% at half scale on an RTX 4070 Ti. Resetting the material's
  bias to zero reproduced the original frame byte for byte.
