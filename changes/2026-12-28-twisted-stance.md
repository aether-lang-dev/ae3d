### Feet left twisted off the body no longer cross, and the head does not jump with a turn's goal (#1788)

- Left standing with its feet 1.2 rad off its body, as a get-up may leave them, a figure stepped one foot straight and spun the other under itself at 8 rad/s, its heel up to 84 mm across the middle. The planted foot now stops swivelling where its ankle would come within 3 cm of the body's middle, and waits for its own step.
- 840 turns asked and asked back, standing still, after the fix for a turn asked back mid-step:

| | Before | Now |
|---|---|---|
| Feet crossed by over 40 mm | 85 | 1 |
| By over 60 mm | 18 | 1 |
| Worse by over 10 mm | | none |

- 168 of the 840 start with the feet 23 mm across: the stance they are left in.
- A turn's goal asked nearer than the head already led by took the lead in within a frame, the head at 27.9 rad/s. It comes in at 5 rad/s, a head's pace onto a new point (`LOOK_TURN`): 8.6 rad/s at the fastest.
- `tests/test_turn_spot` holds four such turns.
