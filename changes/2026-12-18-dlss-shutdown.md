### DLSS presentation and shutdown

- A surface-less Vulkan renderer keeps the regular scaling path. Streamline
  needs presentation to retire frame resources. Use a hidden window to
  render unattended clips with DLSS.
- Free evaluated DLSS resources after the GPU is idle, before tagged
  images are destroyed. Forget the previous device's plugin entry points
  on shutdown.
- The hardware suite now reads back the hidden swapchain for the same
  sharpness, exposure and mode checks. Set `AE3D_DLSS_TEST_OFFSCREEN=1`
  for a separate check of the surface-less fallback.
