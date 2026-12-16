### Blender export: maps are written when --out is relative (#1519)

- Blender's `Image.save()` and `save_render()` on a relative path return without an error and write no file. A relative `--out` left every packed map unwritten while its .mtl still named it: Paddock's `--out build/assets/parts` gave 60 "texture load failed" lines in a ten-car race.
- `tools/blender/ae3d_export.py` now makes `--out` absolute before anything is saved. A map that still was not written is reported and left out of the .mtl, not named.
