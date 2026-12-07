### Stance control: the stance legs carry the centre of mass (`ae3d.physics`, `ae3d.motion`, #1291, #1292)

- **A standing figure's balance is a force, not only a pose.** While it
  stands, the stance legs carry the centre of mass toward where
  `ae3d.motion` wants it: over the middle of the soles, or over the
  standing sole while a settling step shifts the weight. `ae3d.physics`
  turns that into joint torques along each stance leg (`tau = J^T F`, as
  in Coros et al. 2010), shared by how near the centre of mass is over
  each foot. The stance hips hold the trunk's tilt. New calls:
  `physics.ragdoll_set_com_target`, `ragdoll_com_target_on` and
  `ragdoll_set_com_height_only`.
- **A correction on top of the pose servos**, which still hold the body
  against gravity. The layer adds a level spring (0.5 Hz), a spring on
  the pelvis height (2 Hz) and the trunk's tilt (2.5 Hz). Between a
  stagger's catch steps it holds only the height and the trunk; during a
  step's swing it is off. `AE3D_COM=0` turns it off, for comparison.
- **Side staggers no longer stand or fall by chance** (#1292). The side
  check in `tests/test_stagger.ae` failed at 8 of 11 shove speeds within
  0.05 m/s of the ones it uses; it now passes at all 11.
  `AE3D_SHOVE_ADD` sweeps it.
- **Measured** against the layer off: `tests/test_settle.ae`'s first
  shove fells 1 of 60, not 4, and the worst lean at rest is 0.288 rad,
  not 0.357. The new `tests/test_figure_stagger.ae` shoves the motion
  showcase's mannequin from its left at 1.0 to 1.6 m/s: 1 of 13 falls,
  not 5. In the showcase over ten cycles, the side-shoved figure falls 0
  times, not 2. It costs 0.8 us a figure a step at 32 figures
  (`tests/test_motion_cost.ae`).
- **test_settle reports more:** how far a foot bearing weight slides
  (0.358 m at most, 0.566 with the layer off; #1019), split by settling
  step and standing, and the load a settling step's foot lifts with
  (#1271). `SLIDE_TRACE=1` prints each slide with the balance's state.
