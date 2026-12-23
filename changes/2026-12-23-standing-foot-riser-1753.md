# A standing foot does not jump onto the step beside it (Part of #1753)

- **What was wrong.** A planted foot turning on its ball at the foot of the
  plaza's steps swept its toe 3 mm over the 0.30 m tread. The tread was read
  as ground the foot could stand on, so the foot stood on it a frame later, its
  calf at 80 rad/s, and the other foot went on to the 0.45 m tread after it.
- **What it does now.** To a foot that stands where it stood last frame, any
  face going up from its ground is a wall: it is moved back off it, its lock
  with it. A foot in the air still steps onto a tread or a kerb as before.
- **Measured.** That walker (car plaza, seed 78, person 0): 85.9 to 20.2 rad/s
  at worst. `tests/test_feet_edges` passes, 101 checks.
