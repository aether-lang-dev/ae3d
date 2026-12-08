### Parallax occlusion mapping (`ae3d.core`, the lit shaders, #1264)

- **A material's height, drawn**: `material_set_height_path` packs a height
  map into the surface texture's A, and `material_set_parallax(m,
  amplitude, reference, steps_least, steps_most, fade_start, fade_end)`
  marches the eye's ray through it, as UE5's ParallaxOcclusionMapping
  does. The march takes more steps at grazing angles and refines its last
  step by the secant. Its slope comes from the UV's world gradients, so the
  amplitude is in metres, and it reads at the mesh UV's footprint, so a
  grazing march does not shimmer. It fades out by distance.
- **Its own shadow**: `material_set_parallax_shadow(m, steps)` darkens the
  lee side of what the height raises, from the key light.
- **Layered ground**: a ground with layers marches its layers' heights
  (their colours' alpha), weighted by the vertex weights. No height map
  needed.
- **No new sampler**: the height rides in the ORM texture's free A.
  Triplanar surfaces and hex-broken layers are not marched.
- **Scene files** keep `height_path` and the `parallax_*` fields.
- **Measured**: `tests/test_parallax.ae` checks the march against real
  geometry lowered by the same depth, within a pixel, at 60 and 80 degrees
  (within 0.001 of a row measured). `benchmarks/bench_parallax.ae`, a
  cockpit view of a 2 km road at 1080p: +0.29 ms GPU, +0.42 ms with its
  shadow.
