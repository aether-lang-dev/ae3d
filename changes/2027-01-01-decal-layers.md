### Preparing texture arrays on the job pool (#2275)

- Vulkan resamples independent layers directly into the packed array. A
  CPU replay of 66 patterned layers at 1024 by 1280 reduced the median
  time to resize, pack and release the pictures from 603 ms to 286 ms
  with two threads and to 542 ms on one thread. All 346,030,080 bytes
  matched over five runs. This excludes decoding and GPU work.
