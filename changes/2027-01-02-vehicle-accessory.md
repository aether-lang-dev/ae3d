### Vehicle accessory drive

- Set `Drivetrain.accessory_nm_krpm2` for a shaft-driven pump (#2315).
  The signed change in load at 1,000 rpm scales with speed squared.
  At 6,000 rpm a 0.25 N m coefficient costs 9 N m on the dyno and
  at the crank, even with ignition cut. `vehicle.drag_torque` exposes
  the losses for setup tools. Zero keeps the stock arithmetic.
- The vehicle suite reuses the braking approach for both blip durations,
  saving six seconds of simulated acceleration per CI worker. All 54
  existing results were unchanged alongside nine new checks.
