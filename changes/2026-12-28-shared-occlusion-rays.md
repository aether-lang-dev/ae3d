### The scene pass costs less with the rays on (#1931)

- **Occlusion by ray at a quarter of the rays** (`engine.set_ray_occlusion`).
  The four pixels a device draws together trace one ray each and share them,
  where each traced four: the same four rays for every pixel's answer.
- **The rays to the lamps at a quarter.** The first eight lamps that reach a
  place are shared out between the same four pixels, two rays each; every pixel
  sent one to every lamp.
- **The light probes are read once a surface.** What is one for the eight probes
  round a point is worked out once; a clear coat over a surface with no bumps
  takes what the surface read; and where a traced ray gives all of the
  reflection, the probes are not asked for it.
- For quoted shaders, `dfdx_fine` and `dfdy_fine` (Vulkan and Metal), and
  `quad_mean` in the lit shader: the mean of a value over the four pixels.
