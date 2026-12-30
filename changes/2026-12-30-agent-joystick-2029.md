### An agent can drive a joystick

- `input.set`, and the input of `frame.step`, take a `joystick`: a device's key
  with an axis or a button to hold, or a list of them. A device that is not
  there is plugged in with the axes and buttons it is given, and a real one of
  that key is stood in for until `unplug` or `clear`. So a game's joystick
  bindings and calibration can be tried over the agent channel (#2029).
- `input.set` and `input.get` answer every joystick: its key and name, its axes
  raw and calibrated, and its buttons.
- A joystick or an axis that is not there is refused, with the reason.
