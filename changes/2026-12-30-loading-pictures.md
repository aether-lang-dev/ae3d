### Vulkan loading screens

- Pictures queued with `engine.texture_show` now appear under the HUD during
  loading (#2222). A 1440 by 1080 offscreen test updates the bottom 112 rows,
  checks the HUD above the picture and checks the next frame without it.
- The television camera uses a readable texture descriptor when smear is off
  (#2223). The 1440 by 1080 television suite dropped from 30 invalid image
  layout errors to zero on Windows with Vulkan validation enabled.
