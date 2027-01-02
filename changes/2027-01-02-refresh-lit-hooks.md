### Vulkan stand-ins and lit hooks

- Restore the tree stand-ins and wheat hooks after the change to traced
  sunlight (#2309). Their generated Vulkan programs now match the shared
  lighting shader again. The copse test checks that match before drawing
  reference trees. A stale program spent 51 seconds on the Linux runner
  and reported six misleading lighting failures.
- Reuse the six OpenGL vertex shaders already emitted in the lit hook
  test when counting samplers. Only the pixel shader needs another
  emission with shared textures. The 16-sampler limit still covers
  every OpenGL stage.
