### A gamepad is read wherever it is plugged in

The pad bindings read joystick 0 only, so a pad plugged in behind a wheel or a
button box was not there to the game (#2176). They now read whichever joystick
is a gamepad, the one last used where there are several.

- `input.set_gamepad(in, key)` names one, for two players;
  `input.gamepad_key(in)` says which is read.
- `joystick.map_gamepad(sticks, line)` takes a line of the game controller
  database for a pad GLFW does not know.
- A joystick made by `joystick.plug` counts as a gamepad where its GUID has a
  mapping, and is read through it (`ae3d.gamepad`).
