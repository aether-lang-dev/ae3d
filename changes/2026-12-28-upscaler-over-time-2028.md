### An upscaler over time of the engine's own (part of #2028, Vulkan)

- `engine.set_upscaler(e, engine.UPSCALER_TEMPORAL, sharpness)` draws the scene
  below the window's size and gathers it from frame to frame into the window's
  own, on any card: one pass of plain arithmetic, no vendor's library. It stands
  in for the temporal pass while it draws. Off until a program asks for it, and
  no quality level turns it on.
- Ground a thing has uncovered starts its picture anew, a wire that a frame
  misses is kept, and a car the camera follows keeps the picture it has.
- `engine.upscaler_in_force(e)` says in words which upscaler draws, and why where
  it is not the one asked for. OpenGL has the spatial one, as before.
- The options menu of the examples has it as "Temporal", after the choices there
  were, so a saved choice keeps its meaning. Its MSAA line no longer took any
  choice past the spatial one for DLSS.
- `tests/test_gpu_upscale_time` and `tests/test_upscale_time` hold it to pictures
  with known answers and to the same view drawn at the window's own size.
