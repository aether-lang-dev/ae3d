### Motion blur (#1273)

- **`engine_set_motion_blur(e, on, shutter, max_px, samples)`**, on Vulkan:
  what moves across the frame streaks along its motion, the camera's
  included, from the motion vectors the temporal pass already reads. The
  shutter is a share of the frame (0.5, 180 degrees, by default) or, with
  `engine_set_motion_blur_time`, a fixed time; the longest streak is in
  pixels of a 1080-line frame (40) and the taps are 8 by default. On the
  scene's Rendering component and in the scene file; `AE3D_MOTION_BLUR=1`
  with `_SHUTTER`, `_MAX`, `_SAMPLES` and `_TIME` turns it on in any program.
- **The reconstruction** is McGuire's tile-max filter with Jimenez's
  weights: a fast near thing smears over the ground behind it, a thing
  moving off uncovers the ground, and a still frame is the frame, byte for
  byte. Five quoted passes, `ae3d.shaders.motionblur`, after the temporal
  pass (or DLSS) and before the composite's tone curve.
- **Measured**: a cube sliding 21 px a frame ramps over 9.8 px under a
  180-degree shutter and 20.5 under 360; 0.44 ms at 1920x1080 on an M1 Pro
  with most of the frame streaking and 8 taps (0.69 with 16), plus 0.17 ms
  to resolve the depth where nothing else reads it.
- **The frame fills the inverse view-projection where motion blur reads the
  depth**, as it does for the other passes that read it.
