### Items: a two-handed tool carried before the trunk (`carry front`, #1805)

- An item kind can say `carry front`: it is carried on its `aim` frame before the trunk, standing and at any gait, each hand on its grip, with no trunk aim and no look. It is the hold a pistol already had at a run's ready (`gait run`), for any kind with an `aim`.
- An 8.2 kg wheel gun, whose grips are 14 cm apart, on gaits whose arms hang half a metre apart:

| The second palm off its grip | Before | With `carry front` |
|---|---|---|
| Standing | 27.5 to 35.8 mm | under 0.001 mm |
| At a 1.3 m/s walk, the worst step | not measured | under 0.001 mm |

- The trunk leans 5.8 degrees back against the load held ahead of it, as it does for a carried box.
- `tests/test_tool_work` holds both, and now reads "the trunk as its take has it" against the figure with empty hands.
- A kind that does not say it is carried as before.
