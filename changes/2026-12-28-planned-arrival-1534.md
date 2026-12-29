### A run onto a turned slot is one move, planned from its start (#1534)

- **mover, arrive.** A point, a facing and a pace. The figure sets off toward
  where its curve begins, curves on the run, brakes as it turns and stands on
  the point facing that way at a footfall. Asked every step; it ends when it is
  not asked, and says so when no plan fits.
- **character.use, run.** Slots turned 20 to 90 degrees from the run are come to
  so. It ran at the slot, stopped, and turned where it stood: 0.52 s for 53
  degrees, about 1 s for a quarter turn. Shorter runs than about 3 m and
  slots turned further go as they did.
- Measured (`tests/test_use.ae`): 6 m onto a slot turned 60 to 90 degrees is
  0.30 s longer than straight on, the mean of six (0.64 before; 1.15 at the worst,
  now 0.45). On the point within 0.4 mm, no toe skating over 2.1 mm, no foot past
  the hips' middle. Both sides are alike; the right took up to 0.9 s longer.
- **character.use, enter.** A figure at rest facing its slot, both feet where its
  stand has them, goes on at once. It waited 0.05 s for a squaring step that it
  did not need. A 6 m run onto a kneel turned a quarter is working in 3.98 s
  (4.00; mirrored 3.98, 4.30 before; the slot facing as the run set off, 3.98, 4.42
  before).
- **ikrig, slip step.** A step let go with its foot past the hips' middle goes from
  the middle to its clip's place. It stood on the middle until its step had
  carried it over.
- `tests/test_use.ae` runs 6 m and 12 m onto spots turned 45 to 90 degrees both
  ways: time, place, facing, toes and crossing. The mover's saved state is five
  numbers longer.
