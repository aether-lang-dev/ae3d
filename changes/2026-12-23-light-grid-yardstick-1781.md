### The light grid's cost is held against the machine it runs on (#1781)

- `test_light_grid` holds a build of 256 lamps to 25 times a fixed loop of the same kind of work timed beside it (it takes 8.2), not to 5 ms. A slow macOS runner took 5.28 ms for a build nothing was wrong with.
