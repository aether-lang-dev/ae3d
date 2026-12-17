### HDR backdrop, material studio and video options

- Show the lighting environment at far depth in Vulkan and OpenGL with `engine_set_environment_backdrop`. The background follows the lighting yaw, with its own gain and mip level. The original sky remains the default (#883).
- The material studio shows a moving colored light, a changing clear coat finish and, on Vulkan, a live local reflection. Empty ray scenes now discard stale geometry when the last model leaves.
- `quality_with` batches a preset with its overrides into a single device update. The scrolling options example adds MSAA, cascade size, texture filtering, GI, ambient occlusion, bloom, temporal sharpness and a frame cap. The choice lists use the menu's pipe delimiter, so saved indices can be selected again.
