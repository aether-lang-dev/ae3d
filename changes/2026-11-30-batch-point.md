### Point lights with cube shadows, the Phong, and alpha maps in a batch (`ae3d.batch` version 4)

- **Point lights** (kind 5, two at most): three.js's getPointLightInfo, its
  colour times its intensity falling off by its distance and decay, lit as
  every other direct light by each material's model.
- **Their shadows**: a point light that casts one has its cube's six faces
  drawn, each by a 90 degree camera at the light (its near and far in the
  light's last words but one), into its square of one data canvas three
  faces across and two down (a pixel outside its face dropped, so a
  triangle that spans faces lands in each), and the lit pair reads it as
  three.js's getPointShadow does for PCFShadowMap: five compares on a
  Vogel disk about the direction, `radius` texels of a face across, turned
  per pixel, each between the four texels about it. At a face's edge it
  reads that face's last texels where a GPU's seamless cube filtering
  would read the next face's. Its faces are at most 1365 a side.
- **Material 6, three.js's MeshPhongMaterial**: the Lambert's diffuse and
  ambient, with RE_Direct_BlinnPhong's specular on each direct light
  (Schlick's Fresnel of its specular colour, G 1/4, D_BlinnPhong of its
  shininess, kept at least 1e-4 as three.js keeps it). Its shininess rides
  in the roughness's word and its specular in three new draw words.
- **Alpha maps and alpha tests**: a draw's alpha map (its green read, its
  own uv matrix, three.js's alphaMapTransform) and alpha test (a pixel
  whose alpha is under it dropped) on the standard, Lambert, Phong and
  basic materials, and in every shadow map's pass, as three.js's depth and
  distance materials take them (the map's alpha too).
- **A texture magnified to its nearest texel** (flag 4, three.js's
  magFilter NearestFilter).
- **Back faces lit as three.js lights them**: a back-sided lit draw's
  normals (and normal bias) turned round, three.js's FLIP_SIDED; a
  double-sided one drawn as its back faces turned round, then its front,
  which is what three.js's faceDirection (from gl_FrontFacing, which ae3d's
  pairs do not read) makes of an opaque surface. Before, a box seen from
  inside, or a double-sided surface seen from behind, took no direct light.
- **`gpu.params_write` and `params_size` in one pass** over a shader's
  captures. Each uniform's offset was found afresh (params_offset: a pass
  over the uniforms before it, with a pass over the captures for each), so
  writing a pair of 75 uniforms cost about 5 ms a draw on an x86_64 Ubuntu
  VM (Ryzen); a batch queues every draw's uniforms each frame, and its five
  draws took 27 ms, now 1 ms. Same bytes, every suite unchanged.
- A draw is 46 words (specular, alpha map and its uv matrix, alpha test).
- `tests/test_batch`: a cube's shadow on a floor from a point light, seen
  through three of its cube's faces (its -z, x and y), each floor point to
  3/255 of three.js's point light worked out on the CPU, lit or in the
  shadow; the floor as Phong, its highlight to the same, and seen from
  behind as a back-sided and as a double-sided material (both failing
  before back faces were turned round); the cube cut away
  by its alpha map, taking its shadow with it; a quad's alpha map dropping
  half of it and its nearest-magnified map reading a texel's colour
  exactly; and the refusals each new word can earn.
- No motion code was changed.
