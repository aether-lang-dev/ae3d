### three.js's MeshPhysicalMaterial in a batch: clearcoat, sheen, specular (`ae3d.batch` version 13)

- **Draws grow to 166 words**: `PHYSICAL_WORDS` (56) at `DRAW_PHYSICAL`
  (110), all 0 for any material but `MATERIAL_PHYSICAL` (7): four slots
  (`SLOT_WORDS` 7: a texture's id and its uv matrix's two rows), the
  clearcoat (clearcoat, clearcoatRoughness, the slots of its map, its
  roughness map and its normal map, clearcoatNormalScale), the sheen
  (sheenColor times sheen, sheenRoughness, its colour and roughness maps'
  slots), the specular (ior, specularIntensity, specularColor, its
  intensity and colour maps' slots) and the transmission (transmission, its
  map's slot, thickness, its map's slot, attenuationDistance,
  attenuationColor), the last refused unless 0 (no transmission pass yet).
- **The physical pixel shader** (`batchmaterials.physical_pixel`, drawn with
  the lit vertex shader): the standard's maps, lights, shadows, environment,
  occlusion and output step under the same uniforms (the batch's lights set
  on both), no spot light's projected map, and the four slots: sixteen
  samplers, the most an OpenGL context must have. As three.js's
  lights_physical_fragment, lights_physical_pars_fragment,
  lights_fragment_maps, aomap_fragment and meshphysical.glsl.js's main do it:
  the specular colour min(((ior - 1) / (ior + 1))^2 times specularColor, 1)
  times specularIntensity, F90 the intensity mixed to 1 by the metalness
  (`batch_fresnel90`, `batch_physical_direct`); the clearcoat's normal the
  unperturbed normal or its normal map in getTangentFrame's frame of its own
  uv, its roughness at least 0.045 plus the geometry's, its GGX on each
  light (`batch_clearcoat_direct`: F0 0.04, F90 1), its radiance (the
  ambient and hemisphere's and the environment's along its bent
  reflection) times EnvironmentBRDF, occluded by computeSpecularOcclusion,
  and the outgoing light times 1 less the clearcoat times its Fresnel plus
  the clearcoat's light times the clearcoat; the sheen's D_Charlie times
  V_Neubelt on each light (`batch_sheen_brdf`) and IBLSheenBRDF on the
  irradiance (`batch_sheen_albedo`), the light below scaled by 1 less the
  sheen colour's largest times the albedo.
- **A cube of pixels**: a texture's flags 256 and 512 (with 32, half
  floats; with 1, sRGB bytes; with 2, read without mipmaps), its faces'
  side twice in `PIXEL_WORDS`, then six faces of RGBA, as three.js's
  HDRCubeTextureLoader's CubeTexture of DataTextures; laid out as a cube
  texture of image files is. A cube texture with flag 2 (three.js's
  LinearFilter, generateMipmaps false) has a plain cube of its first level
  alone.
- Refused: a physical word on another material; a slot's texture not
  there, an Ultra HDR image's or a cube; a map naming a slot past the
  fourth or one with no texture; a clearcoat, its roughness, the sheen's
  roughness or the specular intensity outside 0 to 1, a colour under 0, an
  ior outside 1 to 2.333; a transmission word not 0; half floats in
  anything but an Ultra HDR image or a cube of pixels; a cube of pixels
  whose faces are not square or whose bytes are not six faces'.
- Why: three.js's webgl_materials_physical_clearcoat (four spheres in
  MeshPhysicalMaterials with a clearcoat, its normal maps, in the pisaHDR
  cube, HDRCubeTextureLoader's) and its glTF examples' KHR_materials_sheen
  and KHR_materials_specular.
- `tests/test_batch` (`v13_checks`): the physical material with no layer of
  its own drawn as the standard, pixel for pixel; a quad's pixel held to
  meshphysical.glsl.js's maths worked out on the CPU from the same DFG table
  for a clearcoat (two roughnesses), a sheen (two), an ior with a specular
  colour and intensity, a clearcoat map in slot 2 (its red 1 and 0), a
  sheen colour map and a specular intensity map sharing slot 3, and a
  clearcoat normal map on a turned quad; the refusals; and cubes of pixels,
  bytes and half floats, with and without mipmaps, making the plain cube
  their faces as image files make.
- No motion code was changed; `ae3d.gl` is unchanged.
