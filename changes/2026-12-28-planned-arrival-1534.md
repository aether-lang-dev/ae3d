### A run onto a turned slot is one move, planned from its start (#1534)

- **mover, arrive.** A point, a facing and a pace. The figure sets off toward
  where its curve begins, curves on the run, brakes as it turns and stands on
  the point facing that way at a footfall. Asked every step; it ends when it is
  not asked, and says so when no plan fits.
  Its way is the one the plan still agrees on once it goes along it, so its
  heading does not go back and forth from frame to frame.
- **character.use, run.** Slots turned from about 10 degrees (what an enter makes up)
  to 90 from the run are come to so. It ran at the slot, stopped, and turned where
  it stood: 0.52 s for 53 degrees, about 1 s for a quarter turn. On a short run it
  goes slower for the one move, down to 2.06 m/s (Hreljac 1993, the speed people
  change between a walk and a run at). Slots turned further go as they did.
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
- **ikrig, lock_crossed.** A held foot the body comes over is let go the frame before
  it would be past the hips' middle, read by the hips' own turn where that is
  faster than the figure's. Read by the figure's alone, a foot 15.6 mm from it was
  held a frame more and stood 2.0 mm past (a run of 6 m onto a slot turned a quarter).
- `tests/test_use.ae` runs 3, 5, 6 and 12 m onto spots turned 15 to 90 degrees both
  ways: time, place, facing, toes, crossing, and how far the heading goes back and
  forth from one frame to the next (0.1 degrees at most). The mover's saved state is
  six numbers longer.
