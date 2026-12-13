### Vulkan: the grass's commands after the last frame's copy; a window it cannot show

- **Sync hazard:** sync validation on Intel ANV and AMD RADV reported, in
  test_pushers about ten times a run, `vkCmdUpdateBuffer` writing the
  grass's indirect commands (120 bytes) while the frame before's
  `vkCmdCopyBuffer` of them to the host still read them: the barrier before
  the update had no transfer stage in its source. It and the crowd's (the
  same pattern) now have. test_pushers runs under the layer in ci.sh.
- **A window only lavapipe can show:** under an X server without DRI3, RADV
  and ANV cannot present (`No DRI3 support detected`), and the window was
  drawn on the CPU by lavapipe, at a whole core, nothing said. Such a
  window is now refused naming the GPU (`AE3D_VK_DEVICE=llvmpipe` still
  takes it), and the engine, when Vulkan will not start for its window,
  draws through OpenGL in a new window (`AE3D_API=vulkan` holds it to
  Vulkan). Measured here on Crostini, where Venus cannot make a swapchain
  over X11: `examples/lights` used to stop at once; it now draws through
  OpenGL.
- **Frames that cannot be shown:** a surface or device lost, or 120 frames
  in a row that would not be begun or presented, ends the run with a
  message (`vulkan.frames_lost`), where the loop asked for frames for ever.
