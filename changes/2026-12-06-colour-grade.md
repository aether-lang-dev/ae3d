### Colour grading: a 3D table after the tone curve, two blended (#1118)

`engine_load_grade(e, path)` reads a grade from either:

- a strip PNG, n² by n (the common 32-step strip is 1024×32);
- an Adobe/Resolve `.cube` file.

`engine_set_grade(e, a, b, t)` grades the frame by `a`, `t` of the way toward `b`. This works on Vulkan and on OpenGL.

The table is looked up on the colour a pixel shows. That is after exposure, ACES and the sRGB encoding, and before the
grain and FXAA, so a grade made on a screenshot applies exactly as authored.

`ae3d.grade` holds the CPU side:

- the loaders;
- `neutral(n)` and `write_strip`, for the neutral strip an artist grades beside a screenshot;
- `lookup`, the same trilinear lookup on the CPU.

`AE3D_GRADE=file` grades any program by a file.

Tested by:

- `tests/test_grade_tables.ae` on the CPU: neutral identity, strip round trip, a .cube swap, and the errors;
- `tests/test_colour_grade.ae` on both renderers: each pixel is within one 8-bit step of the CPU lookup for a swap,
  a half blend and the neutral grade, and a freed grade no longer grades;
- `tests/test_gpu_composite.ae`, which checks the grade's blend in the composite's own evaluator.
