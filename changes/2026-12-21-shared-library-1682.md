### The two Mac legs of an architecture share the engine library

- **#1682.** Each macOS leg built `libae3d` for itself, 212 to 663 s that the
  suites linking it waited on. It is now a step of its own
  (`scripts/engine_library.sh`), stored under the hash of what it is built from
  as soon as it is ready, and the leg that gets its runner later restores it.
  So does a rerun, and a push that leaves the engine alone.
