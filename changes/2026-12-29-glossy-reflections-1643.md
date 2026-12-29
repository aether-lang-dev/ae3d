### Reflections as rough as the surface (#1643)

- **`engine.set_glossy_reflections(e, true)`**, or `AE3D_GLOSSY=1`: the traced
  reflections of a surface that is no mirror are as soft as it is rough. A
  brushed panel no longer mirrors like a polished one, and a wall is sharp in a
  satin floor at its foot and soft at its top. Each pixel sends one ray of its
  surface's lobe, gathered over the frames and spread over the lobe's own print
  on the screen (`ae3d.shaders.glossy`). It runs on any Vulkan device that
  traces rays and needs no vendor's runtime.
- Off unless asked for. `examples/atrium.ae` at 1920x1080 on an RTX 4070 Ti:
  0.31 ms for the history, 0.42 for the filter and 0.28 more in the opaque
  draws.
- Against the mean of 256 frames of bare rays, the edge of a wall in a floor of
  roughness 0.3 is 0.06 m wide at its foot and 0.73 m at 1.5 m up, where the
  rays have 0.06 and 0.63 and the ray down the middle had one pixel at both. A
  still frame is 0.075 of the light off the rays' mean a pixel, one frame of
  rays 0.546; from a camera going by, 0.141 against 0.590.
- A post 8 cm wide in a wet, uneven road, driven up to at 6 m/s: one ray a pixel
  drew it as dark cracks of another shape in each frame, 2.56 levels of 255 a
  pixel from a frame to the next. It is a soft streak now, and changes by 0.62.
- `engine.glossy_reflections_drawn` says whether the frames are drawn with it
  yet, `engine.glossy_reflections_refused` why not. `docs/rendering.md` says
  what blended things, views and multisampling do.
- Two new stages in the frame's timing, `mirror_history` and `mirror_filter`.
