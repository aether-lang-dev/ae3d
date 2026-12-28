### The wet road's reflection keeps to what holds water (#1453, #1376)

- `engine.set_ssr` mirrored the scene in everything level with the road:
  grass, gravel and soil as sharply as asphalt. It now takes each surface's
  porosity (`core.model_set_porosity`): a porous one mirrors nothing, a
  half porous one half as much, a sealed one (the default) as before. The
  foot of a wall or a kerb's face no longer mirrors either.
- Set the porosity on the ground beside your road (1 for grass, soil and
  gravel); the wetness already reads it.
- The pass skips what mirrors nothing, so a frame with much ground beside
  its road pays less.
- An opaque surface is written to the frame and no longer blended over it
  with an alpha of one, on both backends.
