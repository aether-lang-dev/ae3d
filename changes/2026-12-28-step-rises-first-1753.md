### A turn's step rises to a tread before it travels over it (#1753)

- A foot stepping round beside a 0.3 m tread was over it 0.08 s into the step, still a centimetre up, and was raised out of it in two frames. The step now reads the ground on its whole way, under the ankle and the toe's tip, rises to it first at the pace a foot is let down at, and comes down once its travel is done.
- It lands with its whole sole on one surface, the tread or the floor, as a walking step already did.
- The short step a turn ends on does the same. Both used to be lifted for the ground on a straight line to their landing, and came down from that lift at 5.6 m/s.

| 160 turns beside a 0.3 m tread (eight turns, twenty gaps of 4 to 34 cm) | Before | Now |
|---|---|---|
| Joints over 15 rad/s | 65 | 47 |
| Joints over 20 rad/s | 52 | 3 |
| Joints over 25 rad/s | 21 | 0 |
| The fastest joint | 47.6 rad/s | 22.7 rad/s |
| The worst toe slide | 0.15 mm | 0.16 mm |

- `tests/test_turn_spot` holds three more of these turns (47.4, 46.3 and 47.6 rad/s before).
- `ikrig.FEET_STATE_MOST` is now 567.
