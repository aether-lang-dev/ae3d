### Exporter: a material's specular on ae3d's scale (#1565)

- `ae3d_export.py` (v6) writes `Ks` from the Principled BSDF instead of a fixed 0.5. lit takes a dielectric's reflectance at normal incidence as 0.04 times the material's specular, so Blender's 0.5 drew every exported dielectric at 0.02. Paddock measured rubber at 0.38 of the same material made in code, and its tyres read flat black.
- Blender 4 on: ((n - 1) / (n + 1))^2 / 0.04 from the IOR, times twice Specular IOR Level, tinted by Specular Tint. Before Blender 4: twice Specular. Blender's defaults (IOR 1.5, level 0.5, white) give 1.
- All 254 exported .mtl files in the repository are re-exported with Blender 5.2; every one was at the defaults and now reads `Ks 1`. Only the .mtl files changed. The objects, images and occlusion Blender 5.2 would rewrite are kept as committed.
- tests/test_assets: the exported Spinner's specular equals a material made in code's. On the old .mtl it fails.
- street_drive at 120 frames, before and after: mean brightness 19.75 to 20.21 of 255; 1% of pixels change by more than 4, at most 26, on the reflections of dielectric surfaces.
