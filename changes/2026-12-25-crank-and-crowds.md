### A change in revs rocks the chassis, and figures share motion files

- Set `drive.crank_axis` in chassis coordinates for a reaction to the
  crank's change in spin, clutch included (#1844). With the car in
  free space the angular impulses balanced to within 0.000006 N m s
  at 60, 120 and 240 Hz. A zero axis keeps the old behaviour.
- A jog and sprint in one glTF file take one read for a figure. Bracket
  a crowd's creation with `character.gaits_batch(g, true)` and
  `character.gaits_batch(g, false)` to reuse that read across statures
  and release the file afterwards (#1845). Two statures went from four
  parses to one, each with its own strides.
- The three steady-gear braking checks now start at the matching gear
  changes by restoring the car and body. This saves 10,800 steps on
  each runner with identical test output on Windows.
