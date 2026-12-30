### Menus from a wheel, pad buttons taken off an action, keys by their own keyboard

- `menu.press(stack, menu.PRESS_DOWN)`, and up, left, right, take and back: one
  press for the menu on top, from a wheel, a flight stick or anything else the
  engine has no mapping for (#2187).
- `joystick.hat_count`, `button_hat` and `button_way`: which of a device's buttons
  are a hat, and which way.
- `input.unbind_button`, `unbind_mouse` and `unbind_pad_axis`, as `unbind_key` (#2185).
- `settings.key_label(code)`: a key's name on the player's own layout, "Q" for the
  key a French keyboard has where a US one has A (#2186).
