# Wheels, pedals and flight sticks

GLFW's gamepads are the devices its mapping database knows. A racing wheel,
a set of pedals, a flight stick, a throttle or a button box is mostly not
among them. `ae3d.joystick` reads any joystick as it comes, by its own axes
and buttons, and `ae3d.input` puts them on actions beside the keys, the mouse
and the pad:

```aether
in = engine.input(e)
sticks = input.joysticks(in)

d = joystick.at(sticks, 0)                      // the first plugged in: d.key, d.name, d.axis_count, d.button_count
joystick.set_pedal(sticks, d.key, 2, 1.0, 0.0 - 1.0)   // axis 2 rests at 1 and is pressed to -1
input.bind_joystick_axis(in, "steer", d.key, 0, 1.0)
input.bind_joystick_axis(in, "throttle", d.key, 2, 1.0)
input.bind_joystick_button(in, "gear_up", d.key, 4)

if input.pressed(in, "gear_up") { ... }
wheel = input.axis(in, "steer")                 // -1 to 1
```

An action takes any number of them, on any devices. Its axes, keys and pad
add up to at most a full deflection, so two pedals on one action at 1.0 and
-1.0 are one less the other. An action with an axis is down past half way,
as with the pad's.

## Which device

`joystick.count` and `joystick.at` list the devices as of the last poll. A
binding names one by its `key`: its GUID, which is its make and model in
SDL's form, so it is the same in every port. The GUID of one device may
differ between operating systems. A second device of the same model is
`guid#2`, a third `guid#3`, in the order GLFW lists them. GLFW has nothing to
tell two units of one model apart, so with two alike the order is all there
is.

A device need not be there to be bound or calibrated. Pulled out, its actions
go to rest; put back, in any port, it is itself again. `joystick.name_of`
gives the name of one that is not plugged in, for a menu.

