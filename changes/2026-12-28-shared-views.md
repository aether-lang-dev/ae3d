### Views drawn with the window's frame share its scene (#1653)

- **`engine.view_render_deferred(e, view, camera)`** draws a view at the
  start of the window's next frame, as UE's `CaptureSceneDeferred` does. The
  first camera of the frame sends the edits, chooses the levels and the poses
  and builds the rays' structure, and the others draw from it. A window with
  two views built three structures a frame and builds one, and the pictures
  are the same to the bit as `engine.view_render`'s
  (`tests/test_views_together`). For a mirror, a monitor or a split screen.
  On OpenGL the view is drawn at once.
- **Merged draws are found by mesh and surface.** A gather filed its merged
  draws by their mesh alone, so a scene of few meshes in many materials
  compared every model with every material, for every camera. 2,900 models of
  3 meshes in 700 materials took 4.4 ms to gather for the window and 8.1 for
  a view, and take 0.29 and 0.35. What the processor takes to record that
  scene's frame, both changes together, over two rounds with other work on
  the machine:

  | recording a frame, ms | before | after |
  |---|---|---|
  | 1920x1080, the window alone | 11.5, 13.1 | 6.8, 7.3 |
  | 1920x1080, with a view every frame | 26.2, 28.3 | 14.0, 11.9 |
  | 1920x1080, with a view every second frame | 22.3, 18.7 | 10.3, 10.1 |
  | 2560x1440, the window alone | 11.3, 12.5 | 6.9, 8.0 |
  | 2560x1440, with a view every frame | 25.5, 29.9 | 15.4, 15.3 |
  | 2560x1440, with a view every second frame | 22.7, 22.5 | 12.4, 9.8 |

  Nearly all of that is the gather. The sharing takes 1.1 ms off the
  window's recording (`cpu: models` 0.23 and `cpu: rays` 0.85, both to
  nothing) and 0.11 ms off the device's.

  `tests/test_material_key` holds how the surfaces spread.
- **The profiler splits a Vulkan frame's recording by phase**: `cpu: <phase>`
  for the window and `cpu view: <phase>` for a view, from `lamps` to `post`
  (docs/performance.md, "A frame's cost by system").
