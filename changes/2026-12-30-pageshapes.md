### A 2D page can be shapes in the world, sharp up close, bent, waving or pulled apart

- `ae3d.pageshapes` makes every shape of an `ae3d.scene2d` page triangles in
  the world instead of a texture: an edge is an edge at any distance. The page
  goes round a cylinder, waves as a flag, or comes apart by shape, by
  `scene_id` or by named group (ae2d e421294), and `pageshapes.at` says which shape a ray meets on any of them.
- `ae3d.polycut` cuts outlines, by either fill rule and inside clips, into
  triangles that meet without gaps and cover nowhere twice.
- `examples/page_shapes.ae`: a can's label, a compass coming apart, a flag, a
  box and a floor of pages. `examples/rules.ae`: a sunflower, a tree and
  starlings, each a rule of a few lines.
