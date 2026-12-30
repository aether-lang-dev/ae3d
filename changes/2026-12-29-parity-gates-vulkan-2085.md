### A Vulkan failure in the parity suite fails the run

- **`test_backend_parity`'s Vulkan checks gate again** (#2085). The suite needs
  both renderers, so CI ran it as OpenGL's, which only reports, and a Vulkan
  check that failed in it, a crash or a validation error went by as "not
  gating". Now only a run whose every failed check is named `gl: ...` is left
  to report, as `docs/testing.md` says.
- Two such checks had been failing: that a wet ground's reflection makes the
  frame brighter. It does not have to. What the ground mirrors goes in place of
  the sky it reflected there (#2057), and the frame came out 0.15% darker. The
  test now asks for what is seen: the copper sphere's colour in the wet ground.
