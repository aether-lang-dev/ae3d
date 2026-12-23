### CI: one macOS leg fewer waits for an Arm runner

- `macos-3` runs on Intel. Over 14 runs on 2026-12-22, 25 of 57 Arm macOS jobs never got a runner, which fails the
  whole run, against 5 of 57 on Intel. A job that did start had waited a median 435 s on Arm and 3 s on Intel, whose
  shards take about 1,240 s against 667: the same time to a result, with one leg fewer to stall. The Arm leg that
  writes the determinism trail stays.
