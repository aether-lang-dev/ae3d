# Shaders on Aether 0.1055.0, and a broken one no longer a SKIP

- **ae3d draws on Aether 0.1055.0.** Its quote trees are version 3, and
  `ae3d.gpu` refused any after version 2: no quoted shader was written, and
  the OpenGL backend did not start. It now takes version 1 and later (a
  hook's 2 and later). A later version only adds kinds of node, and one
  `ae3d.gpu` does not know is refused by name, at its line.
- **A shader may cast** with `x as T` between `int`, `uint32` and `float`:
  a constructor in GLSL and MSL, the same on the CPU (`gpu.cpu_run`), and
  Aether's own cast in `ae3d.quotegen`'s native code. Any other cast is
  refused, naming its types.
- **A suite fails when OpenGL does not start for a shader.** 61 suites said
  SKIP and passed, test_gpu_fxaa among them. `gl.shader_error()` says which
  of the renderer's shaders failed and why, "" when none did; a machine
  without the OpenGL it needs is still a SKIP.
- **Aether v0.1055.0** is the oldest that builds ae3d.
