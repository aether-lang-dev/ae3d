### A frame recorded by several threads (#2171)

- **The passes cut into pieces.** The opaque pass, the depth before it, the
  transparent one and the shadows' maps are listed first and recorded in pieces
  over the job pool, each piece into a command buffer of its own; the frame's
  buffer runs them in the list's order. The picture and the counts of draws and
  binds are the same with one thread and with many.
- **The scene gone through once.** A dozen steps of a frame each asked
  something of every model. What the frame does for only some of them is now
  found in one pass over the pool, as is what the camera sees and what the rays
  hold, and only the lists are put together on the frame's own thread.
- **The rays' records written over the pool**, for the models drawn on their
  own: their places are taken in the scene's order first.
- **A switch.** `vulkan.set_passes_apart(false)` or `AE3D_PASSES_APART=0`
  records the passes on the frame's own thread.
- **`benchmarks/bench_record`** says what the recording costs, section by
  section, both ways, and ends with 1 when the two did not draw the same.
- **What moved, placed over the pool.** A model that rides on another, and any
  written to since the last frame, had its matrix and its bounds worked out by
  the first step that came to it, on the frame's own thread. They are worked out
  over the pool at the frame's begin, the ones above before those that ride on
  them.
- **A merged draw's copies written over the pool**, matrix and record in one
  step: a shadow's batch holds what moves among what stands, so a street of
  moving parts wrote all of them again every frame on one thread.
