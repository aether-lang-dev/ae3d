### Grass: a lean over the field, for mown stripes and laid patches (#1420)

- Each clump leaned its own random way, so a game could not ask for a mown verge's stripes, a wind-flattened patch or a trodden path.
- `grass_field_set_lean(f, ways, kept, w, h)` takes a grid, as the density does. Per texel: a way in the ground plane, and the share of the clumps' own way and lean kept (1 as grown, 0 every blade laid). `grass_field_lean_line` lays a pass of a given width. `grass_field_clear_lean` lifts the lean, and `grass_field_lean_at` reads it back.
- On the device (ae3d.vkgrass), a word a texel goes after the map in the same buffer: way, kept, and how far over. The placement reads it nearest, so a stripe's edge is sharp. A field with no lean is placed exactly as before.
- `test_grass`: under a low sun behind the eye, the half laid away is 207 of mean light and the half laid toward the eye 139, against 179.6 and 179.4 as grown.
