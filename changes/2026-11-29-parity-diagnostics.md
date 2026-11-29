### CI says what differs when a parity frame disagrees

- **Host block**: Linux legs print the CPU model, vendor, core count, whether it
  has avx2/avx512f/avx512bw/avx512vl, the Mesa and Vulkan environment, and the
  vulkaninfo and glxinfo renderer lines, so a failure that comes and goes with
  the runner (the "two lights: frames agree" check) can be matched to its CPU.
- **Parity frames**: `test_backend_parity` prints where the differing pixels
  lie (bounding box and count) when a case's frames disagree, and with
  `AE3D_PARITY_DUMP_FAILED=<dir>` writes that case's two frames and an
  eight-times-amplified difference image there. CI sets it and uploads the
  directory as an artifact (14 days) when the run fails. No threshold or check
  changed.
