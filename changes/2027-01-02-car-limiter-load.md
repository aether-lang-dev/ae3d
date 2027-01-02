### The engine note as the rev limiter cuts in (#2322)

- The car's voice now follows the load the fuel cut leaves on each
  physics step. The limiter event used to put the voice fully off
  load as soon as the crank reached 99.5% of the limit. A headless
  formula car at the limiter now sends 0.5 load when half its
  substeps fire, and zero when none fire. The event still plays once.
- The car suite folds samples half a period apart before measuring
  its audio bands. The 48,000-frame 1–6 kHz check took 232 ms
  instead of 382 ms in a local Windows quick build. The existing
  band readings agree to the precision printed by the suite.
