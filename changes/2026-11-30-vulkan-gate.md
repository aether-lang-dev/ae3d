### Vulkan gates CI, OpenGL reports (#1129)

- **`AE3D_CI_GL=report|gate`, default `report`.** ae3d is Vulkan only for
  now, DirectX and Metal next, and OpenGL gets no work. Every OpenGL check
  still runs and prints in `ci.sh`, and a failure only OpenGL had is marked
  `(opengl, not gating)`, listed at the end under `opengl (not gating)` and
  annotated on a runner, but does not fail the run. `gate` fails on it as
  before. The workflow names `report`. Nothing is deleted, and the
  `-lopengl32` link stays, since the code still builds.
- **What is OpenGL's.** The 18 suites that draw or run on OpenGL alone carry
  a `// ci: opengl` line. `test_backend_parity` names each check that reads
  an OpenGL frame or number `gl: ...` on its FAIL line (56 of its 103, and
  the OpenGL half of 14 run on each backend in turn), and a run whose FAIL
  lines are all such checks reports, in the suites and under the
  validation layer, where a validation error still fails it. A crash or a
  hang names no check and fails the run. Its 33 checks on Vulkan alone gate
  as before. The editor's bounded runs and its driver on OpenGL, and the
  showcase scenes' OpenGL measure, critique, cost and every scene parity
  view, report.
- **The editor's roundtrip runs on Vulkan too.** It is the scene file's
  check, not a renderer's, and ran on OpenGL alone; on Vulkan it still
  gates.
- Why now: "two lights" in `test_backend_parity` failed on about half the
  Linux llvmpipe runs because the OpenGL renderer sometimes draws without
  the point lamp (#1101), while Vulkan always passes. That case now reports.
  - No motion code was changed.
