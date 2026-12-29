### A run onto a turned slot is one move, planned from its start (#1534)

- **mover, arrive.** A point, a facing and a pace. The figure sets off toward
  where its curve begins, curves on the run, brakes as it turns and stands on
  the point facing that way at a footfall. Asked every step; it ends when it is
  not asked, and says so when no plan fits.
- **character.use, run.** Slots turned 20 to 90 degrees from the run are come to
  so. It ran at the slot, stopped, and turned where it stood: 0.52 s for 53
  degrees, about 1 s for a quarter turn. Shorter runs than about 3 m and
  slots turned further go as they did.
- Worked out over six phases of the stride, not run yet: 6 m onto a slot turned
  90 degrees in 2.95 to 3.23 s, against 2.69 straight on and 3.69 with the turn
  made standing; on the point within 1 mm, and at rest within 0.05 s of the
  footfall its feet are brought to.
- `tests/test_use.ae` runs 6 m and 12 m onto spots turned 45 to 90 degrees both
  ways: time, place, facing, toes and crossing. The mover's saved state is five
  numbers longer.
