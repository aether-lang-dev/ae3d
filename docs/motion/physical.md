# Physical animation

A figure's ragdoll following its animated pose, and how much of what is drawn comes from the bodies: the struck parts given to physics and eased back, a shove stepped out, a fall on the figure's own bodies, a get-up into a clip, a death. The modules are `ae3d.physics` (the ragdoll), `ae3d.physanim` (per-body modes and weights, #858) and the character's calls on them (`ae3d.character`, #859, #861). The program is [`examples/docs/physical.ae`](../../examples/docs/physical.ae). A car striking people is [below](#struck-by-a-car).

The physics asset (#858: further bodies, their masses and drives) is on this head and off by default ([below](#the-physics-asset)). Parts of this layer are still changing; each section says what is on this head and where the change is:
- **balance** (a shoved figure correcting with its legs): #1025;
- **the get-up library** (CMU captures chosen by how the body lies, their hand-overs): #1091, #1136, not committed;
- **joint drives** against published human data: #1023.

## The ragdoll

`physics.ragdoll_dress(r, skeleton)` builds aephysics's human (`aephysics.human`, Box3D's ragdoll in Aether) as the rig's own figure: every body's joint put at its rig bone's head, each capsule stretched along the rig's line, the feet fitted to the skinned mesh's soles where the skeleton carries it, the rig's bind pose the ragdoll's rest. Each fixed step the rig takes the bodies' turns, parents before children, so the skin stands, falls and lies as the ragdoll does. The construction and its history are [physics.md](../physics.md#ragdolls).

On this head a person is aephysics's twelve bodies (`Hips`, `Spine`, `Chest`, `Neck`, `ShoulderL`, `ElbowL`, `ThighL`, `KneeL` and the right's), and two fitted feet (`FootL`, `FootR`) on a world that gives its ragdolls ankles (`physics.physics_set_ankles`, or `AE3D_ANKLES=1` for every world; #709). Without them the shins end in capsules; ankles become the default once #858 lands. `character.physical(c)` puts them on a character (`physanim.attach` under it); `character.hit` and `knock` put them on at the first blow if not.

### The physics asset

The physics asset (#858) is off by default: `physics.physics_set_asset_bones(p, bones, twist)` turns it on for the ragdolls a world fits from then on, or `AE3D_ASSET_BONES=1` for every world (`AE3D_ASSET_TWIST=1` adds aephysics' twisting elbows and knees, a hinge read as a locked cone). Off, every figure is built and steps as before. On, a ragdoll has aephysics' `MAX_BONE_COUNT` slots, and a slot its rig has no bone for has no body; every loop over a ragdoll's bones asks `physics.ragdoll_has_bone`.

**The bodies it adds**, each put on its rig bone (`human_fit_bone`), its capsule ending on the bone's tail:
- the head, below the neck (Unreal's `head`, Mixamo's `mixamorig:Head`, the engine's `Head`);
- each clavicle, the bone an upper arm hangs from when that is below the chest and not the chest itself (Unreal's `clavicle_l`, Mixamo's `LeftShoulder`);
- each hand, below its forearm (`hand_l`, `LeftHand`, `mixamorig:LeftHand`, the engine's `WristL`, Quaternius' `Hand.L`);
- `spine_02`, the bone between `spine_01` and the chest, when the chest is not `spine_01`'s child.

The UE5 mannequin has all seven. The engine's own rig (the box man) hangs its arms from its chest and its chest from its one spine bone, so it gains the head and the hands only. `tests/test_ragdoll_fit.ae` with the asset on, 2026-11-30 at `83958b0e` (18 of 18 checks, as with it off): the box man has 20 slots with ankles or without (12 and 14 off), and stands three seconds `POWERED` on soles 1.69 mm off level at most (1.62 off).

**Masses** are de Leva's segment shares (1996, "Adjustments to Zatsiorsky-Seluyanov's segment inertia parameters", J Biomech 29(9)): a hand takes 0.61% of the body from its forearm's 2.23%; the head and the neck, `spine_01` and `spine_02`, and the chest and the clavicles split their segment's share by their built mass. The figure's height is read to the head body's crown where it has one. `tests/test_physanim.ae` with the asset on, 2026-11-30 at `83958b0e`: the mannequin's bodies weigh 76.41 kg at 1.82 m, a body-mass index of 23 within 1% (69.74 kg at 1.74 m with the asset off).

**Capsules fitted to the flesh.** With the asset on, each arm bone's capsule is fitted round the flesh skinned to it: half the thicker way across, the flesh's length along the bone, centred on it. Its girth is the flesh's within a quarter of its length of its middle (the shaft, not the joints' bulges), and all of the flesh's on a mesh with no vertices there (the box man's boxes). Off, the arms keep the reference's capsules.

**Drives.**
- *The spine in series.* `spine_02` splits the twelve's joint between the lower spine and the chest in two. The chest's joint carries what it carried in the twelve and keeps its muscle (250 N m); the joint under it carries all of that and its own body besides, further from the joint, so `motion.bone_muscle` gives it the chest's muscle times the inertia it carries over the chest joint's (`physics.ragdoll_carried_inertia`, about each joint in the reference pose). At the chest's 250 N m the lower joint gave first and bent to its limit.
- *Anchors per kilogram.* aephysics' anchor is a spring on its body alone, its hertz normalised by that body's mass, so a body the asset split off (`spine_02`, the head, a clavicle, a hand) held less against the same hanging load. Each body is held per kilogram as the twelve's body it came from was: by the square root of its carried mass over its own, against that body's carried mass over its whole (the stiffness goes with the hertz squared). A body nothing was split from keeps its hertz exactly. `tests/test_physanim.ae`, struck alike after the hold, 2026-11-30 at `83958b0e`: with the asset on (`AE3D_ASSET_BONES=1`) the soft trunk's chest 11.42 degrees off its animation at most and 3.25 at the end, the firm chest's 1.31; off, 12.57, 1.56 and 1.29. With the asset on the soft trunk does not come back within its 3 degrees, so that check fails there (it passed at 2.80 on 2026-11-20); the asset stays off by default while #858 is open.
- *The elbow's hinge met in the drive target*, with the asset on or off. Each upper arm's target is rolled about its own line, shoulder to elbow, so the elbow bends about its joint's hinge where the take has the forearm (`arm_on_hinge`): of the two rolls that lay the hinge in the take's bend, the lesser, under a quarter turn, eased in over the elbow's carrying angle (`ELBOW_CARRY`, 0.2 rad). The elbow and the wrist land where the take has them, and the take stays as authored: a capture's humerus roll is the least reliable part of an arm, and an elbow is a hinge. `ragdoll_animation_pose` reads each body where its anchor is driven. 2026-11-20, asset off: `tests/test_combat_takes.ae` passes (every bone within 2 degrees of its source); in `tests/test_deaths.ae` the bodies spin at the change 0.057% (walking) and 0.135% (running) off the animation's.

**aephysics at `c1b62ae`** (`deps/aephysics`) brought:
- limit rows (cone, twist, lock) built again where the bodies are each sub-step (aephysics#210): a limb swinging fast overruns its cone by at most 0.69 rad at 4 sub-steps instead of 1.25 (aephysics' measure); an elliptical cone (the ankle's) pushes along the normal at the nearest point of its rim;
- a parallel joint's cap that is the torque it applies (aephysics#211): before, it capped the half angle's rows and applied about half;
- every joint's frames meeting at the rest, and the published shoulder and hip rotations in the table below (aephysics#201, #202, #205);
- two world options, `loaded_contacts` (ground contacts sized to the load they carry) and `loaded_limits` (a joint holding up more than its own bodies given a limit spring sized for that load), both off by default and left off here; #1025 measures them. With both off every result is the same to the bit as before them.

**The balance assist** is the pelvis's parallel joint, ae3d's only one given a cap. It applies at most `FULL_ASSIST`, 600 N m, at strength 1, and a body's whole balance is its weight about 0.2 m (`ASSIST_REACH`). These were measured as caps of 1200 N m and m g 0.4 when the joint applied about half its cap; they are what those caps applied, which matched only at alignment (the old cap applied 0.5 cos(alpha/2) of itself at a tilt alpha, the half-angle rows' length, not physics). The assist stands in for what the feet do through the ground, so it acts only while a body of the figure touches the ground or another static or kinematic body (`motion.touching_world`, from the contacts the step before solved), and then whole. In the air nothing acts: gravity has no moment about the centre of mass, so neither may the assist. 2026-11-20, asset off: `tests/test_ragdoll_mass.ae` reads 147.15 N m for 75 kg (m g 0.2), under the 600; in `tests/test_stagger.ae` a 1.3 m/s shove stands after 5 steps; in `tests/test_settle.ae` 4 of 60 first shoves fell and the second side shove felled 1 of the 56 that stood.

**With the asset on**, 2026-11-30 at `83958b0e` (`AE3D_ASSET_BONES=1`): `tests/test_ragdoll_fit.ae` passes 18 of 18 and `tests/test_crawl.ae` 9 of 9 (struck from behind it crawls 3.10 m in 10 s; from its left 41 of 55 crawl, and 10 of the 13 not on their front roll onto it; it failed on 2026-11-20). Open: `tests/test_physanim.ae` fails 1 of 18 (the soft trunk 3.25 degrees off at the end, bound 3, above), and `tests/test_deaths.ae` 4 of 57: walking and running, a drive still acts after the muscles have eased out (1,273 and 1,150 steps, first on seed 1's bone 8), and a body's axis reaches the floor (0 mm, where the bound is never under 0) (#858).

- **Mass.** A person's bodies weigh `physics.person_mass(height)`: a body-mass index of 23, the middle of the healthy range, at the figure's standing height. `physanim.set_mass` gives a game's own weight. `tests/test_physanim.ae` holds the bodies to that mass within 1%; dressed in place they had kept the reference human's densities, half a person.
- **Ranges** are `aephysics.human`'s, measured on the fitted shape (forward the way its toes point, up from the pelvis to the neck). The shoulder's and the hip's rotations are published values (American Academy of Orthopaedic Surgeons 1965; Greene and Heckman 1994; aephysics#201, #205); the rest name no source.

| joint | range (degrees) |
|---|---|
| shoulder | a 120 cone leaning forward, down and out; rotation 70 inward, 90 outward |
| hip | flexion 125, extension 25, abduction 45, adduction 30; rotation 45 either way |
| knee | 0 to 150, twist 10 |
| elbow | 0 to 145, forearm twist 80 either way (aephysics#190) |
| ankle (fitted feet) | plantar 50, dorsal 35, 15 to either side, sole roll 15 |
| wrist | flexion 75, extension 65, deviation 27.5, twist 10 |
| head on neck | flexion 25, extension 35, tilt 20, turn 60 |
| clavicle (a body only with the asset) | elevation 40, depression 10, protraction 20, rotation 20 |

The neck's stiffness against published head-neck data, and blows that land in one step, are #1023 (sources gathered there: McGill, Jones, Bennett and Bishop 1994; Fard, Ishihara and Inooka 2004; Siegmund, Sanderson, Myers and Inglis 2003; Portero et al. 2015; Happee et al. 2017).

## Drives: modes and weights

`ae3d.physanim` gives each body two numbers, as Unreal's Physical Animation component (profile strengths, physics blend weights) and PuppetMaster's pin and muscle weights do:

- **A mode**, what moves it: `MODE_KINEMATIC` (exactly where the animation has it; is not pushed, and pushes what it meets with no more than the figure's weight at each point they touch, #1079), `MODE_DRIVEN` (pulled there by its anchor at a strength: hertz, force and torque), or `MODE_SIMULATED` (no anchor). The pelvis is never simulated while the figure stands.
- **A weight**, how it is drawn: 0 exactly as the animation has it, 1 wholly from its body, between that share of the way, eased (`set_weight(pa, bone, weight, seconds)`).

Underneath, `ae3d.physics` gives three drives. `ragdoll_follow(r)` drives each mapped bone's kinematic anchor to where the rig has it, the bodies following through their joints' springs (the pose drive); `ragdoll_release` lets the anchors go. `ragdoll_power(r, torque, assist)` plays the rig through the joints' motors within a torque budget instead. `ragdoll_aim(r, bone, rotation)` drives one bone to a rotation in the world from wherever its parent is, instead of to the rig's pose (`ragdoll_clear_aim`, `ragdoll_clear_aims`): what the protective fall's reach and tuck are made of.

`physanim.attach` begins the hips and legs kinematic and the rest driven, every body at weight 0 (the profile `animated`). The animator is set to evaluate before the physics (`animator.set_fixed`), so the anchors are driven toward this step's pose, and physanim's step after the graph (`animator.add_post`) draws the blend.

<!-- example: examples/docs/physical.ae#bodies -->
```aether
character.physical(hero)                               // its ragdoll on now: every body follows the animation, drawn at weight 0
pa = character.physanim_of(hero)
physanim.profiles_read(pa, PROFILES)                   // named sets of modes, anchor strengths and weights
physanim.apply_profile(pa, physanim.profile_find(pa, "loose_arms"), 0.3)   // eased in over 0.3 s
character.get_up_add(hero, "LayToIdle")                // a get-up take of the figure's file, and its mirror
```

A profile file (`tests/fixtures/physanim/people.profiles`, which the program reads) names sets of bodies' modes, anchor strengths and weights; a line sets one body (`body`) or it and every body below it (`below`):

```text
profile loose_arms
below ShoulderL driven hertz 2 weight 0.6
below ShoulderR driven hertz 2 weight 0.6

profile stiff_arms
below ShoulderL kinematic
below ShoulderR kinematic

profile soft_trunk
below Spine driven hertz 1.5
```

What `tests/test_physanim.ae` holds (the UE5 mannequin walking at 1 m/s beside a twin with no ragdoll; 18 checks on 2026-11-30 at `83958b0e`, the asset off):
- its bodies weigh a person of its height: 69.7 kg at 1.74 m;
- every body at weight 0: every joint drawn exactly as the twin's (0 apart; held to 1e-6);
- struck in the chest with 40 N s from behind at a walk: the chest drawn 22.7 degrees off the twin's at most and back on it once eased out, the figure 0 mm off the twin's place, a toe skating 0.35 mm;
- easing back, the fastest joint 14.47 rad/s, the walk's own 14.47 plus the easing's 15.70;
- kinematic arms 2.7e-6 mm from where the step's animation puts them (driven at 5 Hz they trail 52 mm);
- struck alike, a firm chest's body 1.29 degrees off its animation and a soft trunk's 12.57, at the end 0.94 and 1.56 (bound 3).

## Hits

`character.hit(c, bone, point, impulse)` (or `physanim.hit`): a partial ragdoll. The body struck and its chain (up toward the hips and down to its ends) let go of their anchors, pushed, and drawn from their bodies at once, each by its share of the blow: the blow's newton seconds over the struck body's `give`, halved at each link away (`HIT_SPREAD` 0.5), bodies under a share of 0.2 (`HIT_LEAST`) left as they were. A body let go wholly hangs limp; one let go by less is on its own muscle, driven toward the animation at what its share leaves of its `muscle`. The hips are never let go and the chain does not pass them, so a walker struck in the chest, an arm or the head keeps walking on planted feet. After 0.15 s (`HIT_HOLD`) the chain is anchored again where it is and eased back to its weights over 0.6 s (`HIT_RECOVER`), as PuppetMaster's pin weight comes back after a blow. The chain is drawn onto its bodies over 0.1 s (`HIT_IN`): at once, a struck walker's forearm was drawn turning 57 rad/s in the step.

| body | give (N s: lets it go wholly) | muscle (N m) |
|---|---|---|
| spine, chest | 20 | 250 |
| neck | 8 | 40 |
| shoulder (upper arm) | 10 | 80 |
| elbow (forearm) | 6 | 60 |
| thigh | 25 | 300 |
| knee (shin) | 15 | 250 |
| foot | 10 | 120 |

The muscles are `ae3d.motion`'s torque budgets, an adult's peak joint torques rounded (the code names no study); the gives are the engine's choice, tuned so 10 N s on the forearm takes the arm and 40 takes the chest as well. Where the character's graph has a flinch for the part struck (layers `hit_head`, `hit_legs`, `hit_chest`), it is played from its start over the figure, as Unreal pairs a physical blend with an additive hit take.

<!-- example: examples/docs/physical.ae#hit -->
```aether
at = behaviour.object_position(o)
character.hit(hero, "Chest", core.vec3(at.x, at.y + 1.35, at.z - 0.1), core.vec3(0.0, 0.0, 30.0))   // 30 N s from behind
```

## Shoves

`character.shove(c, impulse, at)`: within what catch steps take (the speed the blow gives the whole body, no more than 1.5 m/s, `STAGGER_MOST`), the figure staggers: that speed asked of its mover on top of the game's, easing out over 0.4 s plus 0.4 s a metre a second of it (`STAGGER_BASE`, `STAGGER_PER`), held facing as it faced, so its gaits step it out, each step under where its body is going. The struck bodies sway with 0.35 of the blow (`STAGGER_SWAY`) and ease back, the trunk first and the feet after. Past `STAGGER_MOST` it is knocked down. Put on the mover's springs at once instead, the gaits' blend jumped, a calf turned 53 rad/s and a planted toe slid 7 mm (`test_balance`, #1000). `test_balance`, 2026-11-30 at `83958b0e`: of 24 shoves at 0.4 to 1.4 m/s the staggering figure fell 0 times where the plain ragdoll and get-up fell 24, carried 0.33 m along the shove past its walk on average.

<!-- example: examples/docs/physical.ae#shove -->
```aether
at = behaviour.object_position(o)
character.shove(hero, core.vec3(60.0, 0.0, 0.0), core.vec3(at.x, at.y + 1.3, at.z))   // 60 N s from its left
```

### Run into

`character.set_met(c, true)` (#1758): the figure answers a moving body that runs into its capsule, a car rolling into someone or a crate sliding at them. The capsule is moved out of a body's way at the body's own speed whatever the figure does, so without this a car at 5 m/s carries a standing figure 3.3 m before it in 0.8 s, on its feet. With it, the speed the blow gives a person's mass (the body's, by its share of the two masses; all of it from a kinematic one) is stepped out as a shove's is up to `STAGGER_MOST`, and past that it is knocked down awake, in the step it is met. Under 0.3 m/s it does nothing, so a 3 kg box at 5 m/s is walked through. A person thrown at it, let go to their bodies, weighs what comes with the bone that meets it: all of them behind their trunk, the limb behind a limb (#1809). A figure in a slot, or on its way in or out of one, does not answer; one acting is knocked down but does not step. Off by default. A game reads `character.knocked`, or asks the capsule itself: `physics.character_run_into(capsule)` gives the speed, the way, the point and the body's mass of what came at it in its last move. `tests/test_run_into.ae` holds these.

### Balance

**Changing in #1025.** On this head a standing figure's balance under a shove is the stagger above (the mover stepping it out). The physical balance of a figure on its own bodies, correcting with its legs and ankles instead of rocking on its feet like a bottle, is on branch `agent/sway` (#1025): SIMBICON's torque split (Yin, Loken and van de Panne, "SIMBICON: Simple Biped Locomotion Control", ACM TOG 26(3), 2007), the ankle capped at what the sole holds (the zero moment point; Vukobratovic and Borovac 2004), and steps from the capture point (Pratt, Carff, Drakunov and Goswami, "Capture Point: A Step toward Humanoid Push Recovery", Humanoids 2006; Hof, Gazendam and Sinke, "The condition for dynamic stability", J Biomech 38(1), 2005). Related: #1015, #1016, #1019.

## Knockdowns

`character.knock(c, impulse, at, protect)` (#861): from whatever it was doing to a physical fall on its own bodies, powered as it goes down, its legs on 0.3 of their muscle (`FALL_LEGS`); with `protect`, its hands reach for the ground and its head tucks 0.8 rad (`TUCK`), over 0.15 s (`FALL_IN`), `ae3d.motion`'s protective fall's values, chosen over thirty falls each way (#479, below). Each arm reaches where its shoulder is going, so the hand comes down under the shoulder as the weight comes on it, and no farther from straight down than the ground's friction lets a hand bear the body without slipping (#1058: the hand's and the ground's friction mixed as the world mixes them, `physics.ragdoll_ground_friction`; with no ground under it, `REACH_DOWN`'s 0.7 down to 1). Caught on its hands, it lowers itself on them (below). It has landed once its pelvis is within 0.25 m of its lowest point for 10 steps (`GROUNDED`, `LAND_STEPS`), or caught on its hands with its trunk slower than 0.3 m/s for 20 steps; then its muscles ease out over 0.3 s (`KNOCK_EASE`) and it is a ragdoll until it lies still (`character.down`: pelvis and chest slower than 0.1 m/s for 10 steps). Its graph and mover stop where they are (the animator paused, reading the figure back as the bodies draw it) until it is up.

`character.knock(c, impulse, at, protect, bone, awake)` with `awake` knocks a person down conscious (#1038), not a statue holding its pose: every body but the legs on 0.1 of its muscle (`TONE`, a person's at ease: under 5 to 9% of a maximal contraction, Östh et al. 2013), startled 0.1 s after a blow (`STARTLE_AFTER`; Landis and Hunt 1939, Yeomans and Frankland 2001) and from then on 0.25 (`BRACED`, about the 24% people brace to after a sudden pull, Ghaffari et al. 2019). The blow is one given through `hit` (the knock's own), one the game says the bodies felt (`physanim.felt`, a contact's: the plaza's car), or a jolt the bodies read themselves (the centre of mass accelerated past 3 g besides gravity, `STARTLE_G`). Its arms reach only once it is startled and coming down, as struck pedestrians' do (Simms and Wood 2009), the upper arm aimed within the shoulder's cone and twist and the elbow held bent 20 degrees off the upper arm as it is (`REACH_ELBOW`; DeGoede and Ashton-Miller 2002), never driven past its stops; the neck's tuck comes in on its whole muscle. Landed, each muscle eases out from what it held. The plaza knocks its people down awake. Since #1058 `protect` is this fall and `awake` says the same: both take the tone, the startle and the reach waiting for the coming down (#1071; before, `protect` alone reached at once on the whole muscle, a third fall of its own). Fully limp is `physanim.go_limp`'s, a death's (`character.die`); without `awake` every body but the legs holds the pose drawn on its whole muscle, as before. `physanim.struck_at`, `startled_at` and `reached_at` tell when each came.

**Giving way** (#1070). As the arms reach, the trunk is held on its whole muscle, curled 0.8 rad forward in a fall backward (`CURL`), and the hips and knees are let down on the legs' 0.3 of their muscle: bent as in a squat going backward (`SQUAT_HIPS`, `SQUAT_KNEES`), the knees bent under it going forward (`KNEEL_KNEES`), between the two going sideways. Squatting through a backward fall takes speed out of it in the legs (Robinovitch, Brumer and Maurer 2004). Without it the hips stayed 0.9 m up while a trunk on a quarter of its muscle folded over them, and the head came down first. Over 600 blows of `tests/test_balance.ae`'s, on 2026-12-29: the head meets the ground at 0.44 m/s on average, 0.88 before, and at over 3 m/s in 9 of them, 39 before; the chest at 0.52, 0.88 before. The legs bend only while the hips are over the feet (`STOOD_OVER`, `LAID_OVER`): there is nothing to let down for somebody knocked off them. What has bent stays bent on the way down, because legs that straightened again threw the head at the ground (12 of the 600 over 3 m/s). Going down head first, both the trunk and the legs are let go (`HEAD_DOWN`): held, the trunk is a pole the legs go up over, and the figure stood on its shoulders. Without these three, 3 of the 600 were over 3 m/s, and somebody thrown went over their own shoulders with their legs drawn up. Any curl from 0 to 1.2 rad, and half to twice the trunk's muscle, gave 0.37 to 0.53 over 200 of them, 0.96 without.

**Lowering on its arms** (#1058). A protecting body caught on a hand has not landed: each arm caught holds its shoulder on a target that comes down toward the hand, the elbow bent to the angle that puts the shoulder there (the arm's two links solved, the hinge turned by the change), the upper arm turned about the elbow's hinge to keep the hand where it landed; the elbow yields and never pushes back up. The target comes down from the chest's speed as the hand caught it to the stroke (the chest's height off the ground) over `LOWER_TIME`, 1 s (the lowering phase of a controlled repetition, ACSM 2009), at one deceleration spread over the whole stroke (the soft arrest of DeGoede and Ashton-Miller 2002, a quarter less peak hand force than a natural landing), and no harder than the elbows' eccentric work (`ECCENTRIC` 1.15 of what drives them, Westing et al. 1990) over the stroke, less the share of the weight the hands bear, gives. It lands when the chest is down, or when every arm's target has reached its hand (lying on its forearms), and then eases out of the shape it came down in (`physics.ragdoll_hold_shape`) rather than back toward the pose it was struck in. `tests/test_balance.ae`, 24 blows, each knocked down protecting (the awake fall) against the same blow plainly and as a full ragdoll at once, on 2026-11-30 at `83958b0e`: the head meets the ground at 0.85 m/s on average, against 1.87 plainly and 2.31 as a full ragdoll; the trunk at 0.86, against 3.40 and 1.57. `physanim.lowering` tells whether it is lowering.

The protective reach is off by default (`protect` and `awake` false): a game asks for it, as the plaza does. `test_knockdowns` keeps the full ragdoll's fall, and an arm the reach leaves overhead can be swept through the floor at a get-up's hand-over (#1001, open). `test_balance` passes its 17 checks since #1070.

<!-- example: examples/docs/physical.ae#knock -->
```aether
at = behaviour.object_position(o)
character.knock(hero, core.vec3(0.0, 0.0, 0.0 - 300.0), core.vec3(at.x, at.y + 1.3, at.z), true)   // protected: hands out, head tucked
lay = until_down(e, hero, 8.0)
way = character.get_up(hero, null as *Motion, 0.4)     // chosen by how it lies, laid onto the body, played from the pose drawn
rose = until_up(e, hero, 8.0)
```

A hand no body carries is drawn on its forearm, and laid flat where its fingers would go into the ground. It goes on from how it lay the frame before: along the ground, and rolling about its length, it turns to its own way at 20 rad/s at most each. Worked out afresh each frame, a forearm coming down upright had its fingers point straight at the floor, and the hand lay over to one side in a frame and to the other in the next (#1952). With the wrist itself in the floor, a joint nearer to it than half the hand (the thumb's root) is raised only by its share of what a joint half way along needs (`physics.clear_rise`), since it could be clear only with the hand standing on end. Past the rise or fall of its fingers it turns at 24 rad/s at most, and a finger still under the floor bends up at its own root, as a thumb that meets the floor first does.

### Going down by a captured fall

Knocked down, a figure's joints hold the pose the blow met it in while its legs give: the bodies are right, the limbs are a statue's. `character.fall_add(c, title)` gives it a recorded fall to go down by (#1045), a take of its own file, or `character.fall_add_take(c, title, take)` one retargeted onto its rig; each brings its mirror. Knocked down, it takes the fall nearest its own once it is startled (`physanim.STARTLE_AFTER`, 0.1 s) and the way it goes can be told:
- **Which.** The angle between the way its chest goes over its shins and the way the take's actor went, plus the mean angle between their joints as the fall begins. One more than 60 degrees off its way (`falls.WAY_MOST`) is never taken; with none near, it falls as it does without any.
- **What it gives.** The animator, paused, goes on offering the take's pose (`animator.offer`), eased in over 0.2 s, and every body but the pelvis is pulled toward it on its whole muscle (`physanim.follow`). Nothing moves the pelvis: where the body goes, how it turns and what stops it is physics' alone. An arm that reaches for the ground goes on reaching.
- **When.** By the body's height, not the clock (`falls.time_at`): the take waits while its actor's hips would be more than 0.15 of a standing height under the body's, so a figure that goes over a drop does not lie down in the air. Landed, dead or getting up, it follows nothing.

`ae3d.falls` reads a take: when its hips leave their stand and come down, how high they are between, and the way it goes. It needs the place it was captured in, so a take with its root motion taken out is refused. The fall a figure goes down by is in its state, so one joining sees the same fall. `tests/test_falls.ae` holds it to three captures of CMU's subject 90 (`tests/fixtures/people/README.md`), `tests/test_knockdowns.ae` to the state.

### Drawn from the bodies

A falling or lying figure is drawn from its bodies: each bone takes its body's turn, and the pelvis its place. A clavicle and `spine_02` have no body unless the figure was given the physics asset's, so each is turned by the least turn that puts the bone it carries (an upper arm, the chest) where that one's body is. Left as the animation had them, a shoulder was drawn 6 to 10 cm off its body, and a hand went up to 5.3 cm through the floor its forearm lay on. They come over in 0.2 s as the figure starts to fall. On its feet a figure keeps its animation's shoulders, which its hands' holds are solved with.

### Struck by a car

A car striking a person is a knockdown the bodies feel through their contacts, not a blow the game computes. What the engine gives, and what the plaza (`tools/plaza_showcase.ae`, a scene in the repository) does with it:
- **The contact.** A fast car meets a limb at its surface, not centimetres inside it: the world's travel speculation (`physics.physics_set_travel_speculation`) reaches each contact out over the step's travel, so a limb is brought up to speed as the gap closes (aephysics#173). `tests/test_car_strike.ae` (2 checks, 2026-11-30, `83958b0e`): a 1.2 t box at 6 to 8 m/s into the box man standing, 15 strikes, a limb 3.77 cm inside the car on average with it (4.48 at most) against 6.88 without.
- **The fall.** The figure is knocked down awake with no impulse of its own (`character.knock(c, core.vec3(0.0, 0.0, 0.0), at, true, "", true)`), the car's contact being the blow, and `physanim.felt(character.physanim_of(c))` tells it the contact struck it: startled `STARTLE_AFTER` on, it braces, reaches and lowers itself as above. When to hand a walker over is the game's: the plaza sweeps the car's box over the next two steps against each of the walker's bodies by aephysics' shape cast and hands it over only where they meet (#1075); handed over by distance alone, people beside the lane fell with nothing touching them.
- **Getting up beside or under it.** A get-up waits while the car stands where its way up would go, for as long as it stands there, and its capsule passes the bodies and is laid on its own ground (above). `tests/test_car_over_body.ae` (12 checks, 2026-11-30, `83958b0e`): the plaza's car, 1.2 t on four sprung wheels, driven over the mannequin lying knocked down and braked over it over the seeds, the figure told to get up while the car stands over it, then the car taken away. Over 8 seeds the car goes up at 0.31 m/s and 13.6 mm over its ride height at most (bounds: the 7 m/s it came at, 0.5 m), a body up at 2.67 m/s (7 m/s) and 1.45 m over the ground (1.9 m, a person standing); the get-up waited for the car on 7 of the 8 and got up every time once it had gone, a joint at 18.70 rad/s at the most against `LayToIdle`'s own 26.55; a figure put 1.3 m past a 200 kg crate in a step leaves it at 0.005 m/s.
- **Open.** The owner's review of bodies against cars (#1038) and of get-ups after a crash on the wrong limbs, with arms upside down and hands not used (#1091); the CMU get-up library that #1091 asks for is not committed (#1136).

## Get-ups

`character.get_up_add(c, title)` makes a take of the figure's file one of its get-ups (up to 16, `GET_UPS`, mirrors included), its root motion taken from its pelvis (`clips.root_under_pelvis`) so the capsule stays under the body, and its mirror too; `get_up_add_take` adds a take made elsewhere (another file's, retargeted). A game supplies the takes; the engine chooses among them and hands the body over. The suites' mannequin has one get-up, UAL2's `LayToIdle`, and its mirror; a library of CMU subject 140's get-ups (face down, on a side and on the back) is not committed yet, and its hand-overs are still open (#1091, #1136). `character.get_up(c, motion, blend)` (#859) is one call, and then:
1. **Its own ground.** Its object, capsule and mover are put upright on the ground the capsule's own move finds under the pelvis (`physics.character_ground_at`, #1075), not at the height the body was struck at. Laid at that height beside a kerb, a figure's capsule stepped onto the kerb at the get-up's first step, its kinematic hips and legs went up 0.15 m in the step, and its calves threw the stopped car beside it up 0.89 m (#1075).
2. **Chosen by how the body lies.** Of its get-ups lying as the body does (face up, face down, on its left or right side: `LIES_UP` to `LIES_RIGHT`), each laid onto the body and turned on the ground about the pelvis, it takes the one whose way up goes least into what lies or stands near it, and never into the way up of a figure already getting up, at the moment that one will be there. A get-up lying otherwise than the body is taken only when none lies as it does: taken as a way round another's way up, the hand-over rolled a body on its left side onto its right (#1069). It does not settle for the first way clear of what is near: while that one lies farther off the body than the nearest way would shifted by 0.45 m a joint, it turns and shifts on.
3. **Entered where the body lies** (#1041). Not at the take's first frame but at the frame the body can be handed over into soonest, as a matched get-up is in UE5's pose search: the trunk first (the pelvis's and the chest's tilt off the ground's up and the pelvis's height, each in seconds at the take's own speed, so they are in one unit and summed in squares), then every joint's turn against its parent. A body face down enters `LayToIdle` where it has rolled onto its front and kneels: entered at its first frame on its back, the hand-over rolled 204 of `test_knockdowns`' 600 bodies from their front onto their back, the trunk at 9.3 rad/s on average, and the take then rolled them onto their front again.
4. **Planned while it lies**, still, as it was last drawn (drawn as each stage was made, a foot's draft lift threw the plaza's stopped car 0.57 m up, #1075), a stage a fixed step, as a person lying gathers itself to rise (and as every peer plans its copy over the same steps, [networking.md](networking.md)): a hand in the way drawn out first; the take held at its entry while the body turns onto it, then let go on a smoothstep; each joint held to the fastest of its own turn in the take and the joints carrying it; each limb's lift off the floor planned through its moments' bounds, so none is cut in a frame (#1065); a hand that rolls over near the floor raised with its arm as it rolls, the raise one smooth rise and fall (raised by each frame's own need, a hand turned 55 degrees in a frame); where the plan played back turns a joint past its bound, the turn tried longer, its lifts eased as much longer (#1067); the playback scored against the bodies near, and a way that goes into one laid up to 0.45 m off it, away from that body's centre, and planned again (#1082).
5. **Played from the pose drawn.** The pose drawn is read back as the animator's last two frames, the bodies taken back (`physanim.retake`), and the take played as an act from it, its root motion moving the capsule; at its end the stand takes over. By a kerb its arms are put over the ground on past the hand-over's turn, to the take's end, over the floor its body is drawn on (`animator.shape_carried`: its capsule steps off the kerb in a frame and its body comes down after it), a step in that floor taken over a third of a second (`arm_floor_drawn`, #1795). Of 120 falls over a kerb (`tests/test_get_up_arms_kerb.ae`), 11 had a joint drawn 15 to 47 rad/s past its take's own fastest; none has, 6 at worst. While it rises its capsule passes every ragdoll's bodies (`physics.character_pass_ragdolls`), and its own bodies pass a body it was laid off where they would push it along the lay (`physics.ragdoll_pass_along`, #1086): pushed out of the capsule instead, a figure rising beside a limp body swept its hips at 38 m/s and carried the other's 1.5 m.
6. **Waits for room.** It lies on while every way up would cross another figure's way up, or while something that moves and is not a figure stands where it would rise (the chosen way, laid on its ground, swept part by part against moving bodies: a car stopped over it), looking again every 0.1 s (`WAIT_LOOK`). For another figure it waits at most 6 s (`WAIT_MOST`), then takes the way that meets the other's least; for a car, as long as the car stands there. `get_up_waiting` tells it. The others read its way from where it entered its take (`character.get_up_hips(c, ahead)` says where its hips will be `ahead` seconds from now, for a game's own characters or camera too): over 60 falls, within 8 cm of where they are drawn (`tests/test_knockdowns.ae`).

Done by hand in another order, the drawn pelvis jumped 1.3 m. What the plan chose and what it cost are the game's to read:

<!-- example: examples/docs/physical.ae#plan -->
```aether
_planning, drawn_out, turn, drop, lay_way, entered_lying, entered_at, held, feet_on = character.get_up_plan(hero)
plan_s, frame_s = character.get_up_cost(hero)          // its planning as it began, and each frame of the hand-over after
pops, _pop_most, tries = character.get_up_pops(hero)   // frames that jump past their neighbours, and the turn's tries
```

When linking against the compiled library, use `report = character.get_up_report(hero)`.
The snapshot includes `planning`, `free_s`, `turn_s`, `plan_cost`, `frame_cost`, `pops`,
`pop_most`, `tries`, `enter_s` and `hold_s`. All times are in seconds. The two cost fields
measure CPU time. The free and turn durations describe the motion. `enter_s` is the
offset into the chosen clip and `hold_s` is the time spent holding that pose.

For collision probes, `pose = physics.ragdoll_capsule_pose(r, bone)` returns
both local endpoints (`center1`, `center2`), the radius and the body's world
position `p` and rotation `q` together. Transform a local point with
`core.v3_add(pose.p, core.quat_apply(pose.q, point))`. A missing body returns
a zero radius and the identity transform.

`examples/docs/physical.ae` on 2026-11-30 at `83958b0e` (built `-O0` as CI builds it, 0 warnings, exit 0): shoved with 60 N s it staggered and stayed up; knocked down with 300 N s it lay still 1.63 s on, face down (`LIES_DOWN`), and got up by `LayToIdle`, entered 1.1 s into the take at a frame lying on its side, its joints turned onto the take over 1.92 s, the take held 0.45 s, no hand drawn out, 4 tries and no frame popping; planned in 25.9 ms; on its stand 1.97 s after `get_up`; dead, its ragdoll was at rest 4 s on.

Got up under the plaza's car before step 4, its capsule was pushed out 0.85 to 1.3 m in a step and threw the car off at 45 m/s (#982).

`tests/test_knockdowns.ae` knocks the mannequin down as a full ragdoll over 100 seeds, walking or standing and struck from every side, and sweeps 5 more landings of each (struck a step earlier or later, the blow turned and its strength changed); it holds each get-up to the clip's own. On 2026-11-30 at `83958b0e`, 12 of 12 checks:

| | measured | held to |
|---|---|---|
| got up | 100 of 100 (50 by `LayToIdle`'s mirror); 500 of 500 swept | every one |
| from coming to rest to the get-up's start | 0.183 s at worst (seed 6), 0.118 mean | 0.5 s |
| at the change from the pose lying to the take: the fastest joint past the clip's own; the pelvis | 5.0e-14 rad/s at worst (the meter's round-off there is 4.9e-13); 0.21 m/s under the clip's own | the clip's own fastest |
| a joint under the floor getting up | 14.0 mm at worst (seed 79); swept, 14.0 mm (seed 82, landing 1) | 2 cm |
| a joint under the floor as it lies limp | none; swept, 5.4 mm (a thumb's end, seed 29, landing 0); 59 mm, toes, in half the falls before they bent at the ball | 1 cm |
| the capsule off the pelvis | 0.086 mm | 5 cm |
| walking on two seconds: the pelvis past its walk's; fallen again | 0.023 m/s under it; 0 | its walk's; never |
| the hand-over's planned frames that jump past their neighbours | 2 at most (seed 52), 0.02 a get-up on average | printed |
| a knockdown run first in the process and again after the sweep | the same to the bit | the same |

Its costs are in [the table below](#costs).

**The knee's side** (#858). The live leg solve holds a knee from bending back past straight. It read the knee's forward side from the thigh's way crossed with the hinge's axis, taken off the line from hip to goal; kneeling, the thigh stands square to that line and the cross product lies along it, so its part off the line passed through zero between two frames, a clip's knee bent 2.2 rad read as bent back, and the solve threw it 43 cm to the other side (seed 67, landing 3, its right foot drawn turning 46.08 rad/s against `LayToIdle`'s own fastest, 26.55). With the knee at b off the line (unit `line`, hinge axis n), the bones' turn about the hinge is (b x line) . n times the line's length, so the knee bends forward exactly while b . (line x n) > 0, however far it bends; `hinge_side` in `ae3d.ikrig` gives line x n, and the clamp reads it. The hinge's 1% pull toward its side for a limb the clip has nearly straight still reads the thigh's way: the two agree as the limb straightens. `tests/test_knockdowns.ae`, 2026-11-20: that foot turns 19.27 rad/s at the most; all 12 checks pass, the 500 landings swept a joint 1.01 cm under the floor at the worst (seed 39, landing 1) and no joint past the clip's own fastest (-0.281 rad/s at the most, seed 49, landing 2).

A get-up's plan is judged by its legs as the feet will draw them (#1816): each sole's raise out of the ground is read at every planned frame, and what the ground alone changed it by, a kerb's edge gone over, is eased over the frames in order, on the spring the drawn feet go over it on. A foot's toes under the ground turn the planned foot up only until its feet are on, by the share they are not. Over the car plaza's 192 layouts the planned frames that jump past their neighbours went from 39 in 30 get-ups to 10 in 9, for 0.1 ms more planning a get-up (4.8 to 4.9 ms).

Drawn over a kerb past the hand-over, an arm goes on from the frame before (#1825). A forearm turned up to the ground's height meets it at two points, so the one laid one way is laid that way until its own hand is clear of the ground. And the axis across the arm's two bones, which goes over in a frame as the take's arm comes through straight, comes round no faster than turns the upper arm its own fastest. The car plaza's worst get-up went from 39.8 rad/s past its take's own fastest to 7.8 over 192 layouts, and the worst of 1,920 falls over a kerb from 60 to 20. What the ground there asks of an arm frame by frame, the forearm's turn onto it and the hand's off it, is eased where it changes at more than a quarter of the joint's own fastest (`turn_eased`, #1826); where the forearm eased so has its hand under the ground, the whole arm is raised about the shoulder. No arm in those falls is now drawn over 7 past; the worst was a calf at 20, its knee going round a leg the take brings through straight (below).

A get-up's legs are planned over the whole rise, once, before its first frame (#1701, #1712, #1826). With the hip and the foot given, a leg has one thing left to choose: where its knee goes round the line between them. The leg solve takes that from the clip a frame at a time (`ikrig.limb_way`), and where the clip brings a leg through nearly straight it goes over from one side to the other in a frame. As the hand-over is settled, `way_keep` reads the rise from the pose lying to the take's last frame, 60 a second: each foot's plants, held, let go of and stepped as the feet will (`way_feet`), and on that foot each knee's way (`rise_knee`). A leg whose knee would go round faster than its take ever turns that thigh or calf, or under the ground, has its way chosen over all the frames together (`knee_path`, a dynamic programme over 96 ways round at 30 moments a second): it begins and ends on the take's own way, goes round no faster than that, and is of all such ways the one least under the ground and least bent back, then the one nearest the take's that moves least. So a crossing is spread ahead of the frame that needs it. The pose is drawn with that knee and the feet solve the leg with it (`ikrig.feet_knee_place`, `feet_set_knee`). A leg that asks for none of it is drawn as before, and so is one no such way is found for.

A hand whose fingers go under the ground is turned up about its wrist by the least turn that raises them all (`ikrig.lift_every`). Turned about the axis that raises the lowest alone, a finger on the other side of the wrist went down instead: one fall of 500 had its little finger 2.5 cm in the floor, none now. Each finger asks the turn to be past a line in the plane of the two level axes; the turn nearest none past all those lines changes evenly as the hand moves, with no lowest finger to change from frame to frame.

A leg folded as far as it goes, its foot still under the ground, is not turned about the hip: that drives its knee under (28 cm, `test_knockdowns` seed 451). The hand-over is planned again, and of the plans the one whose knees and ankles go less deep is kept, then the one with fewer frames that jump, then the slower (`legs_tried`, #1816). About 6 of 3,600 falls need it.

- First with that leg taken round over the ground (`legs_round`, #1701). A leg that lies one way and that the get-up has the other way turned through the floor: joint by joint, the short way from the one to the other is a standing leg's swing, straight down. Its ankle's way from the hip goes round level instead, on its own side of the body, and the knee and the foot go with it as they were turned. Seed 451, landing 3 lies with a leg straight ahead that the take has behind: its ankle was 0.55 m under the floor half way, held out of it by folding the leg under the hip and out again in ten frames, a foot at 73.5 rad/s. Taken round, its reach goes from 0.83 to 0.59 m with no fold between, 9 cm over the floor all the way, nothing faster than 12.
- Then, where that is not clean, with the hips lifted by what the foot is short of, again while one still is. In two falls the leg turned as one body before, and left a foot 17.7 cm under the floor (seed 512, landing 2) or threw a joint 122 rad/s past its take's own fastest (seed 253, landing 3); both are clean.

An arm laid along the floor turns over once, by the top (#1839). A take's arm that swings under the floor passes through straight down, which laid on the floor is no direction at all: the elbow lay to one side on one frame and to the other on the next, the upper arm rolled half over and the hand 26 cm away. Where that happens (`arm_rolls`: more than a quarter turn between two planned moments) the axis across the arm's two bones is planned over the whole get-up, turned no faster than the upper arm turns, the forearm going up over the elbow as a person's does, and ending on the take's own. An arm that rolls evenly is left alone. Over 600 seeds of 7 falls each, 4,200 get-ups, 9 change and none for the worse: the two arms that flipped went from 183 and 137 rad/s to 21 and 34, and their plans no longer jump.

### Two figures getting up together

Two figures lying against each other get up one after the other (#835): each way up is planned against what is near it, the clearer goes first (a figure whose best way goes into a body near yields to one waiting near whose way goes in less), and the other waits while its way would cross the first's, lying on as a person waits for the one in the way to rise. A way that still goes into the other's body at every turn is laid up to 0.45 m off it (#1082), and the riser's bodies pass the lying one's trunk, head and thighs along that lay (#1086), and push aside a calf, a foot or an arm. Whether two ways cross is read off the frames each plan will draw once it is held (`way_keep`), not off a straight line from the lying pose to the take: guessed so, a knee was 5 to 15 cm from where it was drawn, and two lying 0.15 to 0.3 m apart were both started "1 cm clear" and rose up to 5.1 cm into each other (#1689). A lay off that gets the way no less deep in the body is undone, not repeated. `tests/test_get_up_pair.ae` (4 checks, 2026-11-30, `83958b0e`): the second figure dropped as a full ragdoll beside the first's hips at gaps of 0.1, 0.2 and 0.3 m, turned 0, a quarter and a half round, both told on the same frame in either order, 18 runs: 0 s drawn inside each other in all of them (each way up laid as if alone, two were drawn up to 7.3 cm into each other before #835); both up 2.18 to 4.53 s after being told, each get-up planned at 2.02 to 3.42 s against its take's own 1.53; the one that yields waited up to 1.88 s, at most 1.21 s past what its plan adds to the take (bound `WAIT_MOST`, 6 s); planning 7.4 ms a figure on average and 16.6 at most, on a shared machine. About to begin, a way is read against the other's at every frame it is drawn, not only at its 20 samples a second (two knees closing at 2.7 m/s went by between two that were both clear), to the take's last frame, with the feet held where the take plants them (`way_feet`) and the knees as planned (`rise_knee`), and against the other's last pose until it has half eased into its stand. Over 96 layouts (`AE3D_PAIR_SWEEP=1`, `test_get_up_pair`) 3 touch, 0.25 s in all. A neighbour that has planned its way up and still lies there is read where it lies as well as along that way, and a way through it there is crossed even where its own should have ended by then: read as standing, it had one figure of the car plaza's layout 234 rise 17 cm deep through its legs (#1186). A way that still goes over 5 cm into one that lies waiting, laid off by all it may be, is not begun: the figure gives its turn (`gives_way`), lies on as a body to the others, and gets up once that one is out of its way or can no longer rise, or after 6 s. One about to rise reads a neighbour that has given its turn where it lies, and waits for it likewise. This holds between people told to get up: one who has not been told, or never will be, is still risen through where every way up goes into them.

A riser's leg that lies across somebody is lifted over them as it is drawn in (#1088). As the hand-over is planned, the bodies lying within 0.6 m of the riser are read once (`over_gather`): people who are down and not on their way up, and bodies with no character. Each leg as planned is checked against them, thigh, calf and foot (`over_short`), and where a part is more than 2 cm inside one, the knee's or the ankle's lift is raised by what clears it. These are the lifts that keep a leg out of the ground, so they are eased and held to the same turning speeds. The lift lets go when the take has that foot down and the feet take the weight, so a leg still swinging in stays over them. Somebody dead is read as anybody lying there is. The legs are read against them at every moment planned, 30 a second. A leg that lies under somebody is not lifted through them: under is lower than what it touches by more than it is beside it, so a calf against somebody's side still goes over. Not covered: an arm over somebody, and a ball or a crate under a leg.

## Deaths

`character.die(c, impulse, at, fall)`: the figure a ragdoll for good, as UE5's death ragdoll and PuppetMaster's dead state make it. Every body let go from the pose drawn and moving as the animation moved it (each body's velocity from its last two poses), its muscles holding that pose and easing out over `fall` seconds (0.3, `DEATH_FALL`) rather than dropping as a puppet whose strings are cut; then the blow. Its graph and mover stop; `get_up`, `act` and `resume` refuse it. Its capsule stays but no longer blocks others unless asked.

<!-- example: examples/docs/physical.ae#die -->
```aether
at = behaviour.object_position(o)
character.die(hero, core.vec3(0.0, 0.0, 0.0 - 50.0), core.vec3(at.x, at.y + 1.3, at.z))   // a ragdoll for good
```

`tests/test_deaths.ae` holds it, walking and running deaths alike (#858, #859), to what a body nothing drives can do:
- once its muscles have eased out (`character.DEATH_FALL`) no drive acts: no spring, no motor turning to a speed, no anchor, no muscle, every body dynamic;
- after it lands (a body other than the calves and feet within aephysics' `LINEAR_SLOP`, 5 mm, of the ground) its centre of mass never rises over its landing height by more than KE / (M g) plus `LINEAR_SLOP`, KE its bodies' kinetic energy the step it lands (1/2 m v^2 + 1/2 w . (I w) each), M their mass: its joints and contacts only take energy out, so its potential energy can grow by at most what it landed with;
- at rest its pelvis is under an upright kneel's hip height, (0.530 - 0.285) / 0.530 = 46.2% of standing (Drillis and Contini 1966).

2026-11-20, asset off: no drive acts in 16 of 16 deaths; the centre of mass rose 0 mm in every walking death and at most 28.0 mm running (seed 2, which lands moving 3.5 m/s and rolls up over its pelvis, of the 731.3 mm its landing allows); at rest the pelvis at most 41.95% of standing walking (seed 3), 23.93% running (seed 7).

## Injuries and joint failure

**Changing in #1026.** On this head a joint's limit is a constraint and nothing breaks. #1026 models breaking points and joint failure reported to the game; upstream, aephysics PR #208 fixed the twist reading that made a joint's angle jump between +2.5 and -2.6 rad on consecutive steps (the worst excursion over 16 throws 1.80 to 0.57 rad, 2026-11-19), and aephysics#204 tracks ankles 0.8 to 1.0 rad past their cone for 1 to 3 steps at landing.

## State

`physanim.state_write(pa, out, at)` writes each body's mode, weight and its easing (from, goal, time), its hit's share and hold, its give and muscle, and the figure's hit, limp and fall state. A character's snapshot puts it beside every body of its ragdoll and the ragdoll as its solver holds it (`physics.ragdoll_state_save`: its anchors, its joints' warm starts, its contacts with their caches), so a late joiner lays a fallen figure exactly ([networking.md](networking.md#what-a-snapshot-holds)).

## Costs

| | measured | where |
|---|---|---|
| eight people walking, a step with their ragdolls against without | 0.776 against 0.263 ms: 0.064 ms a figure (bound 0.5) | `test_physanim`, 2026-11-30, `83958b0e`, shared machine |
| the same with the physics asset on | 1.027 against 0.293 ms: 0.092 ms a figure | `test_physanim` with `AE3D_ASSET_BONES=1`, the same day |
| a figure's physical animation, memory | 0.28 MB | `bench_animlod`, the same day |
| a get-up's planning, over the steps while it lies; the most in one step | 3.11 ms mean, 14.97 at worst; 0.96 mean, 6.87 at worst | `test_knockdowns`, the same day |
| a pair's get-up planning, a figure | 7.4 ms mean, 16.6 at most | `test_get_up_pair`, the same day |

## The frozen active ragdoll: `ae3d.motion`

`ae3d.motion` (#414) was the engine's first active ragdoll, written before the pipeline: a figure whose animation is played by joint motors within a torque budget, with balance, a protective fall, staggering, writhing, keyed get-ups, sitting, kneeling and eating. It is frozen (#854): only bug fixes go in, and #860 moves its users (the plaza, the motion showcase, the horde's hand-over) onto the layers above. The character's knockdown no longer uses it (`character.knock` carries no `ae3d.motion` state, #997). Its behaviours are the reference the new layer was tuned against, so the measurements are kept here, each with the test that holds it and the commit that wrote it into the docs. The full account of how each was reached, as it stood before this merge, is [docs/motion.md at `bea4c991`](https://github.com/aether-lang-dev/ae3d/blob/bea4c991/docs/motion.md).

**Modes.** `ANIMATED` (the animation drives, the bodies follow through anchors), `POWERED` (muscles: each joint's motor drives toward the animated pose within a budget, the pelvis held upright by an anchor applying at most 600 N m), `LIMP`, and the got-to modes `GETTING_UP` and `ACTING`. Usage: `tests/test_motion_figure.ae` (`motion.on_figure`, `set_mode`, `set_get_up`).

**Torque budgets** (N m; an adult's peak joint torques, rounded; `18b6fd80`, 2026-09-24): hips 300, knees 250, lower back and chest 250, shoulders 80, elbows 60, neck 40. A motor asks for the velocity that closes the gap to the pose in 50 ms, capped at 20 rad/s. The pelvis anchor's 600 N m was measured: at 300 a figure could not hold itself up on its capsule feet; at 1,250 not even a 400 N s blow felled it. These are the torques applied; they were measured as caps of 1,200, 600 and 2,500 while aephysics' parallel joint applied at most half its cap, which aephysics#211 corrected (2026-11-19).

**The protective fall** (#479; `test_falls`, thirty falls each way, a protected figure beside an unprotected twin; `ea733e38`, 2026-10-02):

| way | protected head slower | head, protected / twin (average) | a second head impact | still within 3 s of landing |
|---|---|---|---|---|
| over backwards | 30 of 30 | 0.10 / 3.63 m/s | 0 | 30 |
| forwards | 30 of 30 | 0.84 / 3.20 m/s | 0 | 30 |
| sideways | 30 of 30 | 0.18 / 3.29 m/s | 0 | 30 |

**Stepping and staggering** (`test_balance`, `test_stagger`; `908be0f5`, 2026-10-01): a foot swings under the capture point (the centre of mass carried on by its velocity times sqrt(height / g)) once it leaves the feet by 24 cm and the figure moves at 0.25 m/s or more. From behind, standing still gives out at 255 N s, stepping stands to 360 and falls from 390; from the side, 180 standing and 210 stepping.

A step ahead or back: a swing coming down is pointed at its aim, or, where its aim is past what the straight leg reaches from where the hip will be as the foot lands, at the nearest point it does reach (`within_reach`, #1677). Pointed past its reach, the foot stopped 2.5 to 4 cm over the ground on the line to its aim and the next step began from the air. The mannequin shoved from its left at 1.0 to 1.6 m/s after four settling times (52 shoves, `test_figure_stagger`'s) falls in 3, where 33 fell before.

A step aside or ahead carries its foot along a path from where it left the ground to its landing, hip and knee solved together for it (`swing_path`, #1719), 20 cm up at its highest aside and 8 ahead: higher ahead, a fall forwards no longer goes down on its knees. Its thigh used to be pointed at the landing with the knee bent, which left the foot behind its way: it came down 20 cm behind its aim, and the leg drew the body off backwards. The mannequin shoved from either side at 1.0 to 1.6 m/s on a box and on a mesh floor, 244 shoves, falls in 3, where 69 fell before (aephysics 0251c0a). A step ahead came down 25 cm short of its aim the same way: the box man shoved from behind at 0.8 to 1.2 m/s fell in 26 of 108 and falls in none (`test_muscles`). A step back still swings its thigh to its landing: on a path, the arms went out late for a wall behind in 36 of 54 shoves. `tools/sweep_side_steps.ae` counts them, and `TRACE=k` prints one figure's steps.

A calf body that carries its foot weighs the shank and foot of de Leva's table (4.33% and 1.37% of the body), the foot's shape 24% of the two (`ragdoll_set_mass`). Scaled whole from what aephysics builds, the foot was 42% of the calf, 1.7 times a person's.

**Stance control** (#1291, #1292; `test_settle`, `test_stagger`, `test_figure_stagger`, `test_ragdoll_ik_rig`): while it stands, the stance legs hold the pelvis's height toward the clip's (2 Hz) and the trunk's tilt toward the clip pelvis's (2.5 Hz), its heading left to `hold_heading`. While a settling step shifts the weight off its foot, they also carry the centre of mass over the standing sole (a level spring at 0.5 Hz within 0.6 of the weight). On two feet, where the centre of mass goes is the clip's and the balance's (its ankle, hip and step strategies): pulled over the middle of the soles there, the IK rig shoved from behind at 0.9 to 1.1 m/s fell in 6 of 11, its first catch step held back until too late. `ae3d.physics` (`ragdoll_set_com_target`, `ragdoll_set_com_height_only`) puts the force through each stance chain as `tau = J^T F` (Coros, Beaudoin and van de Panne, "Generalized Biped Walking Control", ACM TOG 29(4), 2010), shared by how near the centre of mass is over each foot, on top of the pose servos, which hold the body against gravity. It comes back in over two steps (`COM_FADE`) and goes at once. It is off through a catch step's swing, past any step's reach, for 0.4 s after a blow at `PIN_KNOCK` or past, and while a hand braces on a wall. Between a stagger's catch steps it holds height and trunk only. Against the layer off (`AE3D_COM=0`), 2026-12-08: test_settle's first shove fells 3 of 60, not 4; standing slow on its feet past 0.12 rad takes 3.5 s in all, not 7.5; a foot bearing weight slides 0.39 m at most, not 0.57. test_stagger's side check over shove speeds 0.05 m/s either way (`AE3D_SHOVE_ADD`) fails at 2 of 11, not 8, and no side shove fells it, where 6 did; the 1.5 m/s side stagger still steps on at 2 (#1292). The showcase's mannequin, shoved from its left at 1.0 to 1.6 m/s, falls in 2 of 13, not 5. It costs 1.5 us a figure a step at 16 figures (test_motion_cost).

**Writhing** (`test_writhe`; `3c6ab111`, 2026-09-28): down and hurt, the legs draw up and let down every 1.7 s and the arms fold toward the wound; the left hip swings 0.30 rad on its back and 0.43 on its face, the pelvis drifting 1.0 to 1.3 cm.

**The crawl** (`motion.crawl(m, way)`, `stop_crawl`, `crawling`; #625, #1057). A `POWERED` figure down on its front drags itself toward the way asked on its own bodies, as a soldier crawls: both forearms together, a stroke a second (`CRAWL_PERIOD`), the elbows lifting and reaching 0.25 m ahead of the shoulders, then planting and drawing back past them, the pull carried from the planted forearm to the chest (0.45 of the body's weight an arm, `CRAWL_FORCE`), the arms sliding while they reach and the trunk and legs gripping, the other way about while they pull. Each stroke is laid out from the shoulder as it would be with the chest level and resting at its lying height, so the low arm presses and the high one lifts: laid out from the shoulder where it was, the first stroke heaved a prone body onto its side (the high forearm on a straight arm, 300 to 450 N, the chest bearing none). A body on its side rolls onto its front the way people roll (Richter, VanSant and Newton 1989): the chest and spine turn level onto the front while the pelvis grips, then the pelvis follows, both arms reaching ahead clear of the trunk. `tests/test_crawl.ae` (the box man, struck down at the chest, then asked to crawl the way its head points for 10 s; 9 checks, 2026-11-30, `83958b0e`): struck from behind it lies on its front and crawls 3.55 m along its way over 4.28 m of path (bounds 2 to 4.5 m, the head within 20 degrees, at least half the hips' path along the way); struck from its left 55 ways (2 to 4.5 m/s, straight and 10 and 20 degrees either way), 42 crawl (at least 28), 43 get half their path along the way (38), and of the 17 not on their front when they start, 15 roll onto it (0.6 of them). How it lands from the side is chance, so those are held to counts. The pipeline's crawl is a stance's gait (`ae3d.stance`, [character.md](character.md#stances-and-cover)), not yet a hurt body's on physanim (#1057 stays open for a body heaved onto its side mid-crawl).

**At rest** (`test_motion_rest`; `b2314f9d`, 2026-10-03): at 4 sub-steps a step a powered figure trembled (every body 0.56 rad/s on average); a world holding a powered figure steps in 8, and it stands at 0.0035 rad/s.

**Cost** (`test_motion_cost`; `b2314f9d`, 2026-10-03): 4 figures 59 µs each, 16 figures 37 µs, 32 figures 34 µs a fixed step.

**Keyed ways** (#825): get-ups, sitting, lying, kneeling and eating are keyed on their contacts with the feet pinned, held by `test_get_up` (`530e81a1`, 2026-09-24: no drawn bone turns more than 4.6 degrees a step), `test_sit` and `test_lie` (`f432557a`, 2026-10-19: up from lying in 3.6 s), `test_kneel` (`056a8020`, 2026-10-21: comes to kneel in 2.95 s), `test_eat` (`6e9f264c`, 2026-10-20: each palm 0.05 cm off its grip). The pipeline's equivalents are usable slots with enter and exit takes (`character.use`, #949) and get-up takes (`character.get_up`).

**Body parts** (#573): a part's own mode and strength (`set_part_mode`, `set_part_strength`), a `POWERED` part on an `ANIMATED` figure (#658; `test_part_powered`, `010eb854`, 2026-10-07: jabbed 20 N s in the face, the head drawn back 3.3 cm with the pelvis on its clip). In the pipeline this is a physanim profile.

**The horde's hand-over** (`ae3d.handover`) no longer uses it: a crowd's struck members become whole characters ([performance.md](performance.md#the-struck-of-a-crowd)).

## Limits and known issues

- Anchored arm bodies trail the animated pose 24 to 48 mm at a walk (#936).
- Drawn feet off the pose after a hit on a walker, the toe skating (#1000).
- A hard shove spins a `POWERED` figure into a somersault (#1016); a `POWERED` figure walking in place falls (#968); one standing on a walk is turned 174 degrees by its own legs (#938).
- A dying walker's forearm pressed 29.5 mm into the floor by soft contacts (#993).
- An arm the protective reach leaves overhead is swept through the floor at a get-up's hand-over (#1001).
- Joint drives stiffer than published human data (#1023).
- Milestones: #858, #859, #861.
