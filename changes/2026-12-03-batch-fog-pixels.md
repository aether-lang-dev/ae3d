### FogExp2 and textures of pixels in a batch (`ae3d.batch` version 10)

- **FogExp2**: the header's fog word takes 2, three.js's FogExp2, its
  density in the near's place (a number at least 0; the far 0). The
  standard, Lambert, Phong and basic materials (and lines and points) mix
  the fog's colour in as three.js's fog_fragment does, after the tone
  mapping and sRGB: 1 - exp(-density^2 depth^2) of it, depth the point's
  distance in front of the eye (`batchmaterials.batch_fog`; a linear Fog
  as before, smoothstep(near, far, depth)). A fog of 3 or more, or a
  density that is not a number or is under 0, is refused.
- **Textures of pixels**: texture flag 512 sends a texture's RGBA bytes as
  they are, `PIXEL_WORDS` (2) before them, its width and height (each 1 to
  `MAX_TEXTURE_SIDE`), the bytes four a pixel (three.js's DataTexture of
  RGBA bytes, and a CanvasTexture's pixels, which a host with no canvas
  draws itself). Its first row is read at v = 1, as an image file's top
  row is (three.js's flipY), and at v = 0 with `TEXTURE_FLIP` (a
  DataTexture's flipY false); it takes sRGB, without mipmaps, nearest and
  the edges' holds as an image file does, and not an Ultra HDR image's,
  half floats' or a cube texture's flag. Nothing is decoded: the bytes are
  copied into a picture of that size.
- Why: three.js's webgl_geometry_terrain on sae: its terrain in a
  FogExp2, its 1024-square texture shaded pixel by pixel on a canvas the
  page draws itself (4 MB of pixels, which a PNG would have to be made of
  in the page's JavaScript first).
- `tests/test_batch`: the Lambert scene in a FogExp2 of 0.9 held to
  three.js's Lambert model and fog at each face; the basic material's map
  in a FogExp2 of 1.2, each face the texel mixed by its depth; a PNG's
  texels sent as pixels drawing the PNG's picture to the byte; a two-texel
  column of pixels, its first row read at v = 1 and, flipped, at v = 0
  (as flip_batch's PNG); refusals (fog 3, a density of -0.5 and NaN,
  pixels in too few bytes, 0 wide, past the widest, with a cube's or an
  Ultra HDR image's flag, a texture flag past the last), each changing
  nothing.
- No motion code was changed.
