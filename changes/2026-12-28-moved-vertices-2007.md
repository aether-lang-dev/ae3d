### Vertices the program moves have motion vectors (#2007, Vulkan)

- A mesh a program shapes itself (`core.mesh_set_position`: a cloth, a dented
  panel, dug ground) was drawn with the motion of its model only. To temporal
  anti-aliasing, motion blur and an upscaler its vertices stood still, and they
  smeared the cloth over where it had been. Its motion vectors now go from where
  each vertex was last frame, with the model's move and the bones' on top.
- The places are kept from the first vertex that moves after a frame, and let go
  of when the next is over: 16 bytes a vertex while a mesh moves, nothing for a
  mesh nobody writes. A view drawn before the window's frame leaves them to it. Every draw's block holds one number more, in room it had.
- A mesh cleared and filled again, or added to, has its model's motion alone: its
  vertices are not the ones they were.
