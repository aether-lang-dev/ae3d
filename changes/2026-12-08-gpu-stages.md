### The GPU's time per pass beside the CPU's (#1275)

- **AE3D_PROFILE prints the device's stages** as sections beside the CPU's,
  `profile gpu: <stage>: mean= worst= at= calls=`, each frame's from its
  timestamps at the frame the CPU recorded it in, so a worst frame is told
  apart as the CPU's or the device's. Nothing is added or read with the
  profiler off or where the device keeps no time.
- **Grass, volumetric fog, a program's screen pass and the composite (the
  tone curve, the colour grade and FXAA) are stages of their own**, with
  `post_rest` the rest of post; they were folded into the sorts, opaque and
  post. The frame has eighteen timestamps (ten before), and the leaf stages
  add up to the frame: `test_vk_stages` holds one frame's leaves to its
  whole within a microsecond, and each new stage to its pass on and off, on
  an M1 Pro and on lavapipe.
- **The grass's blades are drawn after the other opaque draws**, between
  their stamps, and the clusters' cut is recorded before the grass's
  placing.
