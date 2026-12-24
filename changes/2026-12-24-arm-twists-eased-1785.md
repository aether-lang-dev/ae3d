### Retargeted arms no longer snap

The turn that keeps a straight arm's shoulder within a person's range was whole
on an elbow bent just under 20 degrees and none just over, a frame at a time:
all six of CMU 140's get-ups snapped an arm in one frame, at 61 to 208 rad/s.
It is eased over 0.1 s either side now, and so is the room the elbow leaves it.
The fastest is 30.3 rad/s, the capture's own. `ikrig.arm_twist_settle` is
replaced by `arm_twist_need`, `arm_twist_most` and `arm_twist_turn`. Closes
#1785.
