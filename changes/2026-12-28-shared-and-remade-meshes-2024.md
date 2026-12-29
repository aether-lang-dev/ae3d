### An edited mesh reaches all that draw it, and its lamp shadow (#2024, #2023, #2021)

- Several models may draw one mesh (`core.model_share_mesh`). An edit of it
  reached the first of them and the rest kept the old shape for good. Now all of
  them draw it, on Vulkan from one write. A mesh has a number, another after any
  change (`geometry.mesh_version`), and each model keeps the one it took.
- A lamp kept the shadow of a mesh's old shape until something else near it
  moved. It is drawn again when a mesh or a shadow mesh is written or a morph
  weight changes, over the lamp's static layer when that is every frame.
- A mesh made anew every frame, a liquid's, keeps buffers with room on Vulkan
  and is written over within them; past them the room doubles. One that is
  emptied, or added before it has anything in it, is drawn once it has.
- A mesh written after its model was placed and before it was added kept the
  bounds of its old shape on Vulkan until the model moved, and the views, the
  cascades and a pick went by those.
- Triangles, colours, second UVs, layer weights or skin weights set on a mesh
  that is already drawn were not sent before one of its vertices moved.
