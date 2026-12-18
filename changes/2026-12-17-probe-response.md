### Control the cost of moving lights

- Set the Vulkan GI sweep to 1 through 16 frames with
  `engine.set_gi_update_interval`. The default is four. In Night Line,
  use G to change it as the train passes.
- Probes near a moving lamp now give older light less weight at longer
  sweep intervals. On an RTX 4070 Ti, after holding a lamp for 290 frames
  and removing it for 200, the test wall retained 0.18%, 0.67% and 3.42%
  of its red irradiance at intervals of 4, 8 and 16 frames respectively.
  The blend adds no tracing work.
- Reuse numeric temporary storage across CPU shader invocations. The
  sky test still checks every sample. Returned pixels remain independent.
- Move the sky test off the longest macOS job (160 seconds to run and
  382 seconds under leaks in run 50176045659). Handle singular leak
  reports and fail if a missing report is still absent after one retry.
  Release test allocations in the reflection and colour grading suites.
