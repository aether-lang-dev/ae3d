### Screen-space occlusion at half size, smoothed (#2116)

- **On Vulkan the occlusion map is half the frame's size each way**: each
  texel the occlusion of the frame's pixel at its corner, with the samples
  it had, then smoothed by a pass of its own (`ssao_blur`, three by three
  texels of the same surface) before the scene reads it through its 3 by 3
  tent as before. The scene's shaders are unchanged.
- **Measured** on an Apple M1 Pro at 2560x1440, a plate over 45 % of the
  frame (#2115's repro): the occlusion's passes 0.70 ms, 2.1 before; the
  scene with occlusion on 10.7 ms, 12.3 to 12.7 before (off, 8.0); without
  the depth prepass 9.9, 11.5 to 11.8 before.
- **The cost was the pass, not the scene's reads of it**: one read in place
  of four, or the scene not reading the map at all, left it within half a
  millisecond.
- **The picture**: against the full-size pass over boxes on the ground and a
  wall, a mean of 0.3 of 255 apart, where the occlusion itself is 3.2; the
  half-size grain, unsmoothed, was 0.8 and showed.
