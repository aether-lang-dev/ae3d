### Feet: a stop's resting point moved on is faded, not jumped to (#1164)

- A stop take plays by the mover's "rest" distance, fed every frame. Asked on again during the stop (held there for `GO_COMMIT`, #1389), the springs' rest point jumped from 6 cm to 54 cm ahead in a frame, and the stance's place for a foot not held moved with it: the plaza's seed 16 person 22 had a lifted foot carried 49 cm in one frame. `stance_carry` left such a foot "to its swing", so nothing eased it. Now `stance_fade_jump` keeps where the foot was going as an offset faded out as a released stance is (Bollo's inertialization, `stance_left`), with what is left of an earlier fade and its turn taken on with it. A slip step still carries itself (`slip_carry`), and a locked foot is held by its lock.
- Plaza, fixed 60 Hz, 60 s, drawn ankles moving past 20 cm in a frame:

| seed | before | after |
|---|---|---|
| 1 | 2 (worst 49.5 cm) | 1 (23.7) |
| 2 | 3 (43.7) | 1 (21.3) |
| 6 | 1 (41.8) | 0 (12.9) |
| 13 | 1 (42.2) | 0 (14.9) |
| 16 | 1 (48.8) | 2 (37.0, 21.6) |
| 20 | 1 (43.9) | 0 (14.6) |
| 3, 4, 5, 15 | 0 | 0, unchanged |

- Seed 16's two after the change come by other ways: a slip step whose share of the stance changed (21.6 cm), and one where the stance's warp did not move at all (37 cm). The plaza meters are unchanged on seeds 1 to 6, except seed 1's fastest joint, 43.4 to 40.7 rad/s.
