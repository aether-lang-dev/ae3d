### Displacement maps, an orthographic lens, three point lights and anisotropy in a batch (`ae3d.batch` version 12)

- **Draws grow to 110 words**: `DISPLACE_WORDS` (9) at `DRAW_DISPLACE`
  (101), a draw's displacement map (a texture's id, 0 none), its uv
  matrix's two rows (three.js's displacementMapTransform), its scale and
  bias (displacementScale, displacementBias).
- **A displacement map** is the standard, Lambert and Phong materials'.
  `batchmaterials.batch_displaced` does what three.js's
  displacementmap_vertex does: the vertex moved along its unit normal by
  the map's red at level 0 (a vertex shader's texture2D) times the scale
  plus the bias, in the object's space before its instance's matrix; the
  normal is left as it is. The shadow maps' pass (`depth_vertex`) moves it
  too, as three.js's depth and distance materials do.
- **Unit 0**: OpenGL gives each shader of a pair its textures' units in the
  order it reads them, from 0, and a sampler of one name is one uniform
  across the program; the lit and depth pixel shaders name the
  displacement map first (`batch_unit_zero`, a read worth 0), so that it
  is the pair's first texture in both, and `ae3d.batch` binds it there.
  `ae3d.gl` is unchanged.
- **An orthographic projection** (its last row (0, 0, 0, 1)): the lit
  materials' view direction is (0, 0, 1) at every pixel, as three.js's
  geometryViewDir is for an OrthographicCamera (isOrthographic), and a
  Lambert's or Phong's own envMap is read along the eye's own direction, as
  envmap_fragment's cameraToFrag is. A perspective projection draws as
  before.
- **Three point lights** (`MAX_POINT` 3, two before), the lit pixel
  shader's `pp2`, `pc2`, `pa2`.
- **A texture's anisotropy** in its flags' bits 16 to 20 (three.js's
  texture.anisotropy, 0 or 1 none, at most 16): a mipmapped, not
  nearest-magnified 2D texture gets TEXTURE_MAX_ANISOTROPY of it, capped at
  the context's most (asked once a batch; a context without the extension
  draws it as 1), as WebGLTextures sets it. `ae3d.gl` is unchanged.
- Refused: an anisotropy over 16, a displacement map on the normal, basic or sky material, one on
  a mesh whose uv carries its colours, one that is not there, a uv matrix,
  scale or bias that is not a number, a fourth point light.
- Why: three.js's webgl_materials_displacementmap (the ninja head: a
  MeshStandardMaterial with a normal map, an ambient occlusion map, a
  displacement map and a cube envMap, seen by an OrthographicCamera, under
  three point lights); and webgl_geometries (its uv grid's anisotropy 16).
- `tests/test_batch` (`v12_checks`): a quad displaced by a solid map and by
  each texel of a two-texel map through its uv rows, by the Lambert,
  standard and Phong materials, sideways and toward the eye, drawn pixel
  for pixel as the same quad moved there by its world matrix, its shadow
  on a floor included; the quad seen through an orthographic lens lit the
  same at its centre and off it, three.js's value for n = v = l; three
  point lights each held to Lambert's irradiance; slanted stripes at
  anisotropy 16 drawn otherwise than at 1, 0 as 1; and the refusals.
- No motion code was changed.
