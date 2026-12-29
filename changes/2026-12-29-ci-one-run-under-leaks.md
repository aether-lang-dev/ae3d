### CI: a hosted Mac runs each suite once

- The macOS legs ran every suite by itself, one at a time, and then again
  under `leaks`. The run under `leaks` prints the same checks, so it is the
  only one now, several at a time. A suite whose line or heap report is
  missing is run by itself and judged as before (#511, #1682).
- A suite that measures time is still run by itself there, and now after the
  scans, when nothing else is running. It used to share the machine with the
  compilers and a scan, which is where `test_motion_cost`, `test_heightfield`
  and `test_net_udp` failed now and then (#1037, #1538).
