### Vulkan's frames shown by GTK4 with no copy

- `vkpass.shared_new(layouts, count, w, h)` makes a view whose images a toolkit
  draws from where they lie in the GPU's memory, as Linux dmabufs in a layout
  it takes. `view_frame` hands over the frame just drawn, `frame_planes` and its
  fellows say how it lies, and `frame_done` gives it back. aether-ui's
  `frame_view` takes them, for GTK4, which has no window to give an engine.
  A draw is waited for by the GPU that reads it, not by the program.
- `examples/ui/shader_view_vulkan.ae` does this on GTK4, where it read each
  frame back into a canvas. What GTK shows is the same to the last bit either
  way, on an Intel ADL-N and an AMD Vega 8. It needs an aether-ui with
  `frame_view`.
- On AMD's Mesa driver the memory of a shared image is reused and not freed,
  round a fault of the driver's that crashed the program at its second resize.
- `vkdevice.shares_images()` says whether the device can. Where it can, its five
  extensions are asked for with the device.
