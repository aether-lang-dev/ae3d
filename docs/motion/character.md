# The mover and the character

Where a figure goes, and the person built on every layer: `ae3d.mover` (#856) is the controller a game drives with a velocity; `ae3d.character` (#903) puts the figure, its animator, gaits, capsule, mover, feet, eyes and ragdoll together as a person; `ae3d.stance` (#988) adds crouching, crawling and cover. The one-call path is [getting-started.md](getting-started.md); this page is what is under it.

## The mover

A game asks for a velocity over the ground and, optionally, a way to face (strafing). The mover is Daniel Holden's simulation ("Spring-It-On: The Game Developer's Spring-Roll-Call", 2021): its velocity follows the one asked on a critically damped spring with a half-life of 0.27 s (`HALF_LIFE`), its facing on another (`FACING_HALF_LIFE`), and the figure's object goes where the springs take it, through its capsule where it has one. Each step it writes the graph's parameters:

| parameter | what it is |
|---|---|
| `vx`, `vz` | the velocity in the figure's own frame (x to its left, z ahead): a 2D blend's |
| `speed` | the velocity's size: a 1D blend's |
| `moving` | on while it moves or is asked to (above 0.1 m/s, `MOVING`) |
| `turning` | the facing's rate, rad/s, to its left |
| `go` | on while a velocity is asked for (and not into a wall the capsule is against) |
| `travelled` | metres since it last stood still: what a start is played by |
| `rest` | metres to where the springs bring it to rest: what a stop is played by |
| `stop_from` | the speed the stop under way began at: what a stop take is chosen by |

The gait is chosen by the graph from the real velocity, not by the mover. A standing figure asked to go more than 30 degrees off its facing (`START_ARC`) turns where it stands first, its feet stepping it round, then starts: started at once, a forward start played while the figure turned 90 degrees and its feet crossed 110 mm. Turning on the spot, the eyes, head and chest lead by 0.15 s (`TURN_LEAD`) and the body turns no further than its feet let it, as people move the eyes and head first and the pelvis 100 to 200 ms after (Hollands and Patla, as the code cites them). Through a curve past a right angle a walker keeps 0.6 of its speed (`CURVE_SLOW`, #969).

A face ahead (a wall, a solid neighbour, or a ledge it does not walk off) is met at a walk: `mover.brake_ahead` holds what is asked into the face, along its normal, to the speed it can still brake from at 5 m/s² in the room left, and leaves what goes along the face alone. A sprint at 6 m/s square into a block turns its fastest joint 35.3 rad/s (the gaits' own 31.3); stopped dead by the block instead, a calf turned 62.6 rad/s and the feet crossed 42 mm (#1487).

`mover.future(m, t)` and `path` give the springs' way ahead, which motion matching asks for and avoidance reads. `set_follow` turns it round: the figure goes by its takes' root motion, eased toward the springs' simulation over 0.3 s and kept within 0.15 m of it.

## Starts and stops

A start is played by the distance come and a stop by the distance left to rest (distance matching, [animator.md](animator.md#transitions)), so the feet plant where the takes planted them whatever the braking.

- **Starts.** The mover sets off no faster than 1.25 times the start take's own pace where it is (`mover.set_start_pace`, as UE5's distance matching clamps a start's play rate). At 1.0 a figure stood up from an act and asked to walk off to its side went 0.86 m in 2 s; at 1.25, 1.11 m, its fastest joint setting off 95% of the takes' own plus the easing's. The gait's way is the one asked as it sets off from a stand, and from then turns only as ground is covered (`mover`'s `gait_way_step`), so a figure drifting at a few centimetres a second does not swing between its forward and side gaits.
- **Stops.** The mover brakes at the stop take's own deceleration (`clips.braking`), entered from at most 1.25 times the speed the take brakes from (`STOP_SERVES`): faster, the figure slows on its springs through its gaits first (a run to a walk). Of a stop and its mirror the transition takes the one whose feet match. Where the mover is asked to rest (`mover.rest_point`, which a use and a stop by the distance left both read), the rest is reckoned as the step brakes: at the stop take's deceleration from below the speed it serves, on any gait, the spring's acceleration dropped. Reckoned on the spring for a gait the take does not serve, a figure 5 mm/s into a side run toward a slot 0.4 m off read a rest past the slot, was asked nothing, stood, and was asked on again, never reaching it (#1536). A stop on a gait's loop holds the gait's cadence and plants its last foot in the stand's stance, so the stand takes over with no foot left to step.

A walk's stop ends within one to two steps, as people's do (Jaeger and Vanitchatchavan 1992, J Biomech 25(10); Sparrow and Tirosh 2005, Gait & Posture 22(4); #1024). The library's stops, measured by `tools/measure_stops.ae` (#1024, 2026-11-18): 19 stops, none from a run, braking from 0.63 to 1.66 m/s over 1.0 to 2.95 s and 0.38 to 2.44 m; their peak deceleration over 0.2 s 1.1 to 4.3 m/s^2.

- **Leaving a stop.** A stop under way is left for the walk, or for a start if it had come to rest, when going has been asked for `mover.GO_COMMIT` (0.15 s, about a person's simple reaction time) without a break: the graph's `go_for`. It counts only what is asked, not "go" kept on through a steered ask passing through nothing (`GO_HOLD`). Left at once, an ask that flickered for a few frames (a wall's read letting go) took a stop to the walk and back, a stepping foot drawn 30 cm on in a frame (plaza seeds 2 and 6, #1389). `test_stop_commit`: asked for 0.1 s a third of a second into a stop, it keeps the stop; asked for 0.5 s, it sets off.
- **A velocity set from outside** (#1893). A game that takes a walker's input away sets its velocity to nothing in one frame, and `mover.correct` puts it on another peer's. The pose the new velocity gives is eased into over a quarter second, as one cut by a wall is; a stop's take cut short is eased to where its distance left has it. Played at once, the rest of a stop went by in a frame and the free foot was drawn 0.25 m back. `test_velocity_cut`: no foot goes faster over the floor after the cut than the walk's own swing.

`test_stop_speeds` (the UE5 mannequin on 100STYLE's gaits, let go at each speed; 6 checks, 2026-11-30, `83958b0e`):

| from | at rest in | over | footfalls | peak braking over 0.2 s | a toe's skate | a foot after rest |
|---|---|---|---|---|---|---|
| 1 m/s | 0.78 s | 0.39 m | 2 | 1.27 m/s^2 | 0.19 mm | 0.19 mm |
| 2 m/s | 1.45 s | 1.44 m | 5 | 1.39 m/s^2 | 0.19 mm | 1.02 mm |
| 3 m/s | 1.60 s | 2.40 m | 8 | 1.87 m/s^2 | 1.15 mm | 0.17 mm |
| 4 m/s | 1.50 s | 2.99 m | 8 | 2.67 m/s^2 | 1.15 mm | 0.21 mm |
| crouch walk, 0.72 m/s, five lengths | 1.12 to 1.95 s | 0.41 to 0.71 m | | | 0.005 to 0.98 mm | 0.23 to 0.41 mm |

The bounds are 5 mm. The braking stays under 4.26 m/s^2, the hardest stop in the library (100STYLE's Neutral_SR, `tools/measure_stops.ae`, #1024). Before #1024 a stop from 3 m/s took 2.07 s, braking at a walk's arrive rate for its last 1.7 s (`test_locomotion`, 2026-11-18, `1cd0d0db`).

## Walking and running

On this line a character's walk and run are one 2D blend over its velocity: each of `character.gaits`' walks and runs (forward, back and to the side) is placed at the velocity it travels at, and weighted by the velocity the mover has. The engine tells a walk from a run by flight, the way gait studies do: a gait walks when it has a foot down at every one of 48 points of its cycle (`WALK_SAMPLES`, read off its takes' contacts), and a run has a moment with both feet off the ground. What hangs on it:
- **How it stops.** A walk rests at its second footfall on, as planned stops from a walk end in published gait termination (above). Any other gait, a run or a crouch walk, brakes at a constant rate to rest at the footfall nearest as many of its own steps as its stop take takes (`mover.set_stop_steps`), its cadence held (`animator.hold_cadence`) so its stride shortens to nothing as it slows and its feet come together as it rests. Held on a run's weights to the end, its last steps had a flight and it rested with a foot in the air. The stop lasts while nothing is asked of the springs, read from the start's rules' goal, not from what the game asks. Asked to go a new way, a figure turns where it stands first, so it stops first and then turns, as a person stops on a footfall and turns. Ended on the game's ask instead, the hold let go mid-swing and a foot was dragged 5.6 cm in a frame (#1315). The goal is read before the wall takes its share, so walking head-on into a wall does not begin a stop.
- **Turning at a creep** (#1754). Below 0.4 m/s (`mover`'s `CREEP_TURN`) the gait hardly steps, so nothing brings the feet round under a turning body. There the body turns no further than keeps the middle of the hips 4 cm short of passing either foot (`ikrig.feet_turn_hold`), a foot in the air included, and takes the rest as it speeds up and steps, or as a turn on the spot once it stands. A figure asked to run is not held. `test_turn_spot` stops a walker and asks it to creep off to the side: 114, 113 and 81 mm past the middle of the hips before, 9 mm and none after.
- **Turning after a dead stop** (#1754). A turn on the spot begins no step until the stand has faded in with both its feet down (`ikrig.STEP_DOWNS`), about 0.25 s after a walk stopped dead. The body waits for that as well as for its 0.15 s lead. Begun at the lead alone, it was up to 34 mm past a planted foot before the first step; in 72 such stops the worst is now 5 mm.
- **Which toe is held.** Blended at a pace where the gaits' stances differ (a jog's longer stance under a sprint's), the takes disagree on whether a foot is down; ikrig holds a toe that still pushes off ([ikrig.md](ikrig.md#feet-on-any-ground), the toe split).

The share of a cycle a foot is down (the duty factor: over a half walking, under a half running) is not a parameter of its own here. Walk and run as separate gait states, each played by its own pace and stride, changed by a timed, synced transition with hysteresis as UE5's Lyra does it, is #974 (open): a duty-factor split of the blend was tried there and swapped a held item's arm pose within a few frames as a figure accelerated through the band. A held item's hold at a run is #1135, and the mover's turn rate while moving, which bounds how tight a runner's bend is, is being reworked (#1150).

## The character

`character.humanoid(e, name, path, gaits, scale)` ([getting-started.md](getting-started.md)), `character.graphed(e, name, path, graph, scale)` (a graph file instead of gaits, its blends driven by the mover's parameters), or `humanoid` with null gaits and a database given by `character.match_add` (motion matching over whole captures, #906, #935). Each part stays the game's to reach: `animator_of`, `mover_of`, `feet_of`, `physanim_of`, `object_of`, `idle_state`, `move_state`.

What it adds over the layers:
- **Every frame**: `move(c, velocity, facing)`, `look(c, point)` / `look_ahead` / `look_free`, `aim(c, target)` / `aim_off` over a file's aims (`aims`), `keep_place` (turns on the spot that keep the hips over their place).
- **Slots** (`use`, `leave`, `using`; `ae3d.usable`, #949): a spot to sit, work or stand guard. The character walks there (running when asked), stops on the point facing the slot's way, and plays the slot's enter, loop and exit takes (`USE_GO`, `USE_TURN`, `USE_ENTER`, `USE_LOOP`, `USE_EXIT`). A take line may name a span of its clip, `start` and `end` seconds (#1480), so one clip that kneels, works and stands up gives a slot its three takes, each cut after the clip is retargeted whole. On UAL's `Fixing_Kneeling` (`tests/fixtures/usable/kneel.usable`), a toe skates 0.002 mm going down and 0.30 mm standing up (`test_use`). Cut outside the engine before retargeting, a planted toe slid 6 mm.
  - **From a capture** (#2111). A take line may name a `.bvh` or `.bvh.gz` file, which holds one take and so needs no take name: `loop from people/bent.bvh start 2.0 end 6.0 blend 0.5`. The capture is cleaned as a gait's is, put on the ground by its soles, and stood where the figure stands whatever part of the volume its actor was in. Nobody holds a posture twice alike, so its loop is brought round: the last `blend` seconds of the span (0.5 when the line has none) go over into its first, and the loop is that much shorter than the span. `blend` works on a `.glb`'s loop too. Every figure of one skeleton shares the take (`character.slot_takes_shared` counts them), freed with the last of them.
  - **Onto the slot quickly** (#1491). A figure that comes already facing the slot's way goes on as soon as its feet have nothing to square, with no turn's least time. A turn on the spot steps at a standing turn's pace: `ikrig.TURN_KEEP_TOE_SPEED`, 3.2 m/s at the toe, its facing on `mover.PLACE_HALF_LIFE` (0.12 s) while it turns into place (`mover.placing`, #984). People turn 180 degrees standing in 1.5 to 3 s (Khobkhun et al. 2023); a half turn now takes 1.7 to 1.8 s and a quarter 1.1 to 1.2, against 3.9 and 2.2 before #1491. Free turns keep the 0.2 s spring.
  - **Side steps** (#1491). Where the figure's `move` state steps sideways, it side-steps onto the slot facing the slot's way. That needs a `blend2` with takes going across, such as 100STYLE's `_sw` and `_sr` captures, which `animator.blend_side` reads. It does so when that gets it there and faced sooner than turning out, walking and turning back, each turn at a moderate standing turn's pace (`USE_TURN_PACE`, 180 degrees in 2 s). 1.5 m beside its slot and running there, the humanoid is on it in 1.9 s, not 4.6. A graph whose `move` blends ahead only (a `blend` by speed) walks there as before.
  - **Shuffles** (#1518). A figure with no takes going across shuffles onto a slot up to 2 m away (`USE_SHUFFLE_MOST`) when that is sooner, facing the slot's way on its standing clip, as people side-step into place. Its mover feeds no travel (`mover.shuffle`) and comes to rest on its own spring with no stop played; its feet step it, each landing a little ahead of the hips on its own side (`ikrig.feet_shuffle`), one foot in the air at a time. 1.5 m beside its slot, it is on in 2.1 s and 5 mm off the point, against 5.4 s turning out and back.
  - **Within ARRIVED** (#1637). Any figure already within 0.3 m (`ARRIVED`) of a slot whose enter does not bring it on shuffles onto it the same way before it turns and enters. That is a slot whose take lands on the feet, or one with no enter. A take that lands the pelvis or a hand is warped onto its slot (`animator.warp`); one that lands on the feet keeps the feet where the figure stands. Its go ends once it is asked nothing more, so a shuffle begun at rest is not taken as there before its first step. A gun man 0.1 to 0.28 m off a kneel knelt off it by all of that; he now kneels at most 0.32 cm off, on his loop within 2.15 s, his toes skating 0.49 mm at worst (test_use).
  - **Come to rest off it** (#2173). A figure whose walk or run rests over 5 cm (`PLACED`) off such a slot side-steps the rest the same way. One told of a slot while it walks stops where its stride lets it, up to 12 cm off.
  - **Hurried runs** (#1626). A use's run speeds up on a sprint start's law (`mover.hurry`): dv/dt = 7.2 (1 - v / 8.83) m/s^2, the force and velocity profile of Samozino et al. 2016, fitted to Standing and Maulder 2017's 5 m and 10 m splits from a standing start. The velocity's spring starts with no acceleration and peaks late. The walk's start still plays and holds the speed to its pace while it does. Onto a slot 1.67 m ahead, 1.40 s on main becomes 1.30 s; beside, 1.75 s becomes 1.67 s; toe skating 2.2 mm. A person takes about 0.9 s. The rest of the gap is the start take, a walk's setting off: neither a dash straight into the gait nor CMU 143_03's run start paid (#1626).
  - **Hurried starts** (#1626). Asked off to a side or behind, a hurried figure steps off as it turns. It does not turn on the spot first, as a walker does past 30 degrees (`START_ARC`). Its body turns as in a turn on the spot (half-life 0.2 s), and its push is `(1 + cos) / 2` of the sprint start's, by how far it still faces off its way (`mover.hurry_push`): a choice, not a measurement. From a stand it is 3 m away in 1.37 s straight ahead, 1.42 s at 90 degrees and 1.57 s behind (`test_use`). It does not stand from the moment it is asked, so a planted foot the body turns over is let go before it comes past the hips' middle: over 48 ways none does (#1777).
  - **Curved stops** (#1533, #1534). A run onto a slot turned more than 20 degrees from the way it comes curves onto the slot's way through its stop (`mover.stop_curve`) where the curve brings it round. Turned more than 1 rad (`USE_CURVE_PART`), it curves as far round as it gets and turns only what is left standing; it used to stop straight and turn it all after. Whether it runs or side-steps is reckoned from what each takes: speeding up and braking at 4.1 m/s^2 (`RUN_RATE`), 0.55 s a radian for the turned slot (`RUN_TURN_LATE`, the mean of 42 runs) and 0.13 s for a side-step's slower start (`SIDE_OFF_LATE`). Seconds until it is on the slot, turned to the left and to the right of the run:

    | Run | Turned | Before | Now |
    |---|---|---|---|
    | 6 m | 60 degrees | 4.87 / 4.88 s | 4.33 / 4.03 s |
    | 6 m | 120 degrees | 5.65 / 5.65 s | 5.15 / 4.98 s |
    | 4 m | 75 degrees | 4.27 / 4.27 s | 3.38 / 4.00 s |
    | 3 m | 60 degrees | 3.58 / 3.58 s | 2.95 / 3.82 s |

    What is left: the last stride lands on whichever foot it comes to. One that lands on the outside of the curve squares up standing, up to a second longer (the 3 m run to the right), and a 4 m run turned 90 degrees to the left brings a foot 35 mm past the hips' middle.
  - **Planned arrivals** (#1534). A run onto a slot turned up to 90 degrees from it is one move, planned before its first step (`mover.arrive`), wherever the slot is turned further than its enter makes up on its own: about 10 degrees (0.17 rad), 2 degrees (0.03 rad) for a slot held as it stands or one whose take lands on the feet. The figure sets off toward where its curve begins, not toward the slot; it curves on the run no tighter than a curving stop does (4 m/s^2 sideways, a 1 m radius), brakes as it turns, and stands on the point facing the slot's way at one of its gait's footfalls. Its body rides on the way it goes all through, so its feet step round the curve. Where it would not be up to its pace before the curve, it runs slower and keeps the one move, down to 2.06 m/s, the speed people change between a walk and a run at (Hreljac 1993, `mover.ARRIVE_LEAST`), and never slower than it goes already. Where no plan fits it goes as above, and always past a quarter turn, where it would run by the slot and come back. Seconds it is on the slot later than on one straight ahead (2.72 s for 6 m, 4.73 s for 12 m), turned to the left and to the right of the run (`test_use`):

    | Run | Turned | Curved in its stop | Planned from its start |
    |---|---|---|---|
    | 6 m | 60 degrees | 0.23 / 0.67 s | 0.23 / 0.23 s |
    | 6 m | 75 degrees | 0.23 / 1.15 s | 0.22 / 0.22 s |
    | 6 m | 90 degrees | 0.43 / 1.15 s | 0.45 / 0.45 s |
    | 12 m | 60 degrees | | 0.23 / 0.23 s |
    | 12 m | 90 degrees | | 0.45 / 0.45 s |

    It ends within 0.4 mm and 0.3 degrees of the slot, no toe skating over 2.1 mm and no foot past the hips' middle. A figure that comes to rest facing its slot with both feet where its stand has them (within `ikrig.STEP_REACH`, 0.1 m) goes on at once; it used to wait 0.05 s for a step it did not need. A 6 m run onto a kneel turned a quarter is on its loop in 3.98 s, 4.30 s mirrored before.

    The way a plan sets off along is the one it still agrees on once the figure goes along it, solved for on each step (`arrive_from`) and not taken from the step before. Taken from the step before, it overshot, and a figure's heading went back and forth by up to 3.1 degrees from one frame to the next as it neared its curve (3 m, turned 75); now by under 0.05, on every run of 2 to 6 m turned 15 to 90 degrees. A plan is asked for on every step: 9 to 24 microseconds where it fits, 0.2 ms on the one step that has to look for a slower pace.

    A person flat out covers 6 m in about 2.07 s: a start fitted to Standing and Maulder 2017's splits and a stop at `mover.HURRY_BRAKE`. The rest of the gap is the run's 3 m/s. The curve swings up to 1.2 m wide of the straight line (6 m, a quarter turn), and a use steers round nothing, on the curve or straight. A figure that changes its mind leaves the plan at the next step: `mover.arrive` is asked on every step or it ends.
  - **Dashes** (#1557). A figure sent running onto a slot (`use(c, u, slot, true)`) stops in a hurry: at the first footfall it can rest at braking no harder than `mover.HURRY_BRAKE`, 5.7 m/s^2, the least of soccer players' peak decelerations in match play (Harper et al. 2022, Sports Med 52), instead of at its gait's own stop, which for a walk is its second footfall on (`mover.stop_lands`' `hurry`). A side-step onto a slot is stopped the same way, and its velocity's spring is a side step's (`mover.side_steps`, the shuffle's 0.12 s half-life): on the walk's spring its acceleration was its pace's, and a side run at 1.45 m/s took a second to reach it. Paddock's rear jack man, sent onto his jack's handle from beside the car's path:

    | Slot | Before | After | A person's start and stop |
    |---|---|---|---|
    | 1.6 m ahead | 1.78 s | 1.33 s | 0.87 s |
    | 1.9 m ahead | 1.70 s | 1.53 s | 0.95 s |
    | 1.6 m aside | 2.12 s | 1.67 s | 0.87 s |
    | 1.9 m aside | 2.13 s | 1.83 s | 0.95 s |
    | 1.78 m diagonal | 2.18 s | 1.80 s | 0.92 s |

    What is left: its first 0.25 s keep to a walk's start take's pace, and its side run's own pace, 1.45 m/s, bounds a dash sideways, where a person 1.9 m off turns and runs.
- **Acts** (`act`, `act_stop`, `swing`): a take played over everything, a swing of a held item.
- **Loads**: a load in its hands (`ikrig.hands_load`) leans its trunk away and slows it by half the load's share of its mass (`LOAD_SLOW`: 20 kg on a 75 kg person slows its walk by 13%; `laden_pace`).
- **A hurt leg** (`hurt(c, side, bears, after, hip)`, #1039): a leg that bears less of its load than it did is favoured, on the figure's own gait, with no take of a limp.
    - The gait's time runs faster while that leg stands alone and slower while both feet are down, and the body moves by the same time, so each foot covers over the ground just what it does in the sound gait and none slides.
    - The trunk leans over the leg that bears it. With `hip` it leans over the hurt side while that leg stands, which spares the hip.
    - It goes slower: half its speed at most, and never faster than 0.5 m/s over the share spared.
    - `after` seconds pass before it shows, as pain is masked just after a blow. How bad an injury is and when it heals is the game's.
    - `tests/test_hurt_leg.ae` walks the UE5 mannequin at 1.1 m/s for 12 s a case. The amounts are the engine's own, not a study's.

    | (2026-12-29, Windows) | hurt leg alone on the ground | the other alone | both down | trunk leans | speed |
    |---|---|---|---|---|---|
    | sound | 0.44 (left) | 0.40 | 0.15 | 0.1 degrees | 1.10 m/s |
    | the left bears 0.7 | 0.36 | 0.44 | 0.20 | 1.7 degrees off it | 1.03 m/s |
    | the left bears 0.4 | 0.32 | 0.50 | 0.18 | 3.3 degrees off it | 0.91 m/s |
    | the right hip bears 0.4 | 0.33 | 0.48 | 0.18 | 1.4 degrees over it | 0.92 m/s |
- **Avoidance** (`set_avoidance`, #956): other characters' paths looked at 4 s ahead in 0.1 s steps (`AVOID_HORIZON`, `AVOID_DT`), 6 cm kept between capsules beyond their radii. Somebody thrown is steered round where they will lie: they fly on at their speed until their hips are down, lose there 0.66 of the speed they come down at (`LAND_SLOWS`) and slide to a stop at 6.5 m/s^2 (`SLIDE_SLOWS`, Searle's drag for a thrown person).
- **Obstacles** (`obstacle_add(rigidbody, half_x, half_z)`, `obstacle_remove`, #1187): a body walkers steer round, like Unity's NavMeshObstacle. A car, a cart or a crate on a rigidbody, its footprint a box read as discs a quarter metre apart along its edge, each carried at its own velocity, the body's turn included. A moving body does not steer round the walkers, so it is a velocity obstacle, as RVO and ORCA read one. A way that meets it within the horizon costs more than any turn (`OBSTACLE_MEET`). Standing still is one of the ways, so a walker takes the least turn that clears the body, or waits for it to pass. `test_walk_round_car` crosses the lane of a car going at 5 km/h, pulling away and backing, and walks at its nose as it comes, over 8 seeds each. The walker keeps at least 0.31 m off the car's box in every case and gets where it was going. Not made an obstacle, it walks into the car's side or nose.
- **Ledges** (`set_ledges`): a person keeps to the ground it walks on, and stops at an edge or goes along it. A face too steep to stand on is not an edge by itself (#1780): a low body on the floor is walked up to as any body is, and a kerb with a sloped side is stepped down where the ground goes on within a step height at its foot. A steep side that falls further is an edge.
- **Making room** (`room_made`, #1234): a figure asked nowhere, with somebody on the ground under its capsule, steps out from over them by the way that keeps least deep in them, at 0.6 m/s (`ROOM_PACE`), facing as it faced, until its stop comes to rest 6 cm clear. So does one who walked to a stand with less than 20 cm between its capsule and another's who stands (`ROOM_APART`, #1938): their knees went through each other face to face. A way that a wall or a neighbour blocks is not tried again. One that acts, uses a slot or does not avoid others stays where the game put it, and so does one that never walked, beside others who stand. One asked to walk that stands over somebody steps out the same way first, then is steered on.
- **Low sides** (#1837): solid ground beside the way that is too high to step onto and lower than the capsule's upright part (0.35 to 0.65 m) is steered round, seen 3 s ahead, and passed a capsule's radius off. The capsule's round bottom alone let the body within 13 cm of it, where the feet have no room. One the way asked goes into more squarely than 30 degrees off its line (`RIM_BRUSH`) is where the figure is sent, and is left to its capsule. On for a character that avoids others (`set_avoidance`). `tests/test_walk_by_ledge`.
- Stances (`ae3d.stance`, below), and the physical calls: `hit`, `shove`, `knock`, `get_up`, `die` ([physical.md](physical.md)).
- **Scale**: made at `scale` of the file's size, its capsule, strides and feet at that size (#943).

What `test_humanoid` holds (the UE5 mannequin on 100STYLE's neutral gaits, 26 checks; 2026-11-30, `83958b0e`):

| | measured | held to |
|---|---|---|
| walking ahead 4 s at 0.8 m/s: its way; a toe's skate | 0 degrees off; 1.76 mm | 10 degrees; 5 mm |
| let go: three seconds on | 0 m/s, on its stand | under 0.05 m/s |
| turned round on the spot | 179.9 degrees in 1 step; a planted ball slid 2.74 mm | one pivot; 5 mm |
| to its left facing ahead (strafing) | 0 degrees off its way; its facing 0.0004 degrees off | 10 degrees |
| told to look 50 degrees aside | its head 0.46 degrees off the point | 3 degrees |
| aiming ahead and up on a file's pistol aims | the right hand 73 cm higher | 25 cm |
| up and down five 0.2 m stairs on its capsule: a sole into them; a planted toe | 0.001 mm; 1.76 mm | 5 mm; 5 mm |
| a 20 degree ramp: a sole into it; a planted toe | 0.003 mm; 2.67 mm (46.8 before #1093, as `51b0dca2` measured it) | 5 mm; 5 mm |
| setting off from a stand: the fastest joint against the takes' own plus the easing's | 95% at most; no foot past the hips' middle | 100%; never |
| on a database (motion matching), turned on the spot and sat on a stool and back: the fastest joint; a toe | 17.7 rad/s (the takes' own 22.1); 0.50 mm | the takes' own plus the easing's; 5 mm |
| on a graph file at 1.2 to 8.5 m/s: a toe | 2.69 mm at worst | 5 mm |

`tests/test_locomotion.ae` holds the character to what the retired locomotion module was held to (13 checks; 2026-11-30, `83958b0e`, as on 2026-11-19 at `bea4c991`): its speed changes at 4.53 m/s^2 at most (6 allowed) and its facing turns at 2.47 rad/s at most (4); let go from a run at 3 m/s it rests in 1.25 s; up a 0.2 m step the pelvis climbs at 1.07 m/s at most (1.2 over the walk's own bob of 0.23); 20 kg at its side leans it 0.2 rad away; laden, it walks at 1.017 m/s, the 1.2 asked less half the load's share of its 65.6 kg.

## Stances and cover

`ae3d.stance` (#988): stand, crouch and prone on a parameter `stance`, the game choosing which, as UE5's crouch and a cover system's take-cover, move, peek and leave read together. Crouch idles and walks come from a file's takes where it has them (Universal Animation Library's `Crouch_Idle_Loop`, `Crouch_Fwd_Loop`), and the ways it lacks are made from the standing gaits by lowering the pelvis with leg IK and leaning the trunk, by as much as the file's crouch is lower and leant than its stand: measured, not guessed. Prone and the crawl are made from the stand. A crawl's clock goes as far as the body does and no further (`animator.CADENCE_WAY`), and it rests as its last pull left it, the limbs on the ground where they were (#1031): the feet's IK is off while a figure lies, so nothing else holds them. Set off, each hand and foot the crawl begins with on the ground stays where it lies until its own first swing; those it has in the air are lifted first and carried across after, and a stop lets them down across first (`crawl_hold`). The capsule follows the stance, raised only where there is room. Lying, its length along the ground is met by the world too ([`character_set_lying`](../physics.md#characters)), as far as the prone and the crawl reach before and behind it; asked to lie down where there is no room for that, it stays crouched (`stance_waiting`) and lies down once there is (`test_prone_room`, #996). The others meet that length too and walk round its ends, as they do the body of one struck, whose capsule stays standing where the blow met it ([`character_set_down`](../physics.md#characters), `test_lying_people`). Cover is a wall's face along the ground, its height and the way out; in cover the figure faces out with its back laid on the wall, moves along it, peeks past an end or over low cover and aims. `tests/test_stances.ae` holds it. Where the wall turns, `cover_move` goes round its corner and on at the same speed the same way (#996): round an outside corner it steps out past the wall it leaves before it goes along the next, and an inside corner is where the wall across its way stands (`test_cover_corners`: all four corners of a block, both ways, and into a wall across).

## State

`mover.state_write` (22 floats, `STATE_FLOATS`): the springs' velocity, acceleration and facing, what was asked, the distances come and left, the braking under way. `character.state_write` (`STATE_FLOATS`): what it was asked (velocity, facing, look, aim), what it is doing (paused, an act, a get-up and where it was laid, dead) and the way it last steered. Both go into a figure's snapshot ([networking.md](networking.md#what-a-snapshot-holds)).

## Costs

A full figure's frame by system on one thread (`bench_animlod`, #862, 2026-11-09 then 2026-11-10): the mover 2.5 µs, steering 1.35 ms for the people plaza's crowd (from 2.78), the whole figure 34.5 µs on one thread. Today's: [performance.md](performance.md).

## Other gaits for a while

`character.gaits_to(c, gaits, seconds)` puts a living character on another `Gaits`, and the same call puts it back (#1774): a pushing walk, a limp, a carry. Its states stay and play the other gaits' takes, as Unity's AnimatorOverrideController and UE5's linked anim layers do, so its stances, uses and a game's own transitions go on working.

- **Make the takes first.** `gaits_ready(c, gaits)` reads and retargets them, at load. Without it the first `gaits_to` for a figure's file does that in the frame that asks.
- **When it begins.** Walking, at the next footfall, half a stride on at the most; both walks then play in step and one is mixed into the other (`animator.blend_over`). Standing, at once. Setting off, stopping or already changing, once that has ended. `gaits_of(c)` is the gaits it moves on now.
- **Freeing.** A character holds every gaits it has been on until it is freed. `gaits_free` may be called at any time.
- **What it leaves.** A crouch keeps the takes it was made with. A saved state (`ae3d.netanim`) does not say which gaits a character is on: a peer puts it on them itself.

`test_gaits_to` (16 checks; the UE5 mannequin at 0.8 m/s, 100STYLE's neutral walk to UAL1's `Push_Loop` and back, over 0.5 s, asked at 60 points of the stride each way):

| | worst joint | worst toe slide | trunk |
|---|---|---|---|
| Its own walk, no change | 16.8 rad/s | 0.47 mm | 2.6 degrees |
| Changed, begun wherever it was asked | 33 rad/s | 3.1 mm | |
| Changed, begun at a footfall | 25.4 rad/s | 0.50 mm | 30.1, and 2.4 back |

## Limits and known issues

- Stops from a run (#1024, open): on this head 1.25 s from 3 m/s in `test_locomotion` and 1.60 s in `test_stop_speeds`, from 2.07 s before; the trailing heel drops 12 mm in a frame four frames after rest at 2 m/s (#1024).
- Turning stops are classed but never played (#1029).
- A figure asked only a way, not a place, goes round a goal inside its turning circle until its turn has taken too long, then stops and turns (#973). Told the place with each ask (`mover.goal_at`), as `use` tells it, it stops for it at once. A sharp turn mid-walk crosses the feet up to 169 mm (#969).
- Walk and run as separate gaits with a timed change (#974).
- Stances and cover, what is left (#996). Traversal (jump, vault, mantle, ledges, ladders): #986.
- About 20 behaviour checks have no character-level twin yet (#903).
