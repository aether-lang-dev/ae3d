### A run onto a slot lands on it from any distance; aephysics 95d0c37

- **#1625.** `character.use` plans a run's stop at a footfall that lands it on the slot (`mover.stop_lands`), checked each frame while the run is more than ARRIVED (0.3 m) off. A run whose last such footfall fell just short came within 0.3 m unplanned. It was asked nothing more and braked at its gait's own rate, past the slot. Such a run is now stopped there, planned to rest on the point (`mover.stop_to`).

  | sideways run onto a slot | main | branch |
  |---|---|---|
  | ae3d's figure, 1.20 to 2.60 m every 0.05 | 13 of 29 distances went past, by 0.14 to 0.24 m, in bands a stride apart | none; at most 0.04 cm off |
  | Paddock's MakeHuman crew, 1.67 m | 2.03 s, 0.206 m past | 1.75 s, 0.08 mm |

  test_use runs 12 of those distances (1.25 to 2.35 m every 0.1); 7 of them went past on main.
- **aephysics 2f2b348 to 95d0c37** (#437): per-side joint inverse mass and inertia scales (PhysX setInvMassScale0/1). Snapshot 39 to 40; defaults bit for bit.
