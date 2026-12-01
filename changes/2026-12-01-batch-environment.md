### Environments in a batch (`ae3d.batch` version 6): three.js's PMREM

- **An environment** is a scene of its own in the batch, sent once: its
  lights and draws (of the batch's meshes, textures and instance sets),
  its cube's side (three.js's cubeSize, a power of two from 64 to 512),
  its blur (sigma), its cube camera's near, far and position, and its clear
  colour. A batch then names the environment its scene is lit by, with
  three.js's environmentIntensity and environmentRotation. An environment
  is kept till it is freed or sent again; four at most live.
- **Made as three.js's PMREMGenerator.fromScene makes it**, when the batch
  is taken: the scene drawn into a cube of six faces (OpenGL's cube
  faces, as three.js's CubeCamera draws them), linear and unclamped;
  blurred twice by three.js's spherical Gaussian (20 golden-angle samples
  a pass, each pass sigma over the square root of 2) and mipmapped; then filtered level by level into the PMREM (levels 0 to
  log2(side) - 3, roughness 1 - sqrt(1 - k / last)): the sharp levels by
  GGX's visible normals (256 Hammersley samples, each read at the level
  its solid angle matches), the last three integrated over the cube's
  16-texel level. Quoted passes of `ae3d.batchmaterials`, each over a quad.
- **Lit by it as three.js's lights_fragment_maps lights**: the standard,
  Lambert and Phong materials take its irradiance along the normal from
  its last level (getIBLIrradiance), and the standard its radiance along
  the bent reflection at roughnessToMip (getIBLRadiance), into the
  multiple-scattering split the hemisphere's light already took.
- **A cube in a 2D texture**: six faces three across and two down, read
  as OpenGL reads a cube texture, seamlessly across its edges (a texel past
  an edge is the next face's); the sampler reads it where all four texels
  are on one face. Across a corner it reads one face's texel where OpenGL
  averages three.
- **GL**: float canvases (`gl.renderer_canvas_new_float`: 32-bit floats
  with mipmaps; half floats, as three.js's targets are, came out 0.24% dark
  on Mesa's llvmpipe, which rounds a half-float target's colour toward
  zero; in floats the dynamic instancing example's PMREM is three.js's to
  0.02% along each axis, but for one row of one light panel that the two
  rasterisers cover differently), drawn only when
  `gl.renderer_canvas_render` asks, never with the frame's canvases;
  `gl.renderer_canvas_floats` reads one back), a canvas
  draw into a rectangle (`gl.renderer_canvas_draw_viewport`), and
  `offscreen.target_create_float`.
- The lit and basic pixel shaders' output step can keep light linear (its
  `tone.z`), as three.js writes into a render target of linear colour.
- Refused with the reason, changing nothing: a side that is not a power of
  two from 64 to 512, a sigma not 0 to 1000, a bad near or far, an
  environment's light that casts a shadow or projects a map, its draw
  that casts or receives one, a draw of a mesh, texture or set that is not
  there, an environment sent twice or of id 0, freed when it is not there
  or twice, more than four, and a scene lit by one that is not there.
- `tests/test_batch`: a room of one colour over 1, blurred, its PMREM that
  colour at every texel of every level, lighting the coloured cube's
  standard material as three.js's model says (to 3/255); a room of six
  walls, its sharp level the walls and its last level three.js's
  integration done on the CPU (worst 0.0008); a white Lambert cube in it,
  turned by an environmentRotation and seen with the eye gone round, each
  face its normal's irradiance (to 2/255); and the refusals. The
  eye-gone-round case caught the view's turn applied the wrong way round.
- No motion code was changed.
