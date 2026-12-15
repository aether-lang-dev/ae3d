### CI: the Linux suites run on six runners (#1525)

- The suites' first Linux shard runs the steps that run once and takes no turn of the suites, so with four shards the suites went to three runners. A change to a module nearly every program imports (ikrig) leaves none in aetherc's cache. linux-2 then built its 66 programs in 2000 s and ran into the Run CI step's 54 minutes (#1521's run 49654194132). Warm on main, the same shard builds in 116 s and runs its suites in 1760 s.
- Six shards now: `linux` keeps the once-only steps, and `linux-2` to `linux-6` share the suites, a fifth each. That is about 37 minutes on a cold build. The minutes compiled in all are unchanged.
