### A Lambert's or Phong's own envMap in a batch (`ae3d.batch` version 11)

- **Draws grow to 101 words**: `ENVMAP_WORDS` (4) at `DRAW_ENVMAP` (97),
  a draw's envMap mapping (0 none; 1 three.js's CubeReflectionMapping, 2
  its CubeRefractionMapping), combine (0 MultiplyOperation, 1 MixOperation,
  2 AddOperation), reflectivity and refraction ratio.
- **A mapping** is the Lambert's and Phong's alone, and names a plain cube
  (`ENV_CUBE`) as the draw's own environment (version 9's words: its id,
  and its rotation, three.js's envMapRotation uniform less the turn round
  of x it gives a CubeTexture, which the plain cube of one has already).
  `batchmaterials.batch_env_combine` does what three.js's envmap_fragment
  does for a cube texture with ENV_WORLDPOS: the view's direction to the
  pixel reflected about its normal (`reflect`) or refracted through it at
  the ratio (`batch_refract`, GLSL's refract, which the quote grammar has
  no word for), turned into the map's frame, read from the plain cube at
  the level the pixel's footprint asks (`env_cube_lod`, as the background
  reads one), then combined with the outgoing light (everything but the
  fog): `mix(lit, lit * env, r)`, `mix(lit, env, r)` or `lit + env * r`.
  Such a draw is not lit by the cube (three.js's usePMREM is false for these
  two materials with an envMap), nor by the scene's environment.
- Refused: a mapping or combine past the last, a reflectivity or ratio
  that is not a number, a mapping on another material, a mapping with no
  environment of its own or naming a PMREM, and (as before) a Lambert's or
  Phong's own environment with no mapping; each changing nothing.
- Why: three.js's webgl_materials_cubemap (three MeshLambertMaterials with
  an envMap: reflecting and multiplied, refracting at 0.95, reflecting and
  mixed at 0.3).
- `tests/test_batch` (`v11_checks`): a quad facing the eye reflecting a
  cube texture of known faces, the pixels either side of its middle held
  to envmap_fragment's maths (the CubeTexture read at (-x, y, z)) for
  reflection and refraction, Multiply, Mix and Add, the Lambert and Phong
  alike, an envMapRotation of half a turn; and the refusals.
- No motion code was changed.
