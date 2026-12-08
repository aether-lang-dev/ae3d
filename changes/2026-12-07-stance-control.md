### Stance control: the stance legs hold height and trunk, and carry the weight through a settling step (`ae3d.physics`, `ae3d.motion`, #1291, #1292)

- **A standing figure's balance is a force, not only a pose.** While it
  stands, the stance legs hold the pelvis's height toward the clip's and
  the trunk's tilt toward the clip pelvis's. While a settling step shifts
  the weight off its foot, they also carry the centre of mass over the
  standing sole. `ae3d.physics` turns that into joint torques along each
  stance leg (`tau = J^T F`, as in Coros et al. 2010), shared by how near
  the centre of mass is over each foot. New calls:
  `physics.ragdoll_set_com_target`, `ragdoll_com_target_on` and
  `ragdoll_set_com_height_only`.
- **Clear owners.** On two feet, where the centre of mass goes stays the
  clip's and the balance's (ankle, hip and step strategies). A level pull
  over the middle of the soles there held the IK rig's first catch step
  back: shoved from behind at 0.9 to 1.1 m/s it fell in 6 of 11.
- **A correction on top of the pose servos**, which still hold the body
  against gravity: the pelvis height at 2 Hz, the trunk's tilt at 2.5 Hz,
  and in a settling step a level spring at 0.5 Hz. It comes back in over
  two steps and goes at once. It is off through a catch step's swing,
  past any step's reach, for 0.4 s after a knocking blow (2.4 m/s and
  up), and while a hand braces on a wall. `AE3D_COM=0` turns it off, for
  comparison.
- **Side staggers fall less by chance** (#1292). Over shove speeds within
  0.05 m/s of the ones `tests/test_stagger.ae` uses (`AE3D_SHOVE_ADD`),
  its side check fails at 2 of 11, not 8, and no side shove fells the
  figure, where 6 did. The 1.5 m/s side stagger still steps on at 2.
- **Measured** against the layer off: `tests/test_settle.ae`'s first
  shove fells 3 of 60, not 4; standing slow on its feet takes 3.5 s in
  all, not 7.5; a foot bearing weight slides 0.39 m at most, not 0.57.
  The new `tests/test_figure_stagger.ae` shoves the motion showcase's
  mannequin from its left at 1.0 to 1.6 m/s: 2 of 13 fall, not 5. It
  costs 1.5 us a figure a step at 16 figures
  (`tests/test_motion_cost.ae`).
- **test_settle reports more:** how far a foot bearing weight slides
  (#1019), split by settling step and standing; the load a settling
  step's foot lifts with (none over 0.2 of the weight); and the load a
  catch step's foot bears as its swing begins (0.43 on average, 88 of
  210 over 0.2, #1271). `SLIDE_TRACE=1` prints each slide with the
  balance's state.
