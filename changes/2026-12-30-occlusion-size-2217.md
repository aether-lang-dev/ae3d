### The occlusion map's size, and its outlines at half size (#2217)

- **`engine.set_ssao_full(e, on)`**, read back by `engine.ssao_full(e)`, and
  `quality_ssao_full` in a preset: the screen's occlusion map at the frame's
  size, or at half of it each way and smoothed. The frame's size is what a new
  engine and MEDIUM, HIGH and ULTRA have; LOW has half. It changes at the next
  frame. On Vulkan; OpenGL's map is always the frame's size.
- **What changes for a program that sets nothing**: the full-size map is back,
  as it was before the half-size one came, and with it its cost (2.1 ms against
  0.70 at 2560x1440 on an M1 Pro). Ask for half where that counts.
- **With occlusion by ray, a half-size texel is the mean over its own surface**:
  of the four pixels it stands for, those within 5 % of its depth. The mean of
  all four gave the edge of a body part of the ground's behind it.
- **The scene reads the map right along an outline.** Where each of its four
  filtered reads took in some of what is behind, the pixel had no occlusion at
  all, a light fringe on every edge that began on a texel's second pixel. It
  takes the nearest texels of its own surface there.
