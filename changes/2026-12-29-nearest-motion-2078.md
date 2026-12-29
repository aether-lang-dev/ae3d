### An outline has the motion of what stands in front (#2078, Vulkan)

- With MSAA, a pixel's motion vector was the mean of its samples', which on an
  outline is the motion of neither surface. Panning, the temporal pass, the
  upscaler over time and DLSS looked for a thin post halfway between it and the
  wall behind. It is the nearest sample's now, as the pixel's depth is.
- The pass runs only in a frame whose vectors something reads.
- `tests/test_gpu_resolve` holds the shader to it, and `tests/test_upscale_time`
  the picture of a pan.
