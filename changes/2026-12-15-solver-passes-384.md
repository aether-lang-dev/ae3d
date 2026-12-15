### Physics: a figure under the car solved as many times as it needs (aephysics#384)

- aephysics is pinned to dff45b8d (#384): per-body solver passes, PhysX's `setSolverIterationCounts`. At one pass, a limp figure under the 1380 kg car was pushed back up at 2.12 m/s from a 3 m drop; at 4 and 4 on its bones, 0.32.
- `physics.rigidbody_set_solver_iterations(rb, position, velocity)` and `physics.ragdoll_set_solver_iterations(r, position, velocity)` set them on a body and on every bone of a figure. 1 and 1 is the default and the old solver bit for bit.
- The people plaza sets 4 and 4 on each figure its car can reach in the time it takes to stop plus the hand-over steps (`near_car`), back to 1 and 1 once out of reach, and 2 and 2 on its wheels, as aephysics recommends. A pass costs about 65 ns a constraint, so only the figures near the car pay.
