### A warped take at a slower rate, handed to a peer, and out of a jump (#986, #2016)

- A figure evaluated one frame in several (`animator.set_every`) and moved by
  its root is solved where the move leaves it, turned as it goes, and its
  warp's windows begin and end on the frame they would at the full rate. The
  warp read the object placed ahead for the solvers as where the figure stood:
  for a roll at one frame in 8, up to 0.67 m further on than it was (7 frames
  at 5.76 m/s).
- `animator.play`, `pause` and `set_root_motion(false)` let go of a warp's
  windows. Those of a take cut short stayed, and the next play of the same
  state took them up.
- `physics.character_carry` takes `landed`: a capsule brought up onto a wall
  went on up by the speed it came at, 0.46 m at 3 m/s.
- The pelvis goes up and down with a figure carried by its take. It followed
  as over a stair, by a spring: 20 cm behind at 3 m/s.
- An act begun in the air of a jump ends the jump. The character stayed in the
  jump's flight for good: its feet were left to the takes and it could not
  jump again.
- What the windows went through stops the capsule again in the step they end in,
  and a copy handed on in the air holds its height from its first step
  (`physics.character_drive`). It fell 2.7 mm by that step's gravity; now it is
  0 mm from the figure it copies.
- The 0.67 m, 0.46 m and 20 cm above were worked out from the code and the
  roll's own frames. `tests/test_warp.ae` holds each case: at one frame in 4
  and in 8 the hand and the foot are on their points, and an act out of a jump
  falls and lands no frame of it.
