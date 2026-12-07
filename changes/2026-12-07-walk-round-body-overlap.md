### Walkers leave a body lying the shallowest way (`ae3d.character`, part of #1234)

- **Within reach of a body lying, the way out wins**: every way that met
  the body at once used to cost the same, and the turn's cost then sent
  the walker straight on through it. A way that meets a body now also
  costs how deep it keeps in it over the next second, so the walker
  leaves an overlap sideways, as RVO resolves one.
- **A body about to be met is turned for at once**: within half a second
  of a body lying, the way chosen is taken without easing (`DETOUR_NOW`).
  The ways are weighed as if taken at once, so with easing the walker
  turned short of the corner and cut into the body.
- **Measured** (`tests/test_walk_round_body.ae`, which now takes the
  walker's approach as knobs: `AE3D_ROUND_ANGLE`, `AE3D_ROUND_SIDE_CM`,
  `AE3D_ROUND_FROM_CM`, `AE3D_ROUND_MOVING`): walking on 60 degrees off as
  a body died 2.5 m ahead, 6 cm into it before and clear now, a new check.
  Straight on from 2.5 m it still goes 15 to 17 cm in, down from 28 to
  31 cm. That case stays open on #1234.
