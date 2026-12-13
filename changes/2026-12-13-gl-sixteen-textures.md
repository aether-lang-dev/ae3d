### Lit hooks on macOS's OpenGL: 16 textures a stage

- **OpenGL's texture limit:** OpenGL 4.1 guarantees a stage 16 textures and
  macOS gives no more. The lit pixel shader declared 16, so a program's
  hook with a texture (the wheat's straw) made 17 and its program did not
  link on an Apple M6 (`implementation limit of 16 active fragment shader
  samplers`): 9 of test_lit_hooks_drawn's 21 OpenGL checks failed there and
  wheat_field drew its wheat without the hooks. Mesa takes 32, so Linux
  never showed it. The OpenGL backend draws no surface map, ground layers
  or decals, so it now reads the surface map through the colour's sampler
  (which its unset sampler read already) and the decals' array through the
  layers' (`gpu.gl_share_texture`, `lit.gl_share_textures`: a `#define` in
  OpenGL's GLSL, no sampler of its own): the lit program 16 to 14, the
  wheat's 17 to 15. Vulkan's GLSL, the SPIR-V and every hash are as they
  were; the frames are unchanged.
- **The guard:** the OpenGL backend counts each program's active samplers
  by stage as it links (`glGetActiveUniform`), says one past 16, and keeps
  the counts by label (`gl.fragment_samplers_of`, `gl.most_stage_samplers`).
  test_lit_hooks holds every lit stage's OpenGL GLSL, hooked and not, to
  16 (the lit pixel shader 14, hooked 15); test_lit_hooks_drawn holds the
  driver's counts on OpenGL to the same.
