# Holds: a held weapon as an animation layer

A held weapon is a layer over the gait, as UE5's Lyra weapon locomotion and Unity's layered Animator hold one: the gait plays the whole body, the hold owns the arms (and, aimed, the head's line of sight), and IK only corrects the hands onto the weapon's handles. This note is the design #1184 asks for; #1170 (keep the arms out of the chest) and #1177 (blend in and out without passing through it) are constraints the layer meets by construction, not corrections on top of it. Code: `src/ae3d/items/module.ae` (postures, the weapon's frame), `src/ae3d/ikrig/module.ae` (`hold_solve`, `hold_blend`, `keep_out`, `wrist_range`), `src/ae3d/animator` (masked and additive layers, `running`, `duty`). Measured by `tests/test_hold_pistol.ae` and `tests/test_rifle_ready.ae`.

The engine gives mechanisms; a weapon is handles, a trigger, a sight, a mass and a kind file. Which posture a game asks for, and when, is the game's.

## What UE5 and Unity do, and what ae3d takes

| reference | what it does | ae3d |
|---|---|---|
| Lyra: upper-body slot, per-bone mask (`Layered blend per bone`) | the armed upper body over any gait | `animator.add_layer(.., from, additive=false, ..)`: a take masked under a joint |
| Lyra: aim offsets | the aim turns the trunk and the arms in one pose space | `ikrig.aim_chain`, the trunk aim, `items.aim` |
| Lyra: additive locomotion sway on the upper body | the stride's bounce and turn on held arms | the gait's arm motion added to the held arms (below) |
| Lyra / Unity Animation Rigging: two-bone IK, multi-aim | hands put on the weapon's grips as a correction | `hold_solve`: hand on the handle, elbow by `hold_elbow` |
| inertialization (David Bollo, "Inertialization: High-Performance Animation Transitions in Gears of War", GDC 2018) | transitions that keep each joint's speed | the hold's weight bounded by the joints' speed (below) |

## The stages, in order each step

1. **Posture**, chosen by the gait and the weapon, in `items`:
   - standing or walking, not aimed: the low ready, the muzzle 45 degrees under the aim's line with the arms out as aimed (police handgun courses' low ready, "the barrel at approximately 45 degrees", already `LOW_OUT`);
   - running (the gait's duty factor under one half, `animator.running`: a run is a gait whose feet are each down less than half the cycle, R. McN. Alexander, "The gaits of bipedal and quadrupedal animals", Int. J. Robotics Research 3(2), 1984): the kind's run ready (`gait run low|high`), drawn in toward the chest as far as the arms stay out of it (the compressed ready: "gun near the sternum, muzzle pointed forward", as police instructors teach the high compressed ready). A heavier weapon's arms are slower (`swing_rate`, the arm's moment of inertia with and without it), so it is drawn in further;
   - aimed, standing or moving: the sight line through the dominant eye (below).

   The run's ready is fitted over the gait's cycle, not the one pose the run is at when it is asked (`cycle_sample`: eight poses of the state playing, `animator.state_sample`), with the stage 2 flexion on each (`cycle_fits`), its muzzle `LOW_OUT` under level on the cycle's mean lean; drawn in from the low ready toward the chest's flesh (`fit_run_low`, `nearest_in`). Fitted on one pose, the run's lean and bounce took the support wrist 21 degrees to the thumb (AAOS 20); over the cycle, 13. On the mannequin it comes in only 6% of the 33 cm toward the chest: nearer, the two forearms lie inside each other, as the hold's elbow placement does not yet turn the elbows out for the other arm.
