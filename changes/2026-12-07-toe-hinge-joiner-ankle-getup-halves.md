### Toes bend about their hinge; a joiner's ankles; the get-up checked between its moments

2026-12-07, #1267, #1286

## Toes bend about the hinge they began on (#1267)

ikrig's `toes_flat` bends the toes up at the ball about the axis the bend
began on, kept in the foot's own frame (`toe_hinges`, in the feet's state:
FEET_POINTS 22, FEET_STATE_MOST 431) and levelled. Taken afresh each frame
across the line to the tip, the axis swung with that line's heading as the
line came upright: 37 degrees in a frame, the ball turning at 21 rad/s
(test_character_walls, #1130). First landed in 21a80c5f and backed out at
5c2d3b5c because test_net_anim's late joiner parted; the hinge was not the
cause (below).

## A joiner lays the ankle's turn whether drawn or not (#1267)

physics' `read_toes` laid the ankle's turn from the snapshot only when the
figure was drawn from its powered bodies. A figure let go limp keeps the
turn its last drawing gave its ankle, so a peer joining as it lay struck
turned the ankle up again from the animation's turn and parted at its
first tick, `foot_l` 2 degrees off the owner's. The ankle's turn is laid
always now, as the wrist's already was. The hinge only changed the walk
before the knockdown enough to land the figure where this showed.

- test_net_anim: the tick-361 joiner plays 719 of 719 ticks the same to the
  bit (0 of 719 before).

## The get-up's limbs checked half way between its moments (#1286)

The hand-over plans its limb lifts at PLAN_RATE (30 a second) and draws
them at 60, read between moments (`limb_lift_at`). `plan_check` checked the
limbs against the floor at the moments alone, so a hand turning between
two of them went under at the frame between: `index_04_leaf_l` 24 mm under
the floor for one frame, then the hand turned at 35 rad/s to catch up
(test_knockdowns' landing sweep, seed 20, landing 3). The playback at 60 a
second saw it, but its raises were put back with every try (`lift_back`),
so all six tries drew the same frame.

`plan_check` now also checks each half way between two moments: the trunk
read between the two moments' trunks, the limbs lifted as drawn there, and
whatever is under raises both moments to what it needs there (each moment's
eased lift is at least its need, so the lift read between them is too).
The same rule `free_way` follows for the way out. MARKS_MOST 8 -> 24.

test_knockdowns, landing sweep (500 landings):

| | hinge, no check between | hinge, checked between | no hinge |
|---|---|---|---|
| a joint under the floor getting up, worst | 24.4 mm (fail) | 7.9 mm | 6.4 mm |
| the hand-over's planning, mean | 2.219 ms | 2.233 ms | |
| its planning's most in one step, mean | 0.760 ms | 0.757 ms | |
| frames that jump past their neighbours, mean | 0.002 | 0.004 | |

The toes' bend axis frame to frame, test_humanoid (6702 bent frame pairs):

| | without the hinge | with it |
|---|---|---|
| the axis's swing, worst | 65.2 deg/frame | 6.3 deg/frame |
| mean | 0.43 deg/frame | 0.20 deg/frame |
| frames over 5 degrees | 46 | 1 |

Levelled each frame (its heading kept, its tilt dropped), the axis in the
foot's own frame follows the foot's pitch and roll: 1.8 degrees off where it
was taken on average, 27 at worst. That is the levelling, by design; the
defect the hinge answers is the swing from frame to frame above.
