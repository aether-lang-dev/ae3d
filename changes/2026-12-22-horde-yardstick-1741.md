- `test_horde_scale` no longer fails for the speed of the machine it runs on (#1741). The packed separation pass is
  held to a ratio against a scattered gather timed in the same run over the same crowd, in place of a fixed 150 ms.
  It takes about 0.35 of the scattered time and may take 0.8. The ECS core is judged on its best step.
