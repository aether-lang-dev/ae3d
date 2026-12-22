### The slowest frames, whole

- **#1695.** `AE3D_PROFILE_WORST=n` keeps the `n` slowest frames of a run (up
  to 256) with every section's time and calls in each, and says them slowest
  first, what stood out most over its own mean at the top. One frame was kept
  before, and each section's own worst falls in a different frame, so a 1
  percent low could not be put down to anything. By the section
  `AE3D_PROFILE_PEAK` names, or the whole loop. In code:
  `profiler.keep_slowest`, `slowest`, `slowest_frame`, `slowest_ns` and
  `slowest_calls`.
- Four sections time what most frames do not do: `vulkan: pipelines made`,
  `vulkan: memory made`, `vulkan: ray structures made` and
  `vulkan: device waits`.
