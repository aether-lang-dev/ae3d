### A run onto a slot lands on it from any distance; aephysics 2c7e861

- **#1625.** `character.use` plans a run's stop at a footfall that lands it on the slot (`mover.stop_lands`), checked each frame while the run is more than ARRIVED (0.3 m) off. A run whose last such footfall fell just short came within 0.3 m unplanned. It was asked nothing more and braked at its gait's own rate, past the slot. Such a run is now stopped there, planned to rest on the point (`mover.stop_to`).

  | sideways run onto a slot | main | branch |
  |---|---|---|
  | ae3d's figure, 1.20 to 2.60 m every 0.05 | 13 of 29 distances went past, by 0.14 to 0.24 m, in bands a stride apart | none; at most 0.04 cm off |
  | Paddock's MakeHuman crew, 1.67 m | 2.03 s, 0.206 m past | 1.75 s, 0.08 mm |

  test_use runs 12 of those distances (1.25 to 2.35 m every 0.1); 7 of them went past on main.
- Walks are left as they were. A walk within ARRIVED eases onto its point on its own, and stopped there it turned a joint 14.6 m/s and stepped 78 mm after arriving (test_go_to). Only runs get the planned stop.
- **aephysics 2f2b348 to 2c7e861.**
  - #437: per-side joint inverse mass and inertia scales (PhysX setInvMassScale0/1).
  - #439: joints that break by force or torque.

  Snapshot 39 to 41. Defaults are bit for bit.
