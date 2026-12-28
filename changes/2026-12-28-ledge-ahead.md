### Walkers go round a ledge just too high to step onto (#1837)

- A capsule rides a step's height over the ground, so against a side a little over that height its round bottom let the body's middle come within 13 cm of it, and the feet were pushed across the hips to stay off it. `character.steer` now looks 3 s ahead along the way asked for such sides (too high to step onto, lower than the capsule's upright part) and bends the way round them, a capsule's radius off. Higher sides are walls and were kept off already. A side the way asked goes into more squarely than 30 degrees is where the walker is sent, and is met as before.
- Walking by a 0.38 or 0.42 m block, its side 0.12 or 0.2 m off the walker's line:

| | Before | Now |
|---|---|---|
| The body's middle off the block, at the nearest | 127 to 281 mm | 299 to 301 mm |
| Its slowest pace, asked 1.2 m/s | 0.80 m/s | 1.18 m/s |

- In the car plaza's layout 112 the walker beside the ramp no longer crosses its feet (87 mm before).
- `tests/test_walk_by_ledge` holds it.
