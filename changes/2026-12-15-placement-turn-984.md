### Character: a placement turn onto a slot is quicker (#984)

- A figure turning on a slot to face its way turned on the free turn's facing spring (0.2 s half-life) with its feet stepping at 2.6 m/s at the toe. A half turn took 2.42 s and a quarter 1.62 (Paddock's jack man).
- While it turns into place (`mover.placing`), its facing turns on `PLACE_HALF_LIFE` (0.12 s), and a placement turn's steps go at `TURN_KEEP_TOE_SPEED` 3.2 m/s. People turn 180 degrees standing in 1.5 to 3 s (Khobkhun et al. 2023).
- A half turn now takes 1.82 s and a quarter 1.15 (jack man); test_use's humanoid 1.72 and 1.13. Free turns keep their 0.2 s spring: at 0.12 s, test_turn_spot's turns failed 2 checks.
