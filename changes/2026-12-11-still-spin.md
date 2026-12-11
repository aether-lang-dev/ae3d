### Motion blur: a model's spin can be left out of its motion vectors (#1417)

- A wheel at racing speed turns more than half its spokes' spacing in a frame. Its motion vector is then the chord the short way round, so the blur streaked the tyre out over the wings while the spokes stayed sharp.
- `core.model_set_still_spin(m, axis)`: the spin about `axis` (the model's own frame, through its origin) is left out of the motion vectors. The relative motion between frames is split into a twist and a swing; last frame's matrix takes the twist forward, so travel and steer still blur. The game draws its rim spin-blurred, as racing games do.
- `car.set_wheel_still_spin(c, on)` does it for a car's wheels about their axles. Off by default.
- `test_motion_blur`: a cube spinning 2.5 rad a frame in place blurs 3250 pixels. With its spin left out, the frame equals the blur-off frame byte for byte. Moving, it blurs by its travel alone (1089 pixels, against 3445 with the spin).
