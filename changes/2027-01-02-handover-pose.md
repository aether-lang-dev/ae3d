### Crowd handover

- Skip an in-place blend at its destination and read or apply each
  joint through one checked transform row (#2311). The Windows quick
  build's median handover cost on 24 threads fell from 1.136 to 1.097
  times the cost of the same walk. Two single-thread runs in alternating
  order averaged 1,857 and 1,796 microseconds per person before and after.
  The 1.25 limit and the replay checks are unchanged.
