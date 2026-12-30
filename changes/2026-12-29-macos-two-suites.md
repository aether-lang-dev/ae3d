### Two suites no longer compile the engine again on macOS

- `test_anim_pipeline` named a type two of its imports have, which the engine's
  library refuses, so it was compiled from source: 521 s on a macOS runner
  and 106 s on linux-6. It names the module now and builds against the
  library.
- `test_pushers` calls functions the library cannot hold, 442 s of source on
  the same macOS runner, which draws none of it. What needs no picture is
  `test_pushers_lean` now, compiled with the four modules it asks for and run
  everywhere; what draws is built where there is a device.
