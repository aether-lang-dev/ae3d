### A wheel is drawn turned exactly as far as it has rolled

- **#1716.** `vehicle.wheel_local` turned the wheel by a sine good to 0.1 degrees, so a
  wheel rolling free was drawn up to 0.007 rad ahead of the road and back again
  each turn. It takes the exact sine now.
- `tests/test_car` holds the drawn turn to the road over twelve stretches of
  a cruise, not at one wheel angle.
