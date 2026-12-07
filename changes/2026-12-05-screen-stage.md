### A program's screen pass reads the scene, and can run before the tone curve (#1119; Vulkan)

- `gpu.bind_scene_color(s, name)` and `gpu.bind_scene_depth(s, name)`: the
  engine binds the scene's HDR light and the camera's depth to the pass's
  textures of those names each frame, and sets its `inv_view_projection`
  and `view_pos` captures where it has them, so a pixel's depth gives its
  world position (`ae3d.shaders.ssao.world_at`).
- `engine_set_screen_pass_stage(e, BEFORE_TONEMAP | AFTER_TONEMAP)`: before,
  the pass runs in the scene's light after the temporal pass, into a
  target of its own that the upscaler, depth of field, bloom and the tone
  curve then read: mist, murk, god rays and outlines bloom and grade as the
  scene does. After, as before, over the shown frame. OpenGL draws it
  after.
- A pass that reads the depth makes the frame draw one.
- `tests/test_screen_stage.ae` (`tests/lib/scenepass`, its SPIR-V by
  `tools/scene_pass_test_spirv.ae`), in docs/screen-pass.md.
