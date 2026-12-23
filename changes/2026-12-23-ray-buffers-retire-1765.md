### The rays' buffers grow without draining the device (#1765)

- **What was wrong.** A frame with more traced instances than its records held
  waited for the whole device before it let the old buffer go. Paddock measured
  2.7 and 12.3 ms, in two frames in a row. The structure over the records and
  its scratch waited too.
- **What it does now.** The old buffers go behind the frames in flight, as
  textures do since #1761 (`vkhost.buffer_retire`).
- **Checked.** `tests/test_ray_records`: a scene grown from 1,100 records past
  4,096 makes no wait, and nothing is left waiting frames later.
