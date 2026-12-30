### Two environment maps mixed by a share (#2151)

- `engine.set_environment_second(e, path, intensity)` keeps a second map beside
  the first and `engine.set_environment_mix(e, share)` says how much of the light
  is its: a room whose lamps go out, a day's hours baked as maps. It may move
  every frame and reads no file. Vulkan.
