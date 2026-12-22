### A view costs the same each time it is drawn, however often that is

- **#1693.** The still models' ray records (#1642) and the cut-outs' table are
  kept in buffers that hold what their last frame wrote. The window and every
  view shared two of each, by frame slot. A view that missed a frame swapped
  which camera's records came to which buffer, so every key missed and both
  the view and the window wrote every record again. The window and each view
  now have two of their own (`ae3d.vkviewring`), taken in the order that view
  is drawn; the top level structures and their scratch are still shared.

  | CPU `vulkan: record`, 40,000 still boxes, ms | main | branch |
  |---|---|---|
  | view drawn every frame, a draw | 0.21 to 0.25 | 0.20 to 0.22 |
  | view drawn every 2nd frame, a draw | 1.29 to 1.42 | 0.20 to 0.29 |
  | view drawn every 3rd frame, a draw | 1.32 to 1.52 | 0.20 to 0.30 |
  | the window beside it, every 2nd, a frame | 0.78 to 0.86 | 0.22 to 0.29 |

  RTX 4070 Ti, two runs of three rounds each, 300 frames a round. A view adds
  64 bytes an instance record, twice.
- The normals that reflections read are kept by each table's own number and
  place, where two counters stood for the two frame slots.
- `tests/test_view_rays` (12 checks; 5 fail on main) counts the records kept
  with a view drawn every 1, 2 and 3 frames, moves a box while the view is not
  drawn, and frees a view and makes another. `tests/test_view_ring` (7, no
  GPU) holds that no buffer is taken while a frame in flight may read it.
