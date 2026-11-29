### Textures in a batch, the basic material, and GIF (`ae3d.batch` version 3)

- **Version 3 of the batch layout.** After the lights, a textures section:
  each an id, an image file's bytes (PNG, JPEG, GIF, TGA or BMP) and a flag
  for sRGB colours, decoded by `ae3d.picture` before the batch changes
  anything (one that will not decode, or is over 8192 a side, refuses the
  batch whole), uploaded as three.js uploads an image (mipmapped, linear,
  repeating; an sRGB one decoded to linear by the sampler); then the ids of
  textures freed. Each draw is 35 words: a map's id and its uv matrix's
  first two rows (three.js's uvTransform) follow the material's values. A
  version 2 batch is refused, as is a map on the normal material, a map on
  a mesh whose colours take its uv, and a map naming a texture that is not
  there.
- **`ae3d.batchmaterials`' third pair: three.js's MeshBasicMaterial**, its
  colour times its map times the mesh's vertex colours, unlit, then
  three.js's sRGB output; the standard material takes a colour map too.
  A draw with no map has one white texel bound, so no sampler is left
  unbound.
- **`gl.renderer_picture_texture_new`**: a picture as a canvas draw's
  texture, mipmapped, sRGB or not.
- **`ae3d.picture` decodes GIF**: stb_image 2.30's loader, the first frame,
  followed step for step (its recursive LZW walk a loop), held to stb's
  RGBA hashes for six new fixtures (global and local colour tables,
  interlaced, transparent, a partial frame over its background, past 4096
  codes; `tests/fixtures/images/mkgif.py` made them). A GIF's canvas is held
  to 2^26 pixels.
- `tests/test_batch` sends PNGs `ae3d.png` writes and reads each half of a
  two-colour map through the basic material and a uv matrix, to 2/255 of
  the sRGB texel through the material's colour (they came out within 1),
  and holds the refusals; its earlier checks are on version 3 now.
  - No motion code was changed.
