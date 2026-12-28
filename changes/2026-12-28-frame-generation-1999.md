### Frames made between the drawn ones (#1999)

- `engine.set_frame_generation(e, 1)` (or `AE3D_FRAME_GENERATION=1`) has a
  frame made and shown between each two that are drawn, from both of them,
  their depth and how each pixel moved. `engine.frame_generation_available`,
  `engine.frame_generation_most` and `engine.frame_generation_refused` are for
  a menu, and `engine.hold_frame_generation` makes none for a while.
- `engine.shown_fps(e)` counts the made frames too; `engine.fps` counts the
  drawn ones, as before. A profiled run prints both.
- Behind it is NVIDIA's Frame Generation through Streamline, on Vulkan, with
  `sl.dlss_g.dll` and `nvngx_dlssg.dll` beside DLSS's files and Reflex's. It
  brings low latency with it, wants a presentation that does not wait for the
  display, and is told the interface apart from the scene.
- The overlay is drawn on however many images the display's queue holds; it
  left those past the eighth without one.
- A motion blur whose shutter is a share of the frame is cut by the pictures
  the frame has become.
