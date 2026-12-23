### A planted foot swivels up to the step beside it, not onto it (Part of #1753)

- **What was wrong.** A foot turning on its ball at the foot of the plaza's
  steps swept its toe 3 mm over the 0.30 m tread. The tread was read as ground
  the foot could stand on, so the foot stood on it a frame later, its calf at
  80 rad/s, and the other foot went on to the 0.45 m tread after it.
- **What it does now.** The swivel stops where it would take the heel or the
  toe over a face: ground higher than a slope the foot can stand on would bring
  it to, or a wall. The rest of the turn is the foot's next step.
- **Tried first:** pushing the foot back off the face. It slid a planted toe
  along the ground, 31 mm for one walker in 96 layouts of the car plaza.
- **Measured.** 102 turns on the spot beside a 0.3 m step, over six turns and
  17 distances: 20 had a joint over 40 rad/s before, 69 at the worst; now 3 do,
  46 at the worst. `tests/test_turn_spot` holds three of the turns it mends.
