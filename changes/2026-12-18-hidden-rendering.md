### Balanced screen reflections and verified lighting measurements

- Rotate the existing eight rough reflection taps as four opposite pairs
  at equal-area radii. On 12 Street Life views the change reduced RMS
  colour error against a 256-sample disc on every view, from a mean of
  1.99 to 1.88 levels at 1080p. The comparison covered pixels where the
  reference changed a colour channel by more than three levels. Some
  high-contrast edges remain (#920).

- Hidden windows skip desktop decoration. On Windows a decorated 3840 x
  2160 request produced 3840 x 1061. OpenGL's window fixture now checks
  a 2160-pixel target, and the Vulkan Night Line sweep verified all 36
  framebuffers across 1080p, 1440p and 2160p.
- Compare GI settings with `scripts/bench_night.py`.
  At 3840 x 2160 on an RTX 4070 Ti, the four-frame sweep took a median
  1.472 ms in the lighting stage, against 1.864 ms for a full sweep
  each frame. Three runs per mode, 600 measured frames per run, fixed
  30 Hz simulation, automatic reflections and platform shadows enabled in a local build with #1580.
- Read local and world mesh bounds as a named `BoundingSphere` from
  source or the compiled library. Both geometry tests now link against
  the shared engine. Locally they compiled in 540 and 359 ms with Aether
  0.993. The tuple API remains available to source callers.
- Reproduce UDP interpolation stalls with `AE3D_UDP_REPLAYS` and
  `AE3D_UDP_STALL_MS` (#1538). Keep the real socket test. Allow up to
  three extra seconds only when the five-second run collected too few
  samples. Preserve every earlier error and accuracy threshold. Across
  256 seeds each at 100, 110 and 120 ms stalls, all 768 passed where
  the previous sampling window fell short 98 times.
