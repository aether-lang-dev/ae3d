### Models on a mesh written every frame are drawn together

Models that share a mesh (`core.model_share_mesh`) which the program writes every
frame were drawn one by one on Vulkan, in the scene and in every shadow pass
(#2031). They are now one draw, as they are when nobody writes the mesh, and each
still has its own motion vector.

- A merged draw keeps the mesh's own colours (`core.mesh_set_color`). Models on one
  such mesh lost them in the frames after an edit, when nothing was written.
- A written mesh's structure for the rays is updated only in frames that trace
  (#2030). With the rays off it waits, and the first frame that traces again does
  one update for everything written meanwhile.
- The materials of copies with distance levels are summed once for the probes'
  records, and not once a level (#1647).
