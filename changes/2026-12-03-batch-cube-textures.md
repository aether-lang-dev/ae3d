### Cube textures and a draw's own environment in a batch (`ae3d.batch` version 9)

- **Cube textures**: texture flag 256 makes a texture three.js's
  CubeTexture (CubeTextureLoader's): its bytes are six image files, its
  faces in three.js's order (px, nx, py, ny, pz, nz), with `CUBE_WORDS`
  (12) before them, each face's offset and bytes. The faces are decoded
  (`ae3d.picture`), each square and all one size (`MAX_CUBE_FACE`, 2048, a
  side at most), and kept three across and two down in one texture, each
  face's texel (s, t) its image's column s and row t from its top, as
  OpenGL reads a cube's face and three.js uploads a CubeTexture (flipY
  false); sRGB or not, no other flag. Only an environment reads one: a
  draw's map or a light's map naming one is refused.
- **Environments of a cube texture**: an environment's source can be a
  cube texture. Its cube's faces are made as three.js's
  `PMREMGenerator.fromCubemap` makes them (`batchmaterials.env_cubemap_pixel`:
  its cubemap material, the texture read along each texel's direction with
  x turned round, flipEnvMap -1 for a CubeTexture, between texels at its
  first level, seamlessly), then its PMREM as a scene's or an
  equirectangular texture's; or a plain mipmapped cube (a background).
- **A draw's own environment**: a draw grows by `ENV_SCENE_WORDS` (11) to
  97 words (`DRAW_ENV`, 86, is where they start): an environment's id (0:
  the scene's), its intensity and rotation, three.js's material.envMap
  (which WebGLCubeUVMaps makes a PMREM), envMapIntensity and
  envMapRotation. The standard material alone takes one, in the scene's
  environment's place; it must be a PMREM; an environment's own draws
  have none.
- **Normals made unit each vertex**: the normal and lit pairs' vertex
  shaders normalise the eye-space normal before it is interpolated, as
  three.js's normal_vertex makes vNormal (`normalize(transformedNormal)`).
  A mesh whose normals are all one length drew the same before; one whose
  normals are of other lengths (three.js's MarchingCubes sends its field's
  gradients, unnormalised) was interpolated toward the longer ones, which
  moved sharp reflections and highlights: on webgl_marchingcubes' shiny
  pose 97.37% of the blobs' pixels were within 6/255 of three.js on the
  same llvmpipe, 100.00% (the worst 1/255) after.
- `tests/test_batch`: a cube texture of six PNGs of known colours, its
  plain cube's faces held to three.js's fromCubemap (+x's face is the nx
  image's, -x's px's, +y's top rows the py image's top, +z's left the pz
  image's right, sRGB decoded); a standard draw lit by its own PMREM of it
  drawing exactly as one the scene's PMREM lights (0 pixels differ), not as
  one with none, and its own over the scene's the same; refusals (a
  Lambert draw with its own environment, its own a plain cube or not
  there, its intensity not a number, a cube texture as a map, faces of two
  sizes, a cube texture with another flag, a face past its bytes); a quad
  whose left corners' normals are (1, 0, 1) and right ones' (-10, 0, 10),
  drawn by the normal material, (0, 0, 1) halfway across (128, 128, 255;
  (47, 128, 226) before the normals were made unit each vertex). Every
  test draw grows by its eleven words.
- No motion code was changed.
