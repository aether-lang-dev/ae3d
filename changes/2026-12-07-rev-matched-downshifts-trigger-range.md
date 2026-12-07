### Rev-matched downshifts (`ae3d.vehicle`, #1288)

- **A change down blips the engine to the new gear's revs**, as a
  semi-automatic box's ECU does. It applies with `drive.rev_match`, and
  `spec_formula` has it on. The engine runs at full throttle while it is
  below the gear's revs at the driven wheels' speed. The blip lasts through
  the cut and the take-up, up to the limiter at most. It is engine-side
  torque, so nothing of it reaches the wheels while the drive is cut.
- **The clutch takes up over `drive.engage_time`** after the cut: its
  capacity rises from 0 to full on a smoothstep. Before, it closed at once
  and jolted the engine up to the new gear's revs through the rear axle.
  `spec_formula` takes 0.05 s, the shortest take-up that holds every change
  within 1% of steady braking. Longer take-ups change nothing; with no
  take-up the blip alone falls 4% short into first.
- **`save` and `restore`** carry the take-up and the blip, so
  `STATE_FLOATS` is 38, not 36. The wheels start at offset 10.
- **Measured** (`tests/test_vehicle.ae`, new checks): `spec_formula` braking
  at a pedal of 0.4 from 45 m/s, changing down into third, second and
  first at 44, 39 and 33 m/s. Each change is compared over the 0.3 s after
  it against the same change made ideally: the gear in at once and the
  engine at its revs, through `save` and `restore`.

| into | cut, then closed at once | rev-matched | steady in the gear | rear slip (closed / matched / steady), peak | rpm off as the drive returns (closed / matched) |
|---|---|---|---|---|---|
| 3rd | 17.90 m/s^2 | 16.91 | 16.85 | -0.143 / -0.070 / -0.070, -0.162 | -1337 / +39 |
| 2nd | 17.50 | 16.68 | 16.84 | -0.214 / -0.086 / -0.088, -0.164 | -2029 / +23 |
| 1st | 16.07 | 16.06 | 16.20 | -0.376 / -0.107 / -0.112, -0.166 | -2601 / -310 |

  Closed at once, the clutch pulls a rear past its peak on two of the three
  changes. At the threshold, that is where the grip goes: at a pedal of
  0.45 the change into first brakes 7% short of steady (14.18 against
  15.31), as Paddock measured. Rev-matched, every change is within 1% of
  steady, and no rear passes its peak.

### Gamepad triggers read 0 to 1 (`ae3d.input`, #1283)

- **Triggers read 0 released to 1 fully pressed**, as in Unity's Input
  System and UE's Enhanced Input. Before, they passed through GLFW's -1 to
  +1, so a trigger at rest read -1, and an action summing it with a key
  read wrong. `from_glfw` does the mapping. Injected triggers take 0 to 1
  too, and with no gamepad an axis reads 0.
- **The engine's default `rise` on the right trigger** no longer reads -1
  at rest with a pad connected.
- **Measured** (`tests/test_input.ae`, new checks): GLFW's -1, 0 and 1 read
  0, 0.5 and 1. A trigger and a key on one action read 0 at rest, and a
  half press reads 0.5.
