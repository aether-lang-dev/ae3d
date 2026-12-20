### A minimised window is a state, not a failure (#1567)

- platform: a borderless window no longer minimises when it loses the focus (GLFW_AUTO_ICONIFY off), as UE5's WindowedFullscreen and Unity's FullScreenWindow keep their monitor. An exclusive one still does, as its display mode goes back to the desktop's. `platform.window_minimised(win)` says whether a window is minimised.
- vktargets: a surface with no size (`vktargets.surface_empty()`) makes no swapchain and is not a device failure.
- vkframe: while the surface has no size, the frame waits for one and keeps the resize pending; it no longer counts a failed frame, so two seconds minimised no longer end a run.
- engine: a minimised window's loop steps its world at 60 Hz (MINIMISED_HZ), waiting on the window's events between frames, instead of spinning a whole core.
