### CI

- The macOS leak check runs on three runners instead of two. On two, each
  shard reached the 54-minute step limit: macos-2 took 47 minutes, and macos
  was cut off in the leak check of run 47722755107 (main's last run took
  53.5). With three, each runner builds and checks a third of the suites.
