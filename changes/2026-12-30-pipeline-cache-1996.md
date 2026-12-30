### The pipelines' cache keeps what the build uses

`ae3d_pipelines.cache`, beside the executable, held every pipeline any build or
program in that directory had ever made: 105 MB after a day of builds, handed to the
driver whole at every start (#1996).

- The file now has a cache for each pixel or compute shader, and a start gives the
  driver those it uses and no more.
- As the device closes, what is of a shader the engine no longer has leaves the file,
  and what a driver made before it was updated.
- Past 64 MB, what this run did not use leaves it too, the longest unused first. What
  a run used stays, but for one case: still past 64 MB, the caches made with the most
  vertex shaders of older builds go, and are made again at the next start.
- A file of an older build is not read: its one cache cannot be told apart. The first
  start after this update makes its pipelines from nothing, once.
- `ae3d.vkcache` is that file by itself. `vkdevice.shader_module` makes a shader
  module the cache knows, `vkdevice.pipeline_cache_of` gives the cache a pipeline is
  made against, in place of `vkdevice.pipeline_cache`.
