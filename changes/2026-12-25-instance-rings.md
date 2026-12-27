### Vulkan gives a growing instance stream room for its first sixteen records

- Match the CPU stream's starting capacity when making a ring for a
  small batch. Only live records are written and drawn. In the Vulkan
  growth check, going from one to 256 instances makes five rings where
  it made nine, saving eight buffer allocations. Both finish at 20,480
  bytes per frame slot. Peak buffers awaiting retirement fell from four
  to two.
- In Paddock's 24-car run down the straight, Vulkan memory allocations
  fell from 998 to 554 over 550 frames. Peak installed ring capacity
  across the run rose from 6,899,936 to 7,158,240 bytes, excluding
  buffers awaiting retirement and driver overhead (#1854).
