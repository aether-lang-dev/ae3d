### Lambert, spot and hemisphere lights, shadows, fog, tone mapping and lines in a batch (`ae3d.batch` version 3)

- **Version 3 of the batch layout grows** (it has not been released): the
  header is 48 words, with a tone mapping (none, or three.js's
  NeutralToneMapping and its exposure) and a fog (none, or three.js's
  linear Fog, its colour as the canvas shows it, near and far); a light is
  44 words: its kind (ambient, directional, hemisphere, spot), colour,
  direction, position, ground colour, a spot's distance, decay, cone and
  penumbra cosines and map, and its shadow (intensity, bias, normal bias,
  radius, the map's size and the shadow camera's projection times view).
  Four directional, two spot and one hemisphere light at most, and two
  projection slots: a light that casts a shadow or projects a map takes
  one. A texture may be read without mipmaps (three.js's LinearFilter); a
  mesh may be lines, its indices pairs; a draw's flags say its back side
  only, whether it casts and receives shadows, and whether it is tone
  mapped and fogged. Each is refused where it does not fit: a shadow from
  an ambient or hemisphere light, a map on a light that is not a spot, a
  spot's map that is not there, a shadow map over 4096 a side, lines drawn
  by a lit material or casting a shadow, both sides and the back side only.
- **`ae3d.batchmaterials`' lit pair**: three.js's MeshStandardMaterial and
  MeshLambertMaterial in one pair, under ambient and hemisphere light
  (getHemisphereLightIrradiance), four directional and two spot lights
  (getSpotLightInfo: smoothstep between the cone and penumbra cosines,
  getDistanceAttenuation), a spot's map projected as three.js projects it,
  and PCF shadows as three.js's PCFShadowMap takes them (five compares on a
  Vogel disk turned by interleaved gradient noise, each a linear
  sampler2DShadow's four compares, here weighted bilinearly in the shader);
  the shadow maps' depths packed into RGBA bytes as three.js's
  packDepthToRGBA packs them. Then the output step, for the basic material
  too: NeutralToneMapping, sRGB, the fog. The basic pair draws
  LineBasicMaterial's lines.
- **`gl`**: `renderer_canvas_new_data` (a canvas whose colour is plain
  RGBA8, read back as written), `renderer_canvas_texture` (a canvas's
  colour for another canvas's draws) and `renderer_canvas_draw_shape` (the
  last draw's front faces culled, or its indices drawn as lines);
  `renderer_picture_texture_new` takes whether to mipmap.
  `offscreen.target_create_data` is the target such a canvas draws into.
- `tests/test_batch`: the Lambert material's faces under all four kinds of
  light, then tone mapped and fogged, each face's centre to 3/255 of
  three.js's model worked out on the CPU; a cube's shadow on a floor behind
  it from a directional light's 512 and 256 maps, 62 points in the shadow
  and 1260 lit, as a ray cast on the CPU puts them (the shadow's edge left
  out); a square's outline drawn as lines; the new refusals.
- No motion code was changed.
