### Exposure compensation is added to the meter's result (#2079)

- With eye adaptation on, `engine.set_exposure(e, stops)` did nothing once a
  pale sky was in the frame: the budget of near-white was held at the exposure
  with the compensation in it, and answered each stop asked for with a stop
  down. It is a camera's compensation now: the frame is drawn that many stops
  over what its meter settles at, whatever is in it.
- The meter reads the light without it: `exposure.adaptation_metered`, and
  `renderer_set_meter_exposure` on both backends. A program that drives
  `exposure.adaptation_step` itself hands it a measure taken at that exposure.
- A scene with a compensation and the adaptation on is drawn brighter where its
  white used to swallow it. One without is drawn as before.
- `tests/test_exposure` holds it by numbers under a covered sky, and drawn on
  both backends.
