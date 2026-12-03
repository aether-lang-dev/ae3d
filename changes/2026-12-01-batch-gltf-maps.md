### The standard material's maps, Ultra HDR images and backgrounds (`ae3d.batch` version 7)

- **A draw's maps**: version 7's draw is 86 words, its last 38 the normal
  map (tangent space, the normal scale), the roughness map (its green),
  the metalness map (its blue), the ambient occlusion map (its red, its
  intensity) and the emissive map, each a texture's id and its own uv
  matrix's rows on the mesh's one uv (three.js's channel 0), as a glTF's
  MeshStandardMaterial has them. The standard, Lambert and Phong materials
  take the normal, occlusion and emissive maps; the standard the
  roughness and metalness maps too.
- **Read as three.js's chunks read them**: the normal map in the frame
  getTangentFrame makes from the screen derivatives of the eye-space
  position and the map's uv (a mesh without tangents), turned round for
  a double-sided draw's back faces; the occlusion on the indirect light,
  raised for the bounces (computeMultiBounceOcclusion) on the standard's
  diffuse and, through computeSpecularOcclusion, its specular; the
  emissive map times the emissive. The standard's roughness now adds the
  geometry's (how fast the normal turns across the pixel), as three.js's
  lights_physical_fragment does.
- **Textures**: a texture read flipped (8, three.js's flipY false, a glTF's
  images), held at its edges (64 across, 128 up: ClampToEdgeWrapping), and
  an Ultra HDR image (16; 32 its light kept as half floats): the JPEG with a
  gain map that three.js's UltraHDRLoader reads, sent as its file with
  where its two images are and the loader's metadata, decoded here as the
  loader decodes it (the gain map scaled to the image between its texels,
  the loader's weight and sRGB curve and table, toward zero to a half),
  kept as floats, 4096 a side at most. Only an environment reads one.
- **Environments of a texture**: an environment's head grows to 13 words,
  its source (0 its scene, else an equirectangular texture) and its kind
  (0 three.js's PMREM, 1 a plain cube). A PMREM of a texture has its cube's
  faces made as PMREMGenerator.fromEquirectangular makes them (four reads
  a quarter of the pixel's step apart through three.js's equirectUv), then
  its levels as a scene's. A plain cube (16 to 1024 a side) is one read a
  texel, as WebGLCubeRenderTarget.fromEquirectangularTexture makes it,
  then mipmapped.
- **A background**: 13 words after the scene's environment, the
  environment the background is drawn from, its flags (1 not tone mapped),
  blurriness, intensity and rotation. It is drawn first, as three.js's
  backgroundCube material draws it: a PMREM at roughnessToMip of the
  blurriness, a plain cube at the level a GPU picks from the face
  coordinates' derivatives, times the intensity, tone mapped and sRGB
  encoded.
- **ACES Filmic**: tone mapping 2, three.js's ACESFilmicToneMapping (its
  exposure over 0.6, its two matrices and RRT and ODT fit).
- Refused with the reason, changing nothing: a texture's flags past 255;
  an Ultra HDR image read as sRGB, nearest or flipped, its images outside
  its file, its metadata not numbers, a gamma of 0 or less, an HDR capacity
  max not over its min; half floats asked of anything else; a draw's or
  light's map naming an Ultra HDR image's light; a map a material does
  not take, or asked of a coloured mesh; a normal scale, occlusion
  intensity or uv row that is not a number; an environment's kind past 1,
  a plain cube of a scene, one not a power of two from 16 to 1024, an
  environment of a texture that is not there, or with a sigma, near, far,
  position, clear colour, lights or draws; a scene lit by a plain cube; a
  background not there, a plain cube blurred, flags past 1, a blurriness
  outside 0 to 1, or flags and blur with no background; tone mapping 3.
- `tests/test_batch`: the quad with each map, each held to the quad
  without it or to what the map says (a normal map along u, along v, along
  v with the scale's y -1, each lit along its axis as the plain quad lit
  face on; roughness and metalness maps as their factors; an occlusion map
  of a half halving a Lambert's ambient light; an emissive map's colour);
  a texture read flipped; ACES Filmic on the CPU (to 2/255); an Ultra HDR
  image of two PNGs whose cube is three.js's light at every texel (1e-5),
  its PMREM in half floats (0.15%); the faces of an equirectangular image
  where equirectUv puts them; backgrounds of a cube and a PMREM blurred,
  tone mapped or not; the refusals. With AE3D_BATCH_SIZE a page's batches
  are drawn at its view's size.
- `gl/module.ae` is not touched; no motion code was changed.
