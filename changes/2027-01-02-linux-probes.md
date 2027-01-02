### Linux CI workload

- Leave room for the ray probes on the first Linux suite worker (#1317).
  Move GPU signal to the second and far impostor to the third. Together
  they took 459 seconds on the first worker in run 53282443040, where
  the CI step ran out of time after validation.
