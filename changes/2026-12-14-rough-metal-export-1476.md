### A roughness image in Blender reaches the engine (#1476)

- `tools/blender/ae3d_export.py` (v4) packs a Principled BSDF's linked Roughness and Metallic images as glTF's metallicRoughnessTexture (G roughness, B metallic, R and A 1) into `<material>_rough_metal.png`, writes it as `rough_metal_map`, and writes the factor it stands in for as 1. Before, only the scalar `Pr` was written, so Paddock's paint lost its roughness noise and its highlights read polished.
- The .mtl loader reads `rough_metal_map` as the material's roughness map (`material_set_roughness_path`); `tests/test_loader` holds it.
- Paddock's repro (a plate with an image-fed roughness, Blender 5.2.1): the .mtl carries `rough_metal_map paint_rough_metal.png` and `Pr 1.000000`, and the packed picture's G runs 71 to 82 (mean 76.5), the source image's values exactly.
