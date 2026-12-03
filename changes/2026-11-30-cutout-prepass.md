### Cutouts through an alpha-tested depth prepass, and glTF doubleSided (#1185)

- **Alpha-tested depth prepass.** A cutout's depth is drawn first by the
  casters' pixel shader, which drops the clear texels, and its lit draw then
  tests against it without writing: overlapping leaf cards are lit once a
  pixel, as opaque surfaces are. On Vulkan through the opaque prepass (two
  more pipelines, `vkframe.set_prepass_cutout`); on OpenGL, which has no
  opaque prepass, through the shadow program before the opaque draws.
  `benchmarks/bench_cutout.ae` (400 trees of 900 leaf cards, 2560x1440, M1
  Pro, GPU scene pass): Vulkan 117.3 ms to 30.9 ms against 22.4 ms opaque
  (a later run on current main: 25.5 ms against 15.5 ms); OpenGL 180.4 ms
  to 60.9 ms (36.4 ms later). Shadows unchanged (9.0 to 9.1 ms Vulkan).
- **`doubleSided`** is the material's `double_sided`
  (`model_set_double_sided`): both faces drawn whatever the scene's face
  culling, so two-sided leaf cards need culling off for nothing else; kept
  in scene files (`double_sided`).
