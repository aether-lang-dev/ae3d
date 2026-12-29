### A figure's hands and forearms kept off its thighs and trunk (#1370)

- `ae3d.arms` kept the forearm off the thighs. Now the hand is kept off them too,
  and both out of the side of the trunk but for 13 mm, what flesh gives
  (`ikrig.ARM_PRESS`). The trunk is 16 ovals fitted to the figure's skin.
- The turn out at the shoulder is the one that clears the touch where it is. Read
  off the depth and the wrist's height, a forearm 10 mm in was left 1.5 to 7.4 mm
  in by one turn, the most near the elbow; now 0 (worked out, not run).
- Only the arm's joints are made anew after a turn, not the whole rig.
- Off, eased, for a figure evaluated one step in 4 or slower (under an eighth of
  the view's height). `arms.arms_set_clear` is the switch.
- `arms_hand_inside` and `arms_trunk_inside` read both; `tests/test_locomotion.ae`
  has a case with the arms pressed into the body. Not run yet.
