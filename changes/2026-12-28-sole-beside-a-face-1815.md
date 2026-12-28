### A sole beside a kerb is not raised onto it (#1815)

- A heel or pad a few millimetres inside the side of a kerb or tread was read as standing on its top, and the whole foot was raised onto it in one frame. Within 5 mm of the side, it now takes the lowest ground under the sole, as a toe already did.

| | Before | Now |
|---|---|---|
| Car plaza, seven walkers beside a kerb or tread: fastest joint | 34 to 47 rad/s | 17 to 24 rad/s |
| 714 walks beside a kerb: joints over 25 rad/s | 62 | 48 |
| The same walks: toe slides over 5 mm | 4 | 2 |

- `tests/test_feet_edges` holds two of these walks: a joint at 25.3 rad/s, and a toe that slid 21.2 mm.
