### An object leaving the scene takes its model out of the renderer (#1144)

- **The bug**: an object destroyed by a roll back or a save's load
  (`ae3d.persist`, through `scene_destroy_later`), or taken out with
  `scene_remove`, was freed with the model it owns while the renderer still
  held that model. Only `engine.destroy` took the model out first. The
  renderer went on reading and writing the freed model every frame
  (`reupload_changed`, `wants_scene_depth`, the agent's frame figures).
  `test_agent_checkpoint` crashed on Windows on every run (a segfault in
  `vulkan_wants_scene_depth`, the freed model's mesh read as 0xbaadf00d) and,
  on Linux, corrupted the heap so that a later `free` aborted (signal 6 in
  `json_free`, intermittent: it depended on what reused the freed block).
- **The fix**: a scene tells its host of an object leaving, before it is
  freed (`behaviour.scene_set_on_leave`, called by `scene_remove`, which every
  way out ends in). The engine sets it for every scene it runs and takes an
  owned model out of the renderer, the camera's world and the upload queue,
  when it is still there; `engine.destroy`, which takes it out at once, is
  unchanged.
- **Measured**: `test_agent_checkpoint` built as CI builds it (-O0) on
  Windows, Vulkan: 0 of 20 runs passed before (19 segfaults, one start-up
  exit 127), 200 of 200 passed after, 0 warnings; three new checks that the
  renderer draws the scene's objects' models and nothing else. The 27
  `test_agent*` and `test_net*` suites, `test_contacts`, `test_persist`,
  `test_scene` and `test_gameobjects`: none from pass to fail.
