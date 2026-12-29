### A mesh written every frame keeps its buffers (#2018, Vulkan)

- A cloth, a softened solid or a lake was uploaded as a new mesh in every frame:
  three to five device allocations, its indices sent again, its structure for
  the rays built from nothing, and the last frame's waiting to be freed. From its
  second edit on, its vertices go over the ones it has, and nothing is allocated.
- Its structure for the rays is updated in place, and built from nothing every
  seventeenth change, each mesh at its own turn, by the rule the skinned figures
  have. A mesh edited once is uploaded and shared as before.
- On an RTX 4070 Ti a cloth of 64 by 64 vertices written every frame adds
  0.06 ms to the frame's call on the CPU, where it added 0.4, and a lake of 160
  by 160 adds 0.02, where it added 0.7.
- `tests/test_written_mesh` counts the allocations, the uploads and the builds,
  and holds the picture to that of a mesh made in the same shape.
