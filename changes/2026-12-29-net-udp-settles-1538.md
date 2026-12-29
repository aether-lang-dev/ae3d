### `test_net_udp` judges a settled drawing by how far it had to settle (#1538)

- After a gap in its snapshots an object eases back onto its path, 0.1 s to a
  third. The test took it as settled 0.3 s after the gap whatever the gap was:
  0.36 s without a snapshot leaves 2.6 m to go, and 5% of that is not 6 mm. It
  waits for the last half millimetre now.
- Twenty runs over the loopback hub on a virtual clock follow the real one, their
  frames stalled up to 0.2 s at places drawn from the seed.
- `ci.sh` prints the twelve lines before a failed check (three before), where a
  suite says what it measured.
