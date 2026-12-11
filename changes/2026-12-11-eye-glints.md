### Eye adaptation: a sunlit frame's glints no longer hold the exposure down (#1435)

- The adaptation never brightened while more than a quarter of its white budget (0.05% of the frame) was near white. After a glint pulled the exposure down, a sunlit scene's ordinary sparkle (0.06 to 0.12% of the frame) held it there for good, the frame's mean under half its key (Paddock's backlit metering: -0.11 stops to the end, mean 0.085 against 0.195).
- Now the way up is capped by the same law as the way down: half a stop for each halving of the near-white share under the budget, none at it. The frame settles where its white meets the budget; lamps at the budget still hold a night street where it is.
- `test_exposure`: after a glint, a frame at a mean of 0.085 with 0.1% of it glinting comes back to 1.21 (it stayed at 0.25 before). A night street whose lamp glow grows with the exposure rises until its white meets the budget (1.98), and lamps at the budget hold it at 1.
