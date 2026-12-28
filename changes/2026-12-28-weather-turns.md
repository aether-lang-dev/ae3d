### Weather that changes while a scene runs (#1933)

- `weather_turn(w, kind, intensity, seconds)` goes from the weather there is to
  another: clouds, overcast, fog, sun and rain ease between them, drops come and
  go one by one with none of the others moved, and rain has stopped before it
  snows. A minute from clear to hard rain and back changes the sun by 0.04 % a
  frame at the most.
- `weather_set` moves no drop that falls already: the intensity may be set every
  frame. Under a quarter of its intensity a weather fades, to nothing at 0.
- The target may move every frame: a turn goes on from the pace things have, no
  drop is scattered again and nothing is allocated.
- The sky's light is captured again when the sky has moved by a 256th and once
  it has stopped, not in every frame that moves it a little: with clouds that was
  a march of up to 3 ms in each frame of a turn.
- A new kind, `OVERCAST`: a sky that clouds over with nothing falling.
- The ground fills with the rain and dries after it at its own pace in a turn
  (`weather_set_ground`, `weather_ground_film`).
- `weather_set_look(w, false)` keeps only what falls and leaves the sky, the
  sun, the fog and the ground to the program. `weather_presence` is how much
  weather there is.
- The clouds keep their history while their cover changes slowly, so a sky that
  clouds over is as smooth as one that stands.

### Seven repairs to the picture

- **The wet road follows the rain** (#1918). `engine.set_wetness` is the share
  of a level surface under water, and the weather sets it by how much rain
  falls: 25 mm an hour at full intensity, a road's texture full from 17
  (Gallaway, 1979). `weather.rain_rate(w)`, `weather.film(rate)`. It was squared
  on the way, so half a film showed as a quarter.
- **No blocks of light round a glint** (#1914). A single pixel far over the rest
  no longer passes the bloom's first level whole, and one that is no number is
  left out.
- **Dirt on a lens is out of focus as its water is** (#1920, `lens.set_focus`).
- **Baked and traced occlusion are not both taken** (#1908): of the two the
  darker counts.
- **A blended card is no sheet in a mirror's rays** (#1922).
- **A layered ground takes a detail** (#1921, `material_set_detail`): its first
  layer's own picture again.
- **A surface hook has its occlusion** (#1912, `HookSurface.occlusion`): what
  the sky's light on it is scaled by. **A program's own surface hook must set
  the field**: `occlusion: s.occlusion` leaves it as it is, and its SPIR-V is
  made again.
