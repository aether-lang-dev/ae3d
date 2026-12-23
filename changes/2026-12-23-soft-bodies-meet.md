### Soft solids that meet each other (`ae3d.softbody`)

- **`def.meets`**: a unit pushes the ones beside it and carries the ones on top.
  In `tests/test_softbody` a 600 kg body at 10 m/s drives one unit into the next
  and moves that by 1.01 m; without it the first slides 1.3 m, into the second.
- **`def.meets_itself`**: one with a slot or arms folds onto itself. The arms of
  a C under 200 kg come to rest on each other; without it one goes 0.2 m into the
  other.
- **Sets of one `def.rate` are solved together.** Units of two kinds meet, and a
  body between them is stopped by both and not by each as if alone. `step_ns` is
  the time of that shared solve.
- A body a solid pushes now takes what hangs on it by joints along with it
  (aephysics#532).
- aephysics pinned at afdaed0d. Saved states of cloths and soft solids are
  version 12; older ones are refused.
- **`corner_count`** and **`corner_at`** say where the corners of a unit's cells
  are, so a program need not import aephysics for them. `test_softbody` no longer
  does, and CI builds it against libae3d instead of from source (#1682).
