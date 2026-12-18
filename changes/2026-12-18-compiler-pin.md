### Compiler updates and macOS queues

- Read the tested Aether tag from `.github/aether-version`. Frame
  comparisons still read the workflow pin in older checkouts.
- Trigger the extra cache-warming matrix on `main` when the pin changes.
  Keep the full pull request and manual matrices. Four consecutive
  workflow edits that left the pin at v0.993.0 used 61,315 seconds of
  Mac runner time on main, including reruns (49916607881, 49960883418,
  50116813872 and 50176045659). This total excludes queue time.