2. **The gait's upper body on the held arms.** The hold is placed on the trunk as the gait moves it (`aim_joint`, the chest), so the trunk's bounce, lean and turn carry the weapon and the arms with it. The gait's own elbow flexion is not thrown away: the clip's elbow bend through the stride is added to the held arm's as a difference from the stride's mean, scaled by the arm's inertia ratio with and without the weapon (`swing_rate`: driven by the same shoulder torque, a pendulum's swing scales as the inverse of its moment of inertia), and the hands kept on the handles by IK after. So the arms flex with the stride, less the heavier the weapon, and never pinned rigid. Built as `items.stride_sway`: the main elbow's bend in the clip (`animator.pose_unheld`) less the mean over the takes playing (`animator.takes_playing`, each take's mean bend over its frames, weighted as they play: an additive's reference is its take's own), times `hold_inertia_ratio` (both arms' when the support hand holds too), moves the weapon's frame along the shoulder-to-grip line by the reach that bend changes (r^2 = a^2 + b^2 + 2ab cos bend), so the main elbow bends by that angle in its own plane and the support hand follows. Moved, not turned: the ready's muzzle angle is the posture's. Weighted by how far the weapon is at either ready; aimed, stage 3's.
3. **Aim.** The weapon's sight line (`sight_line`) is brought to the dominant eye, the eye `EYE_RELIEF` behind the rear sight for a shouldered weapon and on the line for a held-out one; the head turned along it (`look_sight`) and stabilised in the world as the trunk bounces, as people's is (the vestibulo-ocular and vestibulo-collic reflexes hold the gaze in walking and running: T. Pozzo, A. Berthoz and L. Lefort, "Head stabilization during various locomotor tasks in humans", Exp. Brain Res. 82, 1990). Moving, the same: the sight stays on the eye and the arms take the stride.
4. **An armed clip when the content has one.** A kind file may name an armed upper-body take per posture; it is played as a masked layer under the clavicles over the gait, and the hold's IK then only corrects the hands onto the handles (the Lyra and Unity arrangement). Without one, the posture above is the layer.
5. **IK as correction, with the constraints in the solve.** The hand is put on its handle; the elbow is chosen on its circle about the shoulder-to-wrist line (`hold_elbow`) under two constraints, both read from people: the arm no deeper in the trunk's flesh than the takes' own hanging arms go (`keep_out`, the trunk being the vertices bound to the pelvis subtree less the arms, legs and head, #1170), and the wrist within the American Academy of Orthopaedic Surgeons' range (flexion 80, extension 70, radial 20, ulnar 30 degrees, as an ellipse, J. J. Crisco et al., J. Biomech. 2011; read by the ISB joint coordinate system, G. Wu et al., J. Biomech. 38, 2005). The girdle comes forward (clavicle protraction) only where no elbow on the circle clears the trunk.

## Blending in and out

The layer comes on and goes off by a weight on the hands' spring (`SETTLE`). Two rules make the path right by construction:
- **Blend where the hold places the arm, not the arm's joints.** The wrist goes round the shoulder from the clip's to the hold's (direction slerped, reach between the two), the hand's turn slerped, the elbow's way off the line carried from the clip's to the hold's, the girdle by the same weight; the arm solved on that. A joint-by-joint slerp from a swinging run arm to a hold across the chest passes through the pectoral (#1177).
- **The weight no faster than the joints may go.** A spring's weight moves at a rate fixed by its stiffness whatever the arm has to travel; how fast the joints then turn depends on the path. The weight is advanced each step only as far as keeps every arm joint (clavicle, upper arm, forearm, hand) within the fastest any of the figure's own takes turns an arm joint (`metrics.animator_fastest`, the content's people), found by halving the step. A short move comes on at the spring's pace; a long one takes longer, as a person's longer reach does (reach duration grows with distance: P. M. Fitts, J. Exp. Psychol. 47, 1954). Going off, the same: the layer lets go no faster than the arm can follow.

## Measured

`tests/test_hold_pistol.ae` runs stand, walk, stop, run, stop, turn, aimed walk, aimed stand, the two readies and lowered, on two figures:
- the arms no deeper in the trunk than the empty hands' on the same takes, in every phase and through every blend;
- no arm joint faster than the takes' fastest;
- each wrist within the AAOS range, each elbow under 150 degrees;
- the postures' angles and the support hand within 5 mm of its grip;
- the elbow's flexion range through a run cycle with the gun, against the run take's own (the person's free arm) times the inertia ratio;
- aimed, standing and walking: the sight line through the eye (its distance off the line) and the gun's distance from the eye (printed without a bound until stage 3 is built: 0.3 cm off the line, the rear sight 37.4 cm ahead of the eye).

After `keep_out` swivels a held elbow out of the trunk, the elbow's spring goes on from where it is drawn: going on from its own place, it lagged back into the trunk each step and was swivelled out again, 4.2 cm in one step from the low ready to the high.
