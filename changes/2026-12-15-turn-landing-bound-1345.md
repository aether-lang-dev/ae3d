### Feet: a turn step asked to land further on lands on time (part of #1345)

- A turn step whose landing is asked anew (the figure's goal moved) was slowed to reach it. A step whose goal moved every frame, such as a figure turning to watch something, was slowed again and again: it stayed in the air for seconds and threw its toe when it came down.
- It now takes the new landing only as far as the step's own time reaches at a turn's toe speed (`replan_need`, bisected in `LAND_HALVINGS` halvings). The step lands when it was going to, and the turn's next step takes the rest.
- plaza_showcase over seeds 4, 7, 17, 21 and 22 (3600 frames): the worst toe throw drops from 7.0 to 4.2 m/s. The foot past the hips' middle goes 129 to 20 mm (seed 22), 147 to 77 (seed 4) and 48 to 8 (seed 7).
- Still open on #1345: a step slowed with no new landing, because its landing is placed relative to a body that turns slowly. On seed 4, a figure turning 3.1 rad after the car kept one foot up 2.05 s. A foot snapped onto a raised surface's top on seed 22 is #1520.
- plaza_showcase's `AE3D_AIRLOG=1` now also prints how long each long step was up when it comes down.
