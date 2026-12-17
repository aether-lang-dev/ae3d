### Short engine calls

- Use `engine.camera(engine.of(go))`, `engine.run(e)` and the other short
  names throughout AE3D, including the README and new project templates.
  Aether resolves these calls to the same exports. Existing projects can
  migrate one file at a time with `ae fmt --short-names`.
