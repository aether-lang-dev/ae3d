# Tyre duty

`duty_class_a.csv` is one lap of what each tyre of a racing car carries,
sampled at 20 Hz (0.05 s a row). The car is a game's open-wheeler on
ae3d's vehicle model (ae3d a44a8391), lapping a synthetic 3.0 km circuit
on an ISO 8608 class A surface in 71.6 s. Paddock recorded it for #1303.
It holds no real car, track or driver.

The columns are the speed (m/s), then for each tyre (fl, fr, rl, rr) its
load `fz`, its forces `fx` and `fy` (N), its slip angle `alpha` (rad) and
the contact's slide speed `slide` (m/s), as `vehicle.WheelReading` gives
them. The slip power is `|F| slide`.

`tests/test_tyre_heat.ae` loops it to heat a racing tyre's two nodes.