A hat's four directions are buttons after the device's own: up, right, down,
left. `joystick.hat_count(sticks, key)` says how many hats there are,
`joystick.button_hat(sticks, key, which)` which of them a button is a way of
(-1 for one of the device's own) and `joystick.button_way` which way
(`HAT_UP`, `HAT_RIGHT`, `HAT_DOWN`, `HAT_LEFT`): a wheel's cross found without
asking the player. A gamepad is listed too (`d.gamepad`), by its raw axes.

## Moving a menu from one

`ae3d.menu` reads the keys, the mouse and a mapped pad. A device of this page
moves a menu by what the game says its gestures mean:

```aether
if input.raw_pressed(in, "menu down") { menu.press(engine.menus(e), menu.PRESS_DOWN) }
if input.raw_pressed(in, "menu take") { menu.press(engine.menus(e), menu.PRESS_TAKE) }
```

`PRESS_UP`, `PRESS_DOWN`, `PRESS_LEFT`, `PRESS_RIGHT`, `PRESS_TAKE` and
`PRESS_BACK` are each one press for the menu on top, taken at the next frame as
a key going down is. The game's own actions read at rest while a menu is open,
so ask for them with `input.raw_pressed`.

## A gamepad among them

The pad bindings (`input.bind_pad_axis`, `input.bind_button`) read a gamepad
wherever it is plugged in: behind a wheel, a throttle or a button box as well
as alone. With several they read the one last used. Used is a button going
down, or a stick or trigger pushed a quarter of its way further out, so a worn
stick that drifts takes nothing over.

```aether
pad = input.gamepad_key(in)          // the key of the pad being read, "" for none: to rumble it, to name it
input.set_gamepad(in, key)           // this one only, whichever is used; "" follows the last one used again
```

For two players, make an input each: the window's, and one from
`input.new(null)` polled beside it, and give each its pad with `set_gamepad`.

A pad is read by the names all pads share through one line of the
[SDL game controller database](https://github.com/mdqinc/SDL_GameControllerDB).
GLFW carries a copy. `joystick.map_gamepad(sticks, line)` adds or replaces a
line, for a pad newer than it, and says whether it was one for this system.

## What an axis means

The driver gives an axis from -1 to 1. Without a calibration that is what an
action reads. With one:

| | At its low end | At rest | At its high end |
|---|---|---|---|
| `set_centred(sticks, key, axis, low, centre, high)`: a wheel, a stick | -1 | 0 at `centre` | 1 |
| `set_pedal(sticks, key, axis, released, pressed)`: a pedal, a lever, a slider | | 0 at `released` | 1 at `pressed` |

Then `set_inverted`, `set_deadzone` (the share about rest that reads nothing,
the rest of the range stretched so nothing jumps at its edge) and `set_power`
(1 linear; 2, half way reads a quarter). `joystick.raw` and `joystick.value`
read an axis before and after, under an open menu too.

A pedal reads 0 until it has moved. A driver may give an axis as 0, which is
half way, until the device first reports it, and a throttle would start half
open. Moved is an eightieth of the half range from where it was first read,
as SDL has it (`SDL_PrivateJoystickAxis`, 2.30). So a lever left half open
before the game starts reads 0 until it is touched.

## An options menu's two passes

**Calibrating.** Between `calibrate_begin(sticks, key)` and `calibrate_end`
the polls note how far each axis goes. Ask the player to turn the wheel to
both locks, press each pedal all the way, let everything go, and only then
end it. An axis that rests within a quarter of its range from an end is a
pedal, inverted if that is the high end. One that rests between is centred
there. An axis that covered less than a quarter of its raw range keeps what it
had. `calibrate_end` says how many were done. A wheel with nothing to bring it
back is to be held straight as the pass ends.

**Binding.** After `listen_begin(sticks)`, `heard` gives the first button
pressed or the axis that went furthest, once one has gone an eighth of its raw
range:

```aether
key, kind, which, by = joystick.heard(sticks)
if kind == joystick.BUTTON { input.bind_joystick_button(in, "gear_up", key, which) }
if kind == joystick.AXIS { input.bind_joystick_axis(in, "steer", key, which, 1.0) }
```

`by` is how far, and its sign which way. A button already down is not heard
until it has been let go, and a device's first report is no movement.
`unbind_joysticks(in, "steer")` takes an action's joysticks away and leaves
its keys and pad.

The quarter of the range and the eighth are choices, not measurements.

## Kept with the settings

A game cannot declare a setting for each axis of a wheel it has never seen,
so `ae3d.settings` has a kind for it: a `document`, a JSON object kept whole
and written into the file as itself.

```aether
options = settings.store("mygame") {
    document("input.joysticks")
}
settings.bind_joysticks(options, in, "input.joysticks")   // at start, after the game's own bindings
...
settings.keep_joysticks(options, in, "input.joysticks")   // after the player's changes
settings.save(options)
```

```json
"input.joysticks": {
  "devices": {
    "03000000aaaa0000bbbb000000000000": {
      "name": "Racing wheel",
      "axes": [{"axis": 0, "low": -1, "centre": 0, "high": 1, "pedal": false, "inverted": false, "deadzone": 0, "power": 1}],
      "bindings": [{"action": "steer", "axis": 0, "scale": 1}, {"action": "gear_up", "button": 4}]
    }
  }
}
```

`bind_joysticks` puts what was kept in place of every joystick binding and
calibration the game made, keys and pad left alone. With nothing kept it does
nothing and returns false. An entry that makes no sense is left out.
`get_document` and `set_document` are for a game's own.
`input.joystick_map` and `input.set_joystick_map` are the same text without
the settings.

## Without a device

`joystick.plug(sticks, guid, name, axes, buttons)` makes one, set by
`set_axis` and `set_button` and read at the next poll: a test, a replay, an
agent. It stands in for the real one of its key until `unplug` or
`input.inject_clear`. `input.set_gamepad_enabled(in, false)` mutes the real
joysticks with the pad. Over the agent channel it is the `joystick` field of
`input.set` ([agent.md](agent.md), #2029).

A made one is a gamepad where its GUID has a mapping: every XInput GUID
(`78696e707574...`) has one, any other the line given to `map_gamepad`. It is
then read by the pad bindings through that mapping, starting with its triggers
let go. So a pad behind a wheel, or two pads, are tried with none in hand.

`tests/test_joystick.ae` runs on made ones only. No wheel has been read with
this yet.

## What it gives back: torque and rumble

`ae3d.haptics` tells a wheel, a stick or a pad what the hand is to feel, by the
same keys. The game says what moves it; the engine tells the device once a
frame, and only what has changed.

```aether
feel = input.haptics_of(in)
haptics.torque(feel, wheel, 0.3)                 // at every step: -1 to 1 of the most it has
haptics.spring(feel, wheel, 0.0, 0.2)            // to a centre, how hard; until it is changed
haptics.damper(feel, wheel, 0.1)                 // a drag on how fast it is turned
haptics.jolt(feel, wheel, 0.4, 30.0, 0.1)        // how hard, times a second, seconds: a kerb
haptics.rumble(feel, pad, 0.2, 0.7, 0.15)        // the heavy motor, the light one, seconds
```

| | Range | Lasts |
|---|---|---|
| `torque` | -1 to 1; more pushes the axis to its high end, right on a wheel | a quarter of a second past the last time it was given |
| `spring`, `damper` | 0 to 1, the centre -1 to 1 | until changed |
| `jolt` | 0 to 1, 1 to 500 hertz | the seconds given |
| `rumble` | 0 to 1 a motor | the seconds given |

A tyre's or a rudder's torque is given at every step. One that is no longer given
goes, so a game that is paused or stands still leaves no wheel pulling by
itself. A number that is none (NaN) is no torque. While the window is behind
another every device is let go. `quiet` and `quiet_all` take everything back, and
`set_strength(feel, 0.6)` is the player's own setting over all of it.

`can(feel, key)` is what a device can do, `haptics.TORQUE` and `haptics.RUMBLE`
added, 0 for one that can do neither. Asking takes a wheel for this program
alone and turns its own centring off, which is the driver's and would lie under
the game's torque. `trouble(feel)` says why one could not be had.

| System | Wheels and sticks | Pads |
|---|---|---|
| Windows | DirectInput: constant force, sine, spring, damper on the first axis with a motor | XInput |
| Linux, macOS, the BSDs | not yet (#2161): `can` gives 0 and nothing is sent | not yet |

GLFW does not say which player an XInput pad is: the nth one it lists is taken
to be the nth player there. A wheel whose driver has its forces the other way
round is put right by `set_reversed(feel, key, true)`.

No wheel and no pad has been driven with this yet. `tests/test_haptics.ae` holds
what a device is told, on one that only records (`haptics.record(feel, key,
haptics.TORQUE)`, read by `told_count` and `told_at`), and on Windows that
DirectInput starts, lists its devices, and is handed effects laid out as its
header has them.

## Not here

- A press between two polls: GLFW has no callback for a joystick's buttons, so
  one shorter than a frame is not seen, as with a pad
  ([input-latching.md](input-latching.md)).
