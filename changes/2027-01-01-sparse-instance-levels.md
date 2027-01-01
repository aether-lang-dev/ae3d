### Smaller distance groups for sparse instanced scenery

- Refine sparse placement grids once when occupied cells average
  over twice the target number of copies. Keep distance
  levels conservative and sort only the occupied cells (#2291).
- In a close view of 9,628 spectators at 1280 x 720 on Vulkan, shadow
  maps took 0.500 instead of 1.087 ms and the opaque pass 2.378 instead
  of 2.828 ms over 300 frames. Draws rose from 332 to 384 and CPU
  time from 4.478 to 4.742 ms. Changes in the chase view were small.
- The macOS leak pass avoids classifying timed suites again on replay.
  Four shards read 356 instead of 381 source files for clock checks.
  Failure output can no longer change the replay flag.
