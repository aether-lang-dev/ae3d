### CI builds four more suites against the engine library (#1682)

- `test_car_jobs` compiled the whole engine again on every run, 163 to 187 s on
  linux-6 and 201 to 478 s on macos-4 over three runs: it left out
  `physics.mesh_collider`'s last argument, whose default the library's
  catalogue does not carry. It passes it now.
- `test_grass` called C's `fabs` without declaring it, which only a build from
  source forgives (54 to 64 s on linux-2). It uses `core.abs_of`.
- `test_net_anim` (170 to 355 s on linux and macos) and `test_instance_cull`
  (98 to 104 s on linux-5) were marked to be built standalone. They need the
  engine optimised, which the library's is.
- The `determinism` check no longer goes red for a leg that was cancelled
  before it could write its trail. The cancelled leg shows that by itself.
