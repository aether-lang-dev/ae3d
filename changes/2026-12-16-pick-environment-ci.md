### Picking, environment lighting and macOS builds

- A first OpenGL pick or a pick after resizing now returns to the scene framebuffer before drawing the scene. The test checks the picked frame itself as well as the next one. It holds probe lighting steady for the pixel comparison (#1020).
- Reapplying the same environment intensity and yaw reuses the capture on Vulkan and OpenGL. A failed map load or clearing an empty map preserves the Vulkan probe history. Run `bash scripts/test_ray_gpu.sh` for hardware verification.
- macOS keeps a suite on the same compile cache when an earlier suite is added. Fifteen CPU-heavy suites can use the optimized engine library. The CI summary measures library link builds alongside source builds.
