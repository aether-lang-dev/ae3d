### Cars that touch press on each other as hard as they are stiff

- **#1715.** A car with a crush structure took a touch at the structure's whole
  crush force from 2 m/s, and below it where the step was short, and lost wheels
  at 2.3 to 3 m/s. A contact now peaks at min(F, v sqrt(k mu)).
  `crumple.set_stiffness(c, newtons_per_metre)` gives k, the structure's
  stiffness before it crushes, apart from the yield speed. Given none, F is
  still reached at the yield speed.
- Both cars take one force, the weaker of the two structures' at the point
  struck, each at the crush this contact leaves it with, whichever is told first.
- Two 505 kg cars at 153 kN and 980,665 N/m, nose to tail: their links take
  1.3 kN at 2.3 m/s (7.2 with no stiffness given) and 2.5 kN at 5 m/s. Into a
  wall at 50 m/s all four wheels still come off.
- A rigid stop given a stiffness (`car.set_stop_stiffness`) now peaks at
  v sqrt(k mu) too. Its pulse was a whole bounce's for an impulse that only
  stops the closing, so its peak read half of that.
