### Engine start: timed by phase, and a pipelines' cache of the engine's own (#1434)

- `AE3D_START_TIMES=1` prints `engine_run`'s start a line a phase, from its call to the scripts' `start()` having run: the window, the device and the backend, the textures' images decoded, the models taken up, the rest of the start, and the scripts' start. Each phase is its wall time less what the backend's own clocks gained meanwhile. Those clocks (`vkdevice.clock_add`: the pipelines made, the meshes and the textures taken up, the batched copies and ray structures waited for) are lines of their own, so the lines add up to the start.
- Every pipeline the Vulkan backend makes now goes through `vkdevice.graphics_pipelines` / `compute_pipelines`, on one `VkPipelineCache`. The cache is read as the device opens, from `ae3d_pipelines.cache` beside the executable (`AE3D_PIPELINE_CACHE=path`, `0` for none), and written back atomically as it closes, only when it grew. This works as UE's PSO cache and Unity's do.
- Measured on an RTX 4070 Ti, `examples/race_track`:

| Start | Pipelines | Device and backend | In all |
|---|---|---|---|
| No cache file, driver's cache cold (a new build) | 9328 ms | 733 ms | 10099 ms |
| Driver's cache warm, engine's off (`AE3D_PIPELINE_CACHE=0`) | 118 ms | 398 ms | 552 ms |
| Engine's cache file | 13 ms | 506 ms | 554 ms |

- The driver keys its cache to the executable, so every new build started cold. With the engine's file, a cold start takes as long as a warm one. Warm, the two cost the same, since reading the 3.2 MB file moves about 100 ms into the device's phase.
- `tests/test_pipeline_cache` (new): a start with no file writes one; the next reads 3.2 MB and makes its pipelines in 61 ms against 9002 ms; `AE3D_PIPELINE_CACHE=0` reads and writes nothing.
