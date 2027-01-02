### Hear the last firing that matches the next gear (#2324)

- The vehicle now tells the sound system the throttle it used for
  torque. Reading it again after the crank caught the new gear
  silenced the end of a downshift blip. In a single free crank step
  the engine delivered its full 345.7 N m with the driver's pedal
  closed. The reported load for that step rose from zero to one.
- On the formula car's braking approach, 120 and 240 Hz now both
  give 54.17 full-load milliseconds against 54.00 at 1,000 Hz.
  A manual shift with the clutch out still gives 21.67 full-load
  milliseconds at 120, 240 and 480 Hz. The limiter test now uses
  neutral so wheel speed cannot change the load during the hold.
