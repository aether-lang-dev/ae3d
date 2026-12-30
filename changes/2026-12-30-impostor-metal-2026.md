### Impostors are metal by texel, and their means count the maps (#2026)

- **A stand-in holds which of its surfaces are metal**: in the third atlas
  beside the roughness, made where the metallics are 0.1 apart or have a map.
  Painted steel with bare edges far off was half metal all over. At 0.8 MB a
  kind, as for roughness. A model that glows keeps one metallic, the mean: its
  atlas holds the light there.
- **The means count the maps** of roughness and metallic, and the size each
  part is drawn at. A model with a map was drawn with its factors, a metal of 1
  where the map said none.
- **Bake again** every still model's `NAME_far.json` with its pictures
  (`NAME_far.png`, `NAME_far_surface.png`, `NAME_far_matter.png`), with
  `./build/bake_far NAME.glb`: `impostor.VERSION` is 3 and `impostor.load`
  refuses the ones baked before, so the models are drawn as they are until
  then. Models baked as the program runs, `ae3d.hlod`'s too, and the figures'
  impostors (`tools/bake_impostor`) need nothing.
