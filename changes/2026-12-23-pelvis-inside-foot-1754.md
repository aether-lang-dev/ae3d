### The pelvis stays inside the foot it stands on (Part of #1754)

- **What was wrong.** A planted foot is stepped off when the body comes over it
  sideways at 0.1 m/s or more. Slower than that nothing kept the hips from
  swaying past it, and a heel peeled up as its leg reaches carries the ankle
  further across. A walker turning 0.8 rad/s into its stop, its other foot in
  the air, had its standing foot 1.5 mm past the hips' middle.
- **What it does now.** The pelvis is held 2 mm inside the standing ankle as it
  is drawn, by 2 cm at most, coming and going at 0.15 m/s at most. Not where
  the clip's own foot is across. `feet_state_write` carries the shift, so a
  saved or sent state is three floats longer.
- **Measured.** `tests/test_turning_stops` passes again: 0.09 mm short of the
  middle at worst in that case.
