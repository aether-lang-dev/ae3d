# IK: ikrig

`ae3d.ikrig` is the animator's last word on a pose before it is drawn: the clip said where the limbs go, the world says where they can. In the animator's order: feet, the trunk's aim, the whole body, hands, look. Each solve works on poses in the rig's space and writes nothing to the figure itself. The program is [`examples/docs/ik.ae`](../../examples/docs/ik.ae). Issue: #857.

## Feet on any ground

<!-- example: examples/docs/ik.ae#feet -->
```aether
f = ikrig.feet_new(r, o)
ikrig.feet_ground_physics(f, physics.of(e))            // soles traced on the static world, not a flat floor
ikrig.feet_set_steps(f, true)                          // a turn on the spot is stepped, one foot at a time
animator.set_feet(a, f)                                // the animator's now, freed with it
```

What the feet do each step:
- **Trace the soles.** Each sole at its heel, its pad and its toe, where the IK puts the foot (not where the clip has it), by a ray from 0.6 m over it looking 1.6 m down (`LOOK_UP`, `LOOK_DOWN`), ground steeper than 50 degrees passed over (`STAND_UP`, its cosine 0.64: taken as ground, the rounded flank of a seat log 53 degrees steep stood a heel for 0.2 s, #934). One surface under a foot is a plane it is laid on, its ankle stood off along the normal; an edge under it is a stair's, the foot level on the higher side and rested on the edge's corner, found by halving. A foot in the air looks a foot's length ahead for an edge its toe would meet.
- **Read the ground by where the foot came from** (`physics.ground_below_from`, #1083). A sole inside a thin solid over a gap (a ramp's 0.1 m slab) is ambiguous: pressed in from its top, or risen into its underside from the floor under it. The feet pass the height of the ground each foot stood over last frame, and a point that came from the slab's underside or over it stands on the slab however deep it is; one that came from under it is read as before, nearer the underside from under it, nearer the top through its side. Read by the nearer side alone, a toe pressed past the middle of the plaza ramp's slab took the floor under it and stood 37 to 51 mm inside the ramp. The query is the physics' own ([physics.md](../physics.md#the-ground-under-a-point)):

<!-- example: examples/docs/ik.ae#ground -->
```aether
slab = engine.object(e, "Slab", null)                  // a 0.1 m slab 8 cm over the floor, 5 m to the side
behaviour.object_set_position(slab, core.vec3(5.0, 0.13, 0.0))
physics.box_collider(slab, core.vec3(1.0, 0.05, 1.0), physics.material(0.8, 0.0))
engine.update(e, STEP)
deep = core.vec3(5.0, 0.12, 0.0)                       // 6 cm into its top, nearer its underside
pressed = physics.ground_below_from(physics.of(e), deep, 0.18, 0.6, 1.6, ikrig.STAND_UP, null)   // come from its top
risen = physics.ground_below_from(physics.of(e), deep, 0.0, 0.6, 1.6, ikrig.STAND_UP, null)      // come from the floor under it
```

- **Lock a foot that bears the body** (#1047). Each foot's share of the weight is read from the take's pose in static equilibrium: the centre of mass from the pose (each part weighed and placed along its bone as de Leva 1996 has it, the table `ae3d.physics` weighs a ragdoll by), the support from each foot the take has down and any knee, elbow, hand, pelvis, chest or head within its flesh of the ground, and the least-norm shares that sum to 1 with no moment about the centre of mass, none under 0. A foot is locked only while its share is more than its own leg weighs (`BEAR_SHARE`, 0.1986 of the body: thigh, shank and foot). Standing, walking and running, with the feet the only parts down, both are whole. A body lying, kneeling, sitting or getting up touches the floor with its feet without standing on them, and its takes slide them: locked there, a leg whipped as the lock let go (a thigh at 15.6 rad/s against its take's 5.4, #1046).
- **Hold the point drawn** (#1063). A foot is locked where it came down, on its heel's strike first and on its toe's tip once the take rolls onto it (the heel rocker). The lock holds the point as drawn, the foot laid on the slope it stood on, and the ankle is placed off that point by the foot's laid offset, so a foot on a slope or an edge keeps its point as the take rolls over it; placed by the clip's flat offsets instead, a push-off up a 20 degree ramp put its ankle back 21 to 62 mm until the leg could not reach. A heel coming down over a drop (the ground under it lower than under the toe by more than `SAME_PLANE`, 1 cm) is held on its toe's tip instead, as on a stair's nosing. The ground under a foot is read at its heel, pad and toe as the foot is held turned, not as its clip has it: a turn in place steps a foot on its own heading, and read on the idle clip's, a step off a kerb's top, the foot 1.2 rad off the clip's, read its toe over the road while it was still over the kerb, came down to the road and slid its toe 24 cm along the kerb's top (#1316, test_feet_edges walk 21). A toe lock the clip rocks back onto its heel goes back to the heel (#952). When the leg cannot reach as the body passes, the heel peels up about the toe instead of sliding (foot roll, as in Unreal's leg IK). A peel let out as the foot lifts turns about the toe's tip where the clip draws it, its held yaw turned in, not about the toe's straight-ahead point: at a wall's side, 10 degrees off at 2.2 m/s, the toe skated 11.37 mm and now 2.17 (1.6 m/s: 4.38 to 0.48, #1324). The peel turns the foot about its own sideways axis, the line across the foot at its toe tip on the foot's held heading (the body's heading turned by the foot's held turn), and always the way that lifts the heel. Taken from the body's heading alone, a body turning over a planted foot swung the axis off the foot: a quarter turn round, the axis lay along the foot, the peel went the wrong way and the ankle dropped 3.6 cm in a frame (137 rad/s); half round, the held toe slid 17 mm (#1311). Read from the drawn ankle-to-tip line instead, a get-up's half-laid foot gave a line its peel was not about, and two bodies getting up side by side pressed 1.5 cm into each other (test_get_up_pair). A turn in place re-planned while a foot is still in the air carries on from where the foot is: the rest of the step is eased from the share already covered (`again_share`) and given the time its fastest part needs at the toe speed (`again_fastest`), so a step asked to turn further mid-swing does not jump (#1318). A foot that catches the ground while its step is still planned counts as moved, so the plan is laid again from where it landed rather than holding the old target (#1319, seed 7 person 12). A foot a slip step has just set down is held again at once, as one `lock_crossed` let go is: left to a blend that had it 31 to 69% down (under `LOCK_AGAIN`), a walker stopped dead in one axis had its toe dragged 122 mm in six frames (plaza seed 8, #1323). Let go over 0.15 s (`RELEASE`) once the take lifts it, laid off the slope it stood on over the same time, not dropped off it in a frame (#1093). Going from the heel to the toe's tip, the lock is set on the tip as drawn, its toes bent up by `toes_flat`, not where the take has it straight: the drawn tip lies back by h (1 - cos b) + v sin b for a bend b, h and v the tip's reach off the ball along and up (#1436; `test_feet_edges` walk 16, 0.62 mm). A stand step chasing where the clip has the foot goes as fast as the clip's own foot plus `TURN_TOE_SPEED`, not `TURN_TOE_SPEED` alone, so a foot the clip carries faster keeps up and does not pop (#1171).
- **Hold a toe its takes disagree on** (the toe split). Gaits blended at a pace where their stances differ (a jog's longer stance under a sprint's) say the foot is up while the tip they draw still pushes off the floor. A foot locked on its tip is let go when the clip lifts that tip 3 mm off its floor (`TOE_OFF`), and only while the tip stays within 1 cm of where it was as the takes' say-so ran out (`TOE_SLIDE`), not as soon as the weight saying down drops under a half (let go there, the tip slid along the floor) nor until the last take with any weight lifts it (held so, the plaza's walkers kept a toe 4 frames into the swing and threw it 3.6 m/s over the clip to catch up, #972). Open: such a held tip is read by the feet's ground follow as a swing and lifted 25 to 40 mm in a frame (#1104), and a lock let go drops the sole's down in one frame (#1130).
- **Land where it touches** (#1039, #1093). A foot is down by its lowest sole, heel to pad to toe, with any edge's corner, read over the ground under each of those points, not over the ground under the ankle; on a slope its tilt is eased in as the take comes down from where it touched, turned about the held point. A foot not yet held is laid onto the slope about the point that touches, its heel or its ball, not about its ankle: that point stays over the ground where it came down and the ankle goes over it. Laid about its ankle all at once in the frame it landed, a heel 10 cm under its ankle coming down on the plaza ramp's 10 degree slope across its way was carried 17.4 mm sideways and caught there (seed 6 on aephysics f04a91a4); on main's aephysics, the car plaza's seed 8 went from 17.42 mm to 0.63 at worst, and every other seed is unchanged (#1667, #1678).
- **Brake the touchdown** (#1081, #1103). A foot not held whose drawn sole comes within 5 mm of the ground under it (`ON_GROUND`), or stays there, goes no further over the ground that step, braked at the point that comes down (heel or toe's tip); the offset is handed to its lock as it is caught and eased out in the air (`AIM_DRIFT`). Before, a swing crossed its last 5 mm still going 0.3 to 0.4 m/s and was stopped dead on the step it landed, so a frame drawn between two steps saw a toe on the ground still moving. A slip's step past its lift's middle whose sole is within `ON_GROUND` of the ground is set down there, on the part of its sole that came down: a toe coming down onto a higher tread mid-step slid along it.
- **Lower the pelvis** by what the lower foot and each leg's reach need, on a spring, no faster than 0.6 m/s while the figure stands (`STAND_DROP_SPEED`, the retired feet module's `PELVIS_SPEED`), so ground falling away under a standing foot never snaps the body down.
- **Solve each leg as a limb** (below), its reach eased off from 0.97 of its length (`SOFT_FROM`, or the clip's own stretch where that is straighter), so a knee slows into straight instead of snapping the last few degrees in a frame.
- **Put the foot on the ground by the lowest point of its sole** after the leg is solved, its toes bent up at the ball until they are out of it: the walk's own clip, rolled off its toes, put them 29 mm into the floor. The bend changes no faster than `TOE_RATE` (12 rad/s, under the gaits' own fastest at the ball, 14.7) either way, and the foot's lift is still what the ground asks of the unbounded bend (#1017). Bent each frame to what the ground asked, a toe went 0.67 to 1.4 rad in a frame. With the bound, test_knockdowns' worst joint past the gaits' own fastest back to locomotion fell from 6.53 to 4.33 rad/s, with every other measure unchanged; plaza seed 6's fastest walking joint fell from 75.3 to 58.1 rad/s, and its get-up's ball_r flick (22.7 rad/s past the take's own) is gone. Lifting the foot by what the bound left turned its ankle instead, so the lift is unchanged. A foot held on its toe beside a taller face (a kerb) keeps the ground it was planted on while its toe is drawn below that top and within 5 mm of the face, however far in a bent toe is read (#1736).
- **Keep the pelvis inside the foot it stands on** (`sway_kept`, #1515, #1754): a person on one foot holds the pelvis to the inner side of it (Winter 1995). A body coming over a held foot faster than 0.1 m/s steps it off (`lock_crossed`); slower than that, or with the lock within 2 cm of its clip's, the pelvis is held 2 mm inside the drawn ankle instead, by 2 cm at most and no faster than 0.15 m/s. Over 96 car-plaza layouts, walkers the car never struck cross their feet over 5 mm 32 times where they did 66.
- **Step on the spot** (`feet_set_steps`, #827, #984): a planted foot keeps its heading as the body turns above it; turned past what it can twist, it is lifted and set down where the take has it, in one pivot on a ball up to about 180 degrees, the eyes, chest and hips leading. A turn whose hips cannot go round that ball (its capsule held back on the arc by a person standing there or a wall, `feet_turn_block`, #1308) goes on as a placement turn: the hips kept on their place, the feet stepped round them. A placement turn's steps alternate, each foot landing at most 1.4 rad (`TURN_KEEP_STEP`, twice `TURN_REACH`) round past the other, the other foot first: a turn up to 80 degrees takes two steps and a half turn three (#1489). The exception is the foot the hips would carry over their middle if they turned round their place with both feet still, each foot only as far as the hips go over it while the other steps (`keep_crossed`, read once as the turn begins). That foot steps first once the hips lead it, as people step it (#1645). From a hurried run's stop, with the left foot 12 cm behind the hips and 8 cm out, a quarter turn to the right stepped the right foot first by heading. The hips then turned over the planted left foot and carried it 55 mm past their middle. Now it stays at -6.3 mm, as every other run in test_use does. Read over the whole turn and stepped at once, a quarter turn from the idle stance stepped its back foot before the head and hips led and went 24 to 48 degrees off the mover's simulation of it (test_turn_spot's placing turns). On main, half turns beside a person standing crossed the feet up to 413 mm and turned a joint 21.5 rad/s; blocked, no foot crosses and the fastest joint is 10.1 rad/s (test_character_walls, 16 bearings and ways round). A turn re-asked mid-turn to the other way round keeps the way it was going while the new way is within 30 degrees of behind (`TURN_WAY_KEPT`), and a foot already in the air finishes its step the way it set off (`step_sign`): read with the new way, the step's own back and landing offsets flipped sign and the toe was thrown at up to 24.5 m/s; a foot in the air is no turn's pivot either. Re-asked from 135 degrees to face -75 at 0.2 to 0.8 s and the mirror, the toe moves at most 1.39 m/s (test_turn_spot, #1309). A figure that sets off walking mid-turn (a matched gait drops the turn) does not carry the turn's step on: one still rising is not taken, the gait's clip stepping that foot as a person sets off from standing, and one already travelling lands where it was going then, fixed on the ground (`step_goal`), set off again for nothing. A foot in its step's travel keeps a swing's whole clearance (`SWING_CLEAR`) whatever its take has it doing: under a walk that had it down and rolling onto its toe, its toe was pitched onto the floor and carried along it. Over 60 turns of 1.2 to 2.6 rad asked to walk 0 to 9 frames after the step lifts, the worst toe skate fell from 38.7 to 4.8 mm and the feet crossed in 1 case, not 23 (#1472). A slip's step keeps that clearance over its travel too: a runner turned back toward a walk, its body carried over a foot still in push-off, had the lock let go as a slip (`lock_crossed`), and its take rolled the toe back onto the floor mid-step, where the lock caught it on the airborne heel. The car plaza's unstruck walkers went from 5.4 to 7.7 mm of toe skating on seeds 1, 3, 5, 6 and 9 to 0.5 to 4.5 mm, and test_slowing_turns' runner turned 105 to 150 degrees from 5.1 to 11.6 mm to 0.5 (#1636). A lock let go more than 4 mm from where its clip has the foot (`RELEASE_SLIDE`) is lifted across as a shuffle, not only past 30 mm (`STEP_FAR`): eased along the floor, a walker setting off from still had its toe carried 13.3 mm over the floor a few millimetres up as the clip's clearance rose (the car plaza's seed 2 under aephysics 4e19e270, person 18). Now that seed's worst is 1.2 mm (#1666).
- **Cut a stride** (`feet_set_stride`, as Unreal's animation warping): each step nearer the hips along the way the figure faces, the take's cadence kept, so steps fit a stair's treads.
- **Stand on a stance** (`feet_set_stance`, `feet_set_stance_by`, `feet_set_stance_ease`): a stop brings each foot to the stand's stance by its last step ([character.md](character.md#starts-and-stops)). Let go (`feet_clear_stance`), what the stance moved and turned each foot by fades out as an inertialization's offset does (Bollo, GDC 2018): the warp over the ground, and each foot's and ball's turn off its clip's in its parent's frame, over the time a release takes to carry the toe that far (at least 0.15 s). A stance set or let go again while one fades starts from the foot as drawn, the fade in it. Cut at once, a foot turned back to its clip's in a frame threw its toe 10.3 m/s (#1388), and a second release dropped the first one's fade, a foot jumping 40 cm. A stance set in the same frame as one is let go (a stop on its loop handed to its stop take, or its stop timed again) starts the fade from what the foot was drawn with less what the new stance gives it: faded from the whole of the old one on top of the new, a planted foot turned 1.09 rad in a frame (#1752). The same fade carries a foot whose place moved only because the stop's resting point did (`stance_fade_jump`): asked on again during its stop, a walker's rest went from 6 cm to 54 cm ahead in a frame, and its lifted foot was carried 49 cm with it (#1164). Faded as a released stance is, its drawn ankle moved 4 to 5 cm a frame there, a step's pace. `feet_set_stance_swing` says how far each foot is through its swing, and the foot turns to the stance over it rather than at its contact (#1735), through a stop take's last swing too, its ankle lowered as it is turned flat. A foot in the air whose gap is then stepped starts that step from its height (`slip_rise`, #1749).

The figure's object stepping up a stair at once leaves the feet and the pelvis where they were in the world, eased to their new heights from there.

## Limbs and chains

- **Two-bone limbs** (`leg_limb`, `arm_limb`, `limb_solve`): a knee or an elbow bends the way its clip bends it off the clip's own hip-to-foot line, turned onto the line to its target; measured off that new line, a knee whose foot a lock held caved in 33 degrees, and bent by the thigh's twist alone it swung out 90. The hinge's axis is read off the rest pose in the upper bone's own frame, so it turns with the thigh's twist and a straight knee never flips. No knee or elbow bends past 150 degrees (`KNEE_MOST`, `ELBOW_MOST`, 2.618 rad), a knee never bends backward, and a target nearer than the joint lets the end come is reached as near as it comes. Of the twist the end's turn asks beyond the clip's, the forearm takes half (`ARM_TWIST`).
- **Chains** (`chain_solve`): FABRIK (Andreas Aristidou and Joan Lasenby, "FABRIK: A fast, iterative solver for the Inverse Kinematics problem", Graphical Models 73(5), 2011) over any parent chain, a spine's or a tail's, each joint held within a cone of the pose's own bend.

<!-- example: examples/docs/ik.ae#limb -->
```aether
leg = ikrig.leg_limb(r, 0)                             // the left leg: thigh, calf, foot
p = pose.new(r)
pose.copy(r, animator.pose_now(a), p)
pose.world(r, p, w)
foot = pose.human(r, pose.FOOT_L)
ankle = pose.translation(w, foot)                      // the rig's space
ankle = core.v3_add(ankle, ikrig.dir_to_rig(r, core.vec3(0.0, 0.2, 0.0)))   // 20 cm up the ground's up
reached = ikrig.limb_solve(leg, r, p, w, ankle, pose.rotation(w, foot))     // the foot kept as it was turned
```

## The whole body, aim, look, hands

<!-- example: examples/docs/ik.ae#body -->
```aether
b = ikrig.body_new(r)
animator.set_body(a, b)
low = core.v3_add(core.vec3(0.0, 0.4, 0.0), core.v3_mul(ahead, 0.6))
ikrig.body_set(b, ikrig.BODY_HAND_L, low, 1.0)         // low and ahead: the spine bends, then the hips
```

- **The whole body** (`body_new`, `body_set`, `animator.set_body`): four ends with points and weights. What the hands cannot reach from the shoulders bends the spine toward them (a chain from the pelvis to the chest, within `SPINE_CONE` 0.35 rad a joint), what is still out of reach moves the pelvis as far as the held feet let it, then each limb is solved onto its point.
- **A hold low and ahead** (#1760) is bent to at the hips and the knees, not by the spine alone. The trunk's turn is shared by the pelvis turning over the thighs (0.48 of it, to 1.21 rad) and the lower back, and the hips go back so that the weight stays over the feet. `ikrig.body_crouch(b, share)` says how much the knees take instead: 0 stoops over nearly straight legs, 1 squats, 0.3 unless said. Both hands to a hold 0.55 m up and 0.45 m ahead, the rigify figure:

| the knees' share | the trunk from upright | the pelvis turned | the more bent knee | the hips down |
|---|---|---|---|---|
| before #1760 | 32 degrees | 1 degree | 147 degrees | 608 mm (the pelvis) |
| 0 | 90 | 60 | 57 | 76 mm |
| 0.2 | 70 | 40 | 85 | 192 mm |
| 0.3 | 61 | 33 | 102 | 283 mm |
| 0.5 | 49 | 24 | 121 | 403 mm |


<!-- example: examples/docs/ik.ae#aim -->
```aether
target = core.v3_add(core.vec3(0.0, 2.0, 0.0), core.v3_mul(ahead, 10.0))
animator.aim_at(a, target, 1.0)                        // the chest's forward turned onto a point, shared up the spine
animator.look_at(a, target, 1.0)                       // and the head onto it, within its limits
```

- **Aim** (`animator.aim_at`, `ikrig.aim_set_line`): a line held on the chest (a rifle's, from its butt; the chest's forward by default) turned onto a point, at most 1.2 rad (`AIM_MOST`), the turn shared up the spine. Hands held on a joint go on the rifle where the aim put it in the same solve.
- **Look** (`animator.look_at`, `look_off`; `character.look`): the head's forward turned onto a point within 1.3 rad either side of the way the figure faces (`LOOK_YAW_MOST`), 0.6 up and 0.8 down, turning toward a new way at no more than 5 rad/s (`LOOK_TURN`) for the whole turn; past the side's limit it lets go over 0.6 rad (`LOOK_FADE`), so a point behind is not looked at. The chest, the neck and the head share it. The eyes lead and the head turns 0.07 s after them (`HEAD_LAG`; 50 to 100 ms in people: Zangemeister and Stark 1982, Freedman 2008, as the code cites them), the eyes turning up to 0.7 rad from the head's way (`EYE_RANGE`; an eye's own range is 35 to 45 degrees). The retired `ae3d.lookat` did this on bones; `tests/test_lookat.ae` holds the animator's look to its numbers.

<!-- example: examples/docs/ik.ae#hands -->
```aether
h = ikrig.hands_new(r)
animator.set_hands(a, h)
grip = core.v3_add(core.vec3(0.0, 1.1, 0.0), core.v3_mul(ahead, 0.4))
ikrig.hands_set(h, 1, grip, 1.0)                       // the right hand (1) on a grip in the world, 40 cm ahead
```

- **Hands** (`hands_new`, `hands_set`, `hands_set_on`): hands on grips in the world, or held on a joint (`hands_set_on`: a rifle on the aimed chest), the fingers wrapped round a handle (`hands_wrap`), an index on a trigger (`hands_trigger`). A load in the hands (`hands_load`) leans the trunk away from it and slows the character ([character.md](character.md)). A held hand's wrist can be kept straight (`hands_wrist_neutral`), a hold fitted to the wrist's easy range and the arm's room before it is placed (`hands_hold_fit`), and an elbow swivelled out of the trunk's flesh; `ae3d.items` asks for these to hold a thing by its handles ([items.md](items.md)).

## What it is held to

`test_anim_pipeline` (2026-11-19, `bea4c991`):

| | measured | held to |
|---|---|---|
| a planted toe's slide, feet locked, 1 / 2 / 4 / 6 / 8 m/s (the same with no IK) | 0.45 / 0.12 / 0.41 / 0.73 / 4.39 mm (13 / 20 / 33 / 26 / 53 mm) | 5 mm |
| one foot over a 10 cm block: its sole, the other's, the fastest turn getting there | +100.6 mm, 0.002 mm, 4.4 degrees a step | 5 mm, 5 mm, 6 degrees |
| turned 90 and 180 degrees on the spot: steps; a planted toe's slide; a step's lift | 1 step each; 2.9 to 3.1 mm; 54 mm | one step; 5 mm; 30 mm or more |
| turning: a foot past the hips' middle | never (4.7 cm short of it at worst) | never |
| walking with a bowl: each hand off its grip; the elbows | 2.0 mm; 122 to 159 degrees | 5 mm; within the limits |
| a 6 kg parcel in two hands: each palm off its hold; the trunk's lean back | 0.16 mm; 5.35 to 5.40 degrees | 5 mm |

`test_ik_constraints` (the Rigify mannequin, 22 checks; 2026-11-30, `83958b0e`):

| | measured | held to |
|---|---|---|
| walk, jog, crouch and idle, feet locked, hands on a bowl: the most a knee and an elbow bend; a knee behind straight | 133 and 150 degrees; 0 mm | 150 degrees; 1 mm |
| a hand asked to its own shoulder, a foot to its hip: the elbow, the knee | 150, 150 degrees | stopped at 150 |
| a hand turned 90 degrees about its forearm: off its grip; what the wrist took | 3.3e-5 mm; 44.3 degrees | 5 mm; 40 to 50 degrees |
| a FABRIK spine bowing the head 10 cm forward and 2 down: off the point; the bones' lengths | 0.51 mm; 1.8e-13 mm | 1 mm; 0.01 mm |
| a hand 15 cm past its arm's length, the whole body reaching: off the point; at half weight off half way; the feet | 1.0e-6 mm; 1.2e-7 mm; 4e-13 mm | 5 mm; 5 mm; 1 mm |
| a rifle aimed 40 degrees right and 15 up at 10 m: the barrel; the hands off their grips; the elbows | 0.15 degrees; 0.0023 mm; 123 degrees | 1 degree; 5 mm; 150 |
| two bones swept over 1,600 targets: the bones' lengths; the most bend | 2.8e-13 mm; 150 degrees | |
| walking on flat ground: a sole into the floor, the walk alone and with ikrig | 29.0 mm and 0.0075 mm | 5 mm |
| five 0.2 m stairs a step deep, up and down: a planted sole off; a sole into it; the knees | 2.18 mm; 0.0075 mm; 117 degrees | 1 cm; 5 mm; 150 |
| five 0.2 m stairs 0.3 m deep, the stride cut to 0.40: the same | 1.94 mm; 1.94 mm; 127 degrees | 1 cm; 5 mm; 150 |
| a 20 degree ramp up and down at 0.7 of the stride: a foot down's sole off it; into it; a flat foot's heel and pad off the clip's heights | 0.34 mm; 0.0075 mm; 0.56 mm | 1 cm; 5 mm; 5 mm |

**On hard ground.** `tests/test_feet_edges.ae` (#977) walks the UE5 mannequin on 100STYLE's gaits with its capsule over the plaza's own kerb, steps, deck and ramp, as `tools/plaza_showcase.ae` builds them, 4 s a walk at angles and offsets that put a sole half over an edge and a toe over a drop. Every walk is held to no sole 5 mm into the ground or a solid, no toe sliding 5 mm in a stance, no foot 5 mm past the hips' middle and no toe thrown 1.5 m/s faster than its clip; the fastest joint is held to the gaits' own plus a fifth along the kerb's near side and up the steps only, and at the other edges with `AE3D_EDGES_ALL=1` (#977, not met yet). On 2026-11-30 at `83958b0e`, 77 of its 79 checks pass:

| walk | a sole into the ground | a toe's slide | the fastest joint (the gaits' own 14.66 rad/s) |
|---|---|---|---|
| across the kerb square, at 30 degrees, running at 45 | 0.001, 0.001, 0.00002 mm | 1.30, 0.48, 0.91 mm | 18.0, 20.1, 25.9 rad/s |
| along the kerb: its middle on the edge, a foot's width before it, over it, along its top over the drop | 0.001, 0.001, 0.001, 0.43 mm | 4.23, 0.47, 0.48, 0.43 mm | 16.7, 11.2, 13.4, 59.4 rad/s |
| up the steps, down them, up them at 40 degrees | 0.0008, 0.0009, 0.001 mm | 0.48, 0.86, 0.43 mm | 16.4, 45.2, 15.6 rad/s |
| up the ramp over its lip, along its open side, off its side, onto it from its side | 0.001, 0.001, 0.0007, 25.5 mm | 2.71, 4.03, 1.30, 1.41 mm | 13.6, 16.4, 78.2, 31.3 rad/s |
| along the steps' open side into the deck's face (walk 10) | 3.95 mm | 6.41 mm, fails (#1131) | 84.2 rad/s |
| standing at the kerb with its toes over the edge, then setting off along it (walk 20) | 0.001 mm | 51.5 mm, fails (#1012) | 22.4 rad/s |

Walk 10's 6.41 mm is a slip step rising onto a tread with its heel scraping the tread's top (#1131); walk 20's is the start turning the figure over feet planted half on the kerb (#1012). Stepping onto the ramp from its side (walk 17), a swing reads the faces along its way ahead every 6 cm up to a step's height and is carried up for the top past them (#1051): its fastest joint 13.5 rad/s.

`tests/test_humanoid.ae` on its capsule, 2026-11-30 at `83958b0e`: up and down five 0.2 m stairs a sole 0.001 mm into them and a planted toe sliding 1.76 mm; over a 20 degree ramp 0.003 mm and 2.67 mm (bounds 5 mm; [character.md](character.md#the-character)). `tests/test_feet_slab.ae` holds the slab's ground read and walkers up the plaza's ramp onto its stretch over a gap ([physics.md](../physics.md#the-ground-under-a-point)). `tests/test_frame_rates.ae` holds the touchdown at every frame rate ([README.md](README.md#a-frame-through-the-layers)).

The retired feet and look modules' numbers, which the ikrig feet and the animator's look are held to (each as written into the docs at the commit named):
- `tests/test_feet.ae` (the Rigify mannequin, no window): on a 15 degree slope across the stance each sole within 2.7 mm of it, the pelvis down 4.3 cm for the lower foot; stood on a 20 cm kerb with the plank under its other foot taken away, that foot reaches the road and the pelvis comes down 20 cm at 1 cm a frame at most (on the spring alone, 3.6 cm a frame) (`7909fb52`, 2026-11-18).
- `tests/test_character_walls.ae` (#1180): walking off a 0.15 m deck's edge and up onto it from eight starts, the pelvis's height moves at most 54 mm in a frame off it (150 before: the capsule drops the step's height in a frame, the drop is raised by as much to keep the pelvis where it was, and was then held to the clip's height in the next frame) and 13.6 mm onto it. The drop is now let down from where the step carried it (`drop_top`), within reach of every foot on the ground. Over the car plaza's 30 seeds the pelvis jumps over 5 cm in a frame went from 143 to 6 on seeds 1 to 6; toe skating at worst 143.6 to 28.9 mm, the fastest joint 88.5 to 65.0 rad/s, flicker 0.65 to 0.52 rad on the mean. The 54 mm left is the leading foot finding the lower ground late (#1350).
- Stepping off an edge at speed (#1416): the steering reads ledges along two more lines beside its path (0.7 of the capsule's radius off it), so a walker running onto the ramp from its side sees the edge and eases down it instead of sliding up along it. A swing reaches for the ground it will land on (its clip's next footfall, `feet_set_footfall`, carried on by the figure's travel), so the pelvis comes down through the swing. And a swing comes down onto lower ground no faster than 2.5 m/s (`SWING_FALL_MOST`): on its spring alone it dropped 10 cm a frame as the capsule stepped down under it. test_feet_edges against main: walk 16 off the ramp's side 17.0 to 16.0 rad/s, walk 23 running onto the ramp 20.3 to 20.1 rad/s and on to 10.06 m (it stopped at 7.19 m), walk 24 38.4 to 34.8, walk 1 20.1 to 17.8; walk 16's toe slides 3.90 mm where it slid 0.48 (#1436).
- `tests/test_hips_writers.ae`: walking on a 10 degree slope across its way, stopping and setting off every second for 12 s, standing at the end of each second the pelvis, less the drop, is where it was the second before to 0.6 mm (`7909fb52`, 2026-11-18).
- `tests/test_lookat.ae` (the box man's idle beside a twin with no look): a point 31 degrees aside faced to 0.29 degrees; a point 86 degrees aside holds the way at 1.3 rad; the head turns 5.6 degrees a frame at most, the clip included; cleared, back on its clip exactly; no joint outside the chest, neck and head moves (`de44af6e`, 2026-11-18).

## Costs

Per solve, `test_ik_constraints` on 2026-11-30 at `83958b0e` (`-O2`, the pose's copy taken off): two bones 0.0040 µs, a limb 0.24 µs, a FABRIK spine of 5 joints 18.6 µs, the whole body reaching past its arm 11.9 µs, the look 2.19 µs, the aim 1.28 µs. A figure's feet, the heaviest part of a figure's frame, cost 20.7 µs after their ground reads were halved (97 to 53 rays a figure a frame; #862, 2026-11-10, `bench_animlod`).

## State

`ikrig.feet_state_write` (in the animator's state, up to `FEET_STATE_MOST` floats, 434 on this line with the lay of the ground each foot stood on, the landing's tilt and the touchdown brakes, #1063, #1093, #1081): each foot's lock (the point it is held by, heel or toe, and its heading), its release and step in progress, the pelvis's drop and its spring, the turn on the spot under way. `look_state_write` and `aim_state_write` carry the look's and the aim's current ways. A late joiner missing the feet's state had a turn-on-the-spot join apart by 0.2 mm and 0.04 degrees (#858, 2026-11-19).

## Limits and known issues

- One foot system: `ae3d.motion`'s keyed feet and `physics.ragdoll_plant_foot` still to retire onto ikrig (#857, #860).
- Walking a 20 degree ramp at the walk's full stride, the trailing toe stood 16 mm off the slope (at `bea4c991`); `test_ik_constraints` walks it at 0.7 of the stride (#857, #1093).
- The toe split: a held tip lifted 25 to 40 mm in a frame by the ground's follow (#1104), a lock let go dropping the sole's down in one frame (#1130).
- Touchdowns and lift-offs: a slip step rising onto a tread scrapes its heel along it (#1131, `test_feet_edges` walk 10); a toe moves over the ground at lift-off between steps (#1132, `test_frame_rates` at 1/144 s).
- A foot in a slip step whose stance a stop take carries is let go as a plain release: with the other foot down its heading goes back to an earlier release's, with it up it is held at once where the clip has it, a toe thrown 11 to 20 m/s in a frame (#1324, plaza seeds 1 and 12).
- A swing reads faces along its way ahead and steps onto their tops, but plans a height, not a path: leaving from under an overhang onto its top it can still meet the slab's side (#1051, the plaza's worst sole 40.8 mm over seeds 1 to 18).
- A reach across the trunk: the forearm rests 22 cm short of a wound on the other arm (#700).
- `feet_reset` lays a foot flat in one frame and a locked foot drifts round its toe (#995).
- Cross-slopes and risers: #1008, #1007. Knees out on several figures, a sharp turn crossing the feet: #969, #977.
- The owner's review: hands limp at the wrists (#1011), legs flickering (#1012), the head hanging forward (#1013).
