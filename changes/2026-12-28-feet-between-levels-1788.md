### Turning feet no longer flip about, and feet beside a step go between levels at a foot's pace (#1788)

- A stepping foot more than a right angle ahead of a turn that changes its way round was read as three quarters of a turn behind, and was turned about in a frame. Its heading is now read the nearer way.
- A foot let go from the floor beside a tread was drawn on the tread's top in its first frame. It now rises to it.
- A foot that touched with its toe 2 mm over a tread's edge was let down onto the floor in a frame. It now goes on down at a swing's pace.

- A turn on the spot steps the foot the hips would cross first. Stopped on stairs with one foot a tread up, a figure turned its hips over the other foot, 98 mm past it; now that foot stays 19 mm clear.

| Fastest joint | Before | Now |
|---|---|---|
| 840 turns asked back from twisted stances: joints over 15 rad/s | 21, the worst 24.6 | 5, the worst 19.6 |
| Car plaza, layout 11, person 19 | 55.6 rad/s | 16.6 rad/s |
| Car plaza, layout 183, person 6 | 77.0 and 72.6 rad/s | 25.7 and 8.0 rad/s |

- `ikrig.FEET_STATE_MOST` was 10 floats short of what `feet_state_write` writes; it is now 557. The animator's margin covered it, so nothing was overwritten.
- `tests/test_turn_spot` holds two of the turns.
