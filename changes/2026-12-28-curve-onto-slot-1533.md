### A run curves onto a slot turned far from it (part of #1533)

- A figure sent running onto a slot (`use(c, u, slot, true)`) turned more than 1 rad from its run now curves toward the slot's way as it stops, as far round as it gets. It used to stop straight and turn it all standing.
- It runs where running is quicker: the choice between running and side-stepping is reckoned from measured times. Runs of 4 m to a slot turned 75 or 90 degrees, and of 6 m turned 105 or more, were side-stepped all the way.

| 100 runs of 2, 3, 4 and 6 m, every 15 degrees | Before | Now |
|---|---|---|
| Mean time until on the slot | 3.89 s | 3.78 s |
| 6 m, turned 60 to 90 degrees | 4.87 to 5.10 s | 4.03 to 4.33 s |
| Sooner / later by over 0.05 s | | 21 / 1 (3 m at 60 degrees to the right, 0.23 s) |
| A foot past the hips' middle | 8 runs, 67 mm at most | 12 runs, 67 mm at most |

- `tests/test_use` holds the mean of six runs.
- `tests/test_porosity` declares the `malloc` it calls, so CI builds it against the engine library and not from source.
