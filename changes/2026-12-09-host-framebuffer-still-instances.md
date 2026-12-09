### OpenGL draws into its host's framebuffer, and instanced copies written past the draw count land

- A renderer with no target of its own bound framebuffer 0 for its output.
  A toolkit that hands it a GL context may draw that context into a
  framebuffer of its own (GtkGLArea always does; aether-ui's gpuview does
  with no window on screen), and there the frame went nowhere: Low Water's
  sector view read black under aether-ui headless. The frame now takes the
  framebuffer bound when it begins as its output, and every bind of 0 in a
  frame means that one; a window's is still 0, and a renderer with a target
  draws into the target as before. `tests/test_host_framebuffer.ae` binds a
  framebuffer the renderer is not told of and reads 5,210 clear and 934
  cube pixels of 6,144 back from it, FXAA and bloom on and off; before the
  fix, none.
- An instance written at an index at or past the model's draw count was
  dropped, though the buffer holds it up to its capacity. A game that sets
  the count to 0, writes a level's dressing and then raises the count to
  what it wrote drew nothing, every copy left at the origin; one refilled
  every frame drew the previous frame's count. The per-copy setters
  (`inst_set_trs`, `_matrix`, `_color`, `_phase`, `_point_extras`,
  `_point_stretch`) now write up to the capacity; `inst_remove` still
  shifts the drawn copies alone.
- `model_recalculate_bounds` on an instanced model was a sphere about the
  copies' places with a fixed 10 m added, so the end of a copy stretched
  into a wall 80 m long was 40 m outside it and a camera at that end culled
  the model. It is now every copy's mesh sphere, moved and scaled by the
  copy's own matrix (`geometry.inst_compute_mesh_bounds`); a posed or
  skinned crowd keeps the 10 m for figures that reach past their bind pose.
  `tests/test_instance_still.ae` checks every corner of every copy is
  inside, and that 440 still, clustered copies draw the same 1,629 pixels on
  their sixth frame as on their first; before the fixes, 0.
- Found porting Low Water (low-water `ae/GAPS.md` rows 5, 6 and 9).
- `native/platform/glfw_native.c` did not compile on glibc 2.35 (Ubuntu
  22.04): `RTLD_DEFAULT`, POSIX only since 2024, is declared there only
  under `_GNU_SOURCE`, which the file now defines before its headers. A
  newer glibc declares it outright (2.44 on CachyOS; the Ubuntu 26.04
  runners compile it too), which is why CI never saw it. Checked with gcc, clang and cc at `-Wall -Wextra -Werror` on
  Ubuntu 22.04, CachyOS (glibc 2.44) and FreeBSD.
