### Synchronous blocks for asset tools

- `ae3d.jobrunner.run_blocks(count, grain, body, context)` shares the engine
  pool with `ae3d.geometry.run_blocks`. With no pool it runs the blocks on
  the caller. The new module has no imports. Using it in a vehicle painter
  reduced the sources covered by its cache stamp from 500,636 to 257,128
  bytes and removed the dependency on mesh and instance code (#2293).
- The macOS leak scheduler checks the nanosecond clock only in simulations
  whose scheduling depends on it. Over four shards that scan read 17
  sources instead of 325 with the same assignments and ordering.
