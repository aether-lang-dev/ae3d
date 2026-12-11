### three.js's MeshPhysicalMaterial's transmission in a batch (`ae3d.batch` version 13, no new version)

- **The transmission target** (three.js's `WebGLRenderer.renderTransmissionPass`):
  a batch with a transmissive draw (the physical material, transmission over
  0) draws, before its canvas, a float canvas of its size with its whole mip
  chain: cleared to the clear colour made linear (white at half alpha when
  the clear alpha is under 1), the background and every opaque draw (neither
  blended, adding nor transmissive) in the batch's order, not tone mapped and
  not sRGB encoded (the fog's colour made linear), its levels made. A
  double-sided transmissive draw's back faces are drawn as three.js draws
  them there, into a second such canvas that holds the background and the
  opaque draws again and reads the first: three.js's target is 4x
  multisampled and is drawn into while its resolved texture is read; ae3d's
  canvases have no multisampling, and a canvas read while drawn into is a
  feedback loop. Those back faces blend in their pixel shader, over what
  the first target holds at the pixel (`tback`), the alpha as three.js's
  blendFuncSeparate leaves it: a canvas's blending keeps the source's alpha,
  and an alpha map's clear stripe on a back face would make a hole in the
  target's alpha that the glass in front reads as light let through (the
  example's stripes showed it). No `ae3d.gl` change: `gl.renderer_canvas_new_float` and
  `renderer_canvas_render` as an environment's capture uses them.
- **The physical pixel shader** (`transmission_fragment`,
  `getIBLVolumeRefraction`): the transmission (times its map's red) and
  thickness (times its map's green); the view's direction refracted through
  the normal at 1 / ior, times the thickness and the world matrix's columns'
  lengths on the world's axes (three.js's modelScale, as a matrix in the
  eye's space), its exit point projected through the lens to the target;
  the target read with three.js's `textureBicubic` (`batch_texture_bicubic`:
  four bilinear reads a level, two levels) at log2 of its width times
  `applyIorToRoughness`; Beer's law for the attenuation colour and distance
  (0 for none); times the diffuse colour and one less EnvironmentBRDF; the
  total diffuse, direct (`batch_physical_diffuse`) and indirect, mixed to it
  by the transmission, the alpha by transmissionAlpha. The target is bound
  in the fourth slot's unit (sixteen samplers still).
- Refused: a transmission outside 0 to 1, a thickness, attenuation distance
  or attenuation colour under 0, a transmissive draw with a texture in slot
  4, and a transmissive draw in an environment.
- Not the same as three.js: its target has one sample a pixel where
  three.js's has four, so an edge seen through glass is one sample's; floats
  where three.js keeps half floats; an orthographic camera's view drawn as a
  perspective one's for the refraction; dispersion has no word yet.
- `batch_transmission_passes`: the targets the last batch drew (0, 1 or 2).
- Why: three.js's webgl_materials_physical_transmission (a glass sphere,
  double sided, transparent, an alpha map of stripes, over an Ultra HDR
  background).
- `tests/test_batch` (`transmission_checks`), held to three.js's maths
  worked out on the CPU from the same DFG table: glass of ior 1 over two
  opaque quads, each pixel reading its own place (B above, A below: the
  target's rows where the lens puts them); a thickness that moves where the
  target is read across an edge (ior 2.333, thickness 0 and 4); Beer's law
  over a path of 1 (thickness 0.5 on glass scaled by 2); a double-sided
  glass seen from behind, the light through it twice (two targets); the
  same at opacity 0.5, blended, its target's alpha kept at 1 (fails with the
  canvas's blending: the alpha lost); a
  transmission of 0 drawing no target; the refusals. Each fails on the code
  before (which refused a transmission).
- No motion code was changed; `ae3d.gl` is unchanged.
