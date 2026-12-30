### How rough the water on a wet surface is

- **`core.material_set_wet_roughness(m, roughness)`** (`model_set_wet_roughness`)
  states it. Rain took every sealed surface to a roughness of 0.05, a mirror
  whatever stirs the water, and a game had no way to say that rain churns a deep
  puddle. A surface under water all over is now drawn as rough as stated. With
  nothing stated the picture is the same to the byte. It can be set every
  frame: one number in the block a draw writes anyway. Scene files and far
  impostors keep it.
- **`core.water_roughness(still, wind)`**: the roughness of open water under a
  wind, by the slopes Cox and Munk measured (1954). Nothing without a wind.
- The rain's rings add themselves to what is stated: see "Rain on the surfaces"
  in `docs/rendering.md` for which of the two a game says.
