### Added

- `ae3d.pageshapes`: a 2D page (`ae3d.scene2d`) as shapes in the world instead of a texture. Edges stay sharp at any distance. The page can go round a cylinder, wave as a flag, or be pulled apart by shape or by `scene_id`, and a ray says which shape it meets on any of them.
- `ae3d.polycut`: outlines, by either fill rule and inside clips, cut into triangles that meet without gaps or overlaps.
- `examples/page_shapes.ae` (a can's label, a compass coming apart, a flag, a box and a floor of pages) and `examples/rules.ae` (a sunflower, a tree and starlings, each a rule of a few lines).
