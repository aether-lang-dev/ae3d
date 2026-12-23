### Volumetric fog in a froxel grid (#915)

`engine_set_volumetric_fog(e, density, falloff, base, reach, anisotropy, albedo)`
fills the air with a height-falling medium on Vulkan. The fog is lit by:

- the sun through its shadow cascades, so shafts and shadows show through the air;
- the 16 nearest lamps within their reach;
- the sky's light.

Three compute passes run before TAA and the tone curve:

1. light each froxel of a 160×90×64 log-depth grid, jittered and reprojected against last frame's;
2. integrate front to back, conserving energy;
3. apply the fog over the scene by its depth.

It costs 0.95 ms at 2560×1440 on an M1 Pro. `AE3D_VFOG=n` turns it on at n thousandths a metre in any program.

The per-model `volumetric_*` preset of `ae3d.rendering` is retired. That covers the Config fields, the lit shader's
`calculate_volumetric_lighting` and the lamp haze both backends drew in distance fog (`rendering.set_frame_haze`,
`HAZE_*`). Scenes that saved a `volumetricIntensity` uniform still load, since uniforms are kept by name; it now
does nothing.

Tested by `tests/test_volumetric_fog.ae`:

- a roof's shadow through sunlit air;
- a still camera's frames agree;
- a lamp lights the air round it and none past its reach;
- with no fog the frame is unchanged.
