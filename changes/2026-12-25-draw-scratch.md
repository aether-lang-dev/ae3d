### Less allocation when a car or a crowd enters view

- Vulkan keeps the two buffer descriptions needed to update a draw
  set alongside its other write scratch (#1852). In a 24-car opening
  sequence the driver received the same 516 set updates across 120
  frames. This removes 1,032 allocation and free pairs from that path.
  The frame 120 images matched byte for byte.
- The car sound generators reject empty loops and lengths whose
  crossfade, filter or kerb click would overflow a sample index.
  Valid loops kept the same spectrum and seam test readings.
