### CI: a hosted Mac runs each suite once

- The macOS legs ran every suite by itself, one at a time, and then again
  under `leaks`. The run under `leaks` prints the same checks, so it is the
  only one now, several at a time. A suite whose line or heap report is
  missing is run by itself and judged as before (#511, #1682).
