### A downshift's blip: held for a driver's time, heard over the step (#1560)

- `Drivetrain.blip_time` (s, 0 by default): a change down with `rev_match`
  keeps blipping at least that long while the drive is cut or the clutch
  takes up, as a driver's heel and toe does, not only until the revs
  arrive (the ECU's 54 to 62 ms on the reference car). With 0.1 s and a
  0.19 s cut the reference car blips 97.5 ms (read at step ends) and
  flares to 12,017 rpm, under its 13,800 limit. The reference specs keep 0:
  a longer blip on an ECU box flares the revs for no reason.
- `vehicle.heard_load(v)`: the load the engine's sound hears, the mean
  over the last step's sub-steps of the throttle the engine is on (off
  while a change cuts the drive, but for a blip). `ae3d.car`'s
  `sound_step` reads it in place of `engine_throttle` at the step's end.
  A blip of 53 to 54 ms at 1000 steps a second was heard as 50 ms at 240
  and 120 (read at the end); now 53.1 and 52.1, within a sub-step.
- The blip's time left is saved: `STATE_FLOATS` is 77 (was 76).
- tests/test_vehicle.ae: the heard blip within a sub-step of its length
  at 240 and 120 steps a second against 1000, and `blip_time` holding the
  blip through the cut, under the limiter.
