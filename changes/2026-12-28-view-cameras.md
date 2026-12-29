### Each view keeps its own levels of detail (#1371, #1542)

- **No two views share a camera's levels.** A view's levels, and the fades
  between them, were kept by its number modulo six, so the seventh view and
  the first changed each other's. Each live view has its own now, 16 at a
  time; one past them changes level at once until another is freed.
- **What casts is the window's choice of the same frame** when a view or a
  probe is drawn before it: the scene the rays trace is built by the first
  picture of the frame, and had the level the window showed the frame before.
