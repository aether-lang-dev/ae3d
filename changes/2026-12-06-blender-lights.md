### A Blender set arrives lit: emission and lights in physical units (#1233)

- The Blender exporter writes a material's Emission Color times Strength as `Ke` (and its image as `map_Ke`), as
  Blender's OBJ exporter does; the engine reads it at 683 lm/W into the material's emissive. The street's lamp
  heads and the car's lamps now glow from their Blender materials.
- Light objects go into the manifest's `lights` in candela (point, spot, area as spots: a strip is a row of up to
  eight) or lux (sun), converted as Blender's glTF exporter converts. `assets.manifest_load_lights` makes them.
- The glTF loader reads `KHR_lights_punctual` (`gltf.light_count`, `gltf.light`).
- `core.light_point_photometric`, `light_spot_photometric`, `light_directional_photometric`: lamps in physical
  units, inverse-square from a 1 cm source, reaching to 0.1 lux (`photometric_reach`). Scene files keep the flag.
- Tested by `tests/test_blender_lights.ae` against `tests/fixtures/lights.blend`'s export, and `tests/test_gltf.ae`.
