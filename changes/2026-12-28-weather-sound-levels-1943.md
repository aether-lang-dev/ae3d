### Thunder without its rain and wind, and rain by mm an hour (#1943)

- **`worldsound.set_levels(ws, rain, wind, thunder)`**: a level for each of the
  three, kept from frame to frame. The volumes were set from the weather every
  frame, so a game with rain of its own could not have the thunder alone.
- **The rain's volume is by mm an hour**: 10 dB for each tenfold (Miller's
  curves, printed in National Grid's TGN(E)322). It was the weather's
  intensity from 0 to 1, which made light rain too quiet: rain at half its
  intensity is now 0.71 and not 0.5, and a storm's, twice a rain's, 1.41.
  **A game that set its rain by ear will hear it louder**, and a storm among
  trees peaks past full scale without `audio.set_limiter`.
- **`worldsound.set_rain_ground`**: what the rain falls on, five of them 3 dB
  apart, from a lawn to all among trees.
- **`worldsound.set_rain_rate` and `worldsound.rain_volume`** are for a game
  that says how much rain falls itself, or plays a rain of its own.
- **Held by** `tests/test_worldsound`, from the mix.
