### A figure's hands and forearms kept off its thighs and trunk (#1370)

- `ae3d.arms` kept the forearm off the thighs. Now the hand is kept off them too,
  and both out of the side of the trunk but for 13 mm, what flesh gives
  (`ikrig.ARM_PRESS`). The trunk is 16 ovals fitted to the figure's skin.
- The turn out at the shoulder is the one that clears the touch where it is, not
  one read off the depth and the wrist's height.
- Measured on a standing figure with its shoulders turned in 0.2 rad, which puts a
  hand 66.7 mm into a thigh, a forearm 54.1 mm, and 19.5 mm of the arm into the
  trunk: the layer before left a hand 7.6 mm in, now 0 mm everywhere, the shoulders
  turned out 0.145 and 0.167 rad, at 4 rad/s at most. At 0.1 and 0.3 rad the same:
  7.6 mm before, 0 now.
- Only the arm's joints are made anew after a turn, not the whole rig.
- Off, eased, for a figure evaluated one step in 4 or slower (under an eighth of
  the view's height). `arms.arms_set_clear` is the switch.
- `arms_hand_inside` and `arms_trunk_inside` read both; `tests/test_locomotion.ae`
  has a case with the arms pressed into the body.
