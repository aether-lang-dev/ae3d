### A test suite that never says it passed is found in the quick checks

- CI counts a suite by the words `all checks passed`. Without them a suite that passes is shown as failed, or as skipped where a backend is missing, half an hour into a run. `scripts/test_ci_workloads.sh` now looks for them in every suite.
- `test_sky_palette` and `test_viewmodel` had it so: their passes on Vulkan alone were reported as "skipped, no OpenGL context".
