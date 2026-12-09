### The head and the free hands carried as a person carries them (#1013, #1011)

- **The head** (`ikrig.look_carry`): where no look holds it, the head is
  carried in a person's band of level, CARRY_LEAN_LEAST to CARRY_LEAN_MOST
  forward, eased from wherever the clip draws it. Off while acting, knocked
  down, dead or with the eyes free. Standing, walking, running, stopping and
  after a get-up the head stays between -6.7 and -0.01 degrees of level
  (bound -18.2 to 10) and the neck within 3.7 degrees forward of the chest.
- **The free hands** (`ikrig.hands_carry`): a hand no item or hold owns is
  carried at the wrist within a person's relaxed band, not hanging limp; 0
  degrees past the band in every phase of test_head_carriage.
- No joint faster than the takes' own (28.8 rad/s) plus the easing's (9.2):
  18.3 rad/s at most.
