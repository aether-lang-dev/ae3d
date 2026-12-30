# The animator and its graph

`ae3d.animator` owns a figure's joints. One animator a figure evaluates one pose a fixed step and writes it to the joints once; nothing else writes them. A game sets parameters (a speed, a switch, a trigger, a layer's weight, a point to look at) and never touches a bone. The program is [`examples/docs/graph.ae`](../../examples/docs/graph.ae). Issues: #856 (closed), #903, #911.

## What it evaluates, in order

1. **The current state**: a take (looping or not, with or without its root motion), a blend space along one parameter or over the ground's two directions, a motion matcher, or a held pose.
2. **The transition into it**, inertialized: the new state plays from where it enters, under an offset that decays. Cut into while still easing, the body from the spine up eases over no less than was left of the first change (#1048); the hips and legs over what they are asked.
3. **Layers** over it: a take blended over a mask of joints, or added as its difference from its first frame.
4. **Aim offsets**: poses aiming at their yaw and pitch, blended at the aim asked and added over a chain.
5. **Breathing and the face**: a standing figure's breath and weight shift; blinks and saccades (#910).
6. **IK** (`ae3d.ikrig`, [ikrig.md](ikrig.md)): feet, the trunk's aim, the whole body, hands, look.
7. **Root motion**, when it is on: the state's travel and turn moved onto the figure's object, or through its capsule.
8. **Secondary motion** (`ae3d.springs`): spring chains and jiggle on what the takes do not drive.
9. **Steps after the graph** (`add_post`), in the order added: what they draw is shown (`show`, `pose_shown`), while the graph goes on from its own pose (`pose_now`). `ae3d.physanim` is one ([physical.md](physical.md)).

It runs at the fixed step (#985), in `engine.FIXED_POSE` after the physics, or in `FIXED_ANIMATION` before it with `set_fixed` (what `physanim.attach` sets, so the bodies chase this step's pose). The frames between two steps draw between the steps' two poses. Every animator of a step group is evaluated on the job pool ([performance.md](performance.md#the-job-pool)).

## A graph, call by call

The Rigify mannequin on its own idle, walk, jog and sprint: a stand, and the three gaits blended by speed.

<!-- example: examples/docs/graph.ae#graph -->
```aether
o = figure.figure(e, "Runner", FIGURE)
a = animator.attach(e, o)                              // the figure's joints are the animator's now
r = animator.rig(a)
idle = animator.add_state(a, "idle", animator.take(a, "Idle_Loop", false), true)
move = animator.add_blend(a, "move")                   // one parameter: the speed
names = ["Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop"]
k = 0
while k < 3 {
    t = animator.take(a, names[k], false)              // read once, freed with the animator
    animator.blend_add(a, move, t, clips.speed(t))     // each gait at its own measured speed
    k = k + 1
}
animator.bind(a, move, "speed")                        // the mover writes "speed"
go = animator.add_transition(a, idle, move, 0.35)
animator.transition_when(a, go, "speed", animator.ABOVE, 0.25)
halt = animator.add_transition(a, move, idle, 0.4)
animator.transition_when(a, halt, "speed", animator.BELOW, 0.1)
animator.play(a, idle, 0.0)
```

A mover drives it ([character.md](character.md#the-mover)). The game's side of a mover is stepped in the scripts' group of the fixed step, before the animators read the parameters it writes:

<!-- example: examples/docs/graph.ae#fixed -->
```aether
// The game's side of a mover: what it asks, stepped at the fixed step in
// the scripts' group, before the animators read the parameters it writes.
struct Walker {
    m: *Mover
    asked: Vec3
}

walker_fixed(state: ptr, e: *Engine, dt: float) {
    w = state as *Walker
    mover.ask(w.m, w.asked)
    mover.step(w.m, dt)
}
```

<!-- example: examples/docs/graph.ae#mover -->
```aether
w = heap.new(Walker)
w.m = mover.mover_new(a, o)
b = engine.behaviour_new("walker", w as ptr)
b.fixed_update = walker_fixed
engine.add_behaviour(e, b)
```

Asked 3 m/s, the graph plays `move` at 2.999 m/s; let go, it plays `idle` (`examples/docs/graph.ae`, 2026-11-19, `bea4c991`).

What goes over it, set once:

<!-- example: examples/docs/graph.ae#over -->
```aether
animator.set_feet(a, ikrig.feet_new(r, o))             // feet locked on the floor while the take plants them
animator.breathe_on(a, 1)                              // breath and weight shift while it stands
flinch = animator.add_layer(a, animator.take(a, "Hit_Chest", false), 0 - 1, true, false)   // additive, once
aim = animator.add_aim(a, pose.human(r, pose.SPINE_01))   // an aim offset over the spine
animator.aim_add(a, aim, animator.take(a, "Pistol_Aim_Neutral", false), 0.0, 0.0)
animator.aim_add(a, aim, animator.take(a, "Pistol_Aim_Up", false), 0.0, 0.7)
animator.aim_add(a, aim, animator.take(a, "Pistol_Aim_Down", false), 0.0, 0.0 - 0.7)
```

And driven each frame, by parameters only:

<!-- example: examples/docs/graph.ae#each_frame -->
```aether
animator.layer_weight(a, flinch, 1.0, 0.1)             // a flinch over the run
animator.set_aim(a, aim, 0.0, 0.3, 1.0)                // aimed a little up
animator.look_at(a, core.vec3(3.0, 1.6, 8.0), 1.0)     // the head on a point
```

## A graph from a file

`ae3d.animgraph` reads the same graph from a file, call for call, as Unity's Animator Controller and UE5's state machines are assets rather than code:

<!-- example: examples/docs/graph.ae#file -->
```aether
o = figure.figure(e, "Filed", FIGURE)
a = animator.attach(e, o)
g = animgraph.load(a, GRAPH)                           // the same states, read from a file
animator.set_feet(a, ikrig.feet_new(animator.rig(a), o))
m = mover.mover_new(a, o)                              // writes "speed", which the file's blend reads
```

`tests/fixtures/graphs/gaits.graph`, which the program reads:

```text
take idle Idle_Loop
take walk Walk_Loop
take jog Jog_Fwd_Loop
take sprint Sprint_Loop
state idle idle loop
blend move speed
  walk measured
  jog measured
  sprint measured
end
transition idle move 0.35
  when speed above 0.25
end
transition move idle 0.4
  when speed below 0.1
end
play idle
```

The file's statements: `take` (a take of the figure's file, or `from` another file, retargeted; `root` takes its root motion out; `start` and `end` cut it to a span of its clip, after it is retargeted whole, #1480), `capture` (a BVH, retargeted, with `straighten` and `cut_loop`), `mirror`, `state`, `blend` and `blend2` (one or two parameters, each take `measured` or at a value), `matcher`, `transition` (`when` a parameter is `above`, `below`, `is`, `is_not`, `triggered`, or `when ended`; `crossfade`, `synced`, `match`), `layer` (`additive`, `loop`, `from` a joint), `aim`, `play`. Joints are named as UE5's mannequin names them or by the rig's own names. The full grammar is the header of `src/ae3d/animgraph/module.ae`. A game finds the parts by name (`animgraph.state_of`, `layer_of`, `aim_of`, `take_of`) and drives them by parameters (`animator.set_float`, `set_bool`, `trigger`). A file's takes are made once for a figure file and its skeleton and shared by every figure loaded on them (#992).

## Blend spaces

- **One parameter** (`add_blend`, `blend_add`): each take at a value, usually its measured speed. The blend picks its weights from the parameter and bends its pace so the feet carry the ground at the speed asked, within 0.5 to 1.75 times each take's own (`PACE_LEAST`, `PACE_MOST`); past that the next gait up should be playing.
- **Two directions** (`add_blend2`, `blend_add2`, bound to `vx`, `vz`): weighted by polar gradient bands, a radian of turn counting as two of the speeds' relative difference (`TURN_WEIGHT`, after Rune Skovbo Johansen, "Automated Semi-Procedural Animation for Character Locomotion", MSc thesis, Aarhus University, 2009, as Unity's freeform directional blend).
- **In step.** A blend's takes share a phase from each take's left footfall (0) to its right (0.5), as Unreal's sync groups keep markers: every left foot comes down together.
- **A person's step** (`blend_cadence(a, s, CADENCE_HUMAN)`, or `cadence human` in a graph; `walk_step`): a walking blend played at the step a person with legs that long takes at the speed asked, not at the takes' own. The law is fitted to the 42 adults of Fukuchi, Fukuchi and Duarte's public gait dataset (PeerJ 6:e4640, 2018): step = leg x 1.1166 x Froude^0.5166 / 0.960, the last term their steps over the ground against the treadmill. The last walking take stands 0.15 m/s under the walk-to-run speed (2.06 m/s, `WALK_RUN_BAND`), so the walk is held up to it and not mixed with the run. Before, a 1.6 m/s walk drew in the jog and stepped 0.68 m at 141 a minute, against a person's 0.78 m at 123 (#1238). The change from a walk to a run and the runner's stride frequency go by the leg too (`walk_run_speed`, `run_strides_of`): people of any size change gait at a Froude number of about 0.5 (Kram, Domingo and Ferris 1997), which is 2.06 m/s on legs of 0.87 m and 1.64 on a child's of 0.55 (#2158).
- **A gait change over a stride** (`ease_gait`): the running share across the walk-to-run pair moves toward the share the speed places over at least one cycle of the blend as it plays, as a person changes from a walk to a run within a stride (Segers et al. 2006, Gait Posture 24(2)). At the share the speed places, the weights are the same as before. Placed by the speed alone, a figure speeding up at 3 m/s a second crossed the 0.15 m/s band in four frames: the blend's speed went from 1.9 to 7.5 m/s (UAL1's jog plays 5.9 m/s), its stride was cut to 0.28 of the jog's, and the swinging foot turned 29.4 rad/s every lap of the showcase (#1531).
- **A 2D blend's too** (#1559). A 2D blend (`add_blend2`, the character's gait) eases the same share: its weights taken where it walks and where it runs along its way, the fastest walking sample and the slowest running one within 45 degrees of it (`walk_run_2d`), mixed by the eased share. It is eased only down, while the figure is slower than when the share last matched its speed; speeding up, it is the speed's at once (eased then, a sprint from a stand kept half its weight on the walks at 3.5 m/s and threw a toe 5.4 m/s past its clip). While a stop holds the gait's cadence (`hold_cadence`) the share moves over the cycle as played. Crossing as fast as a stop's speed fell, a figure's run ahead went to its walk in 0.2 s, its elbow turned 100 degrees in 0.1 s and its fingertips reached 9.6 m/s in the figure's frame (11.9 braked at 5.7 m/s^2, #1557); eased, 9.1 m/s, its hand's own swing. A 2D blend asked to stand keeps the way it last went (`param_2d`): at nothing its gradient bands have no way, and its weights went from 0.91 of its walk ahead to a quarter of each of four walks in the frame it stood.
- **A gait's rise and fall** (`bob_hold`, #1526): from 1.6 m/s (wholly from 2.2) a looping blend's pelvis goes up and down no more than `BOB_MOST`, 9 cm a stride, as a person running carries it 6 to 10 cm (Cavanagh and Kram 1989; Heiderscheit et al. 2011). Each playing take's pelvis mean and travel are read once from its frames and weighed as the takes play; the pelvis's height about that mean is scaled into the band, the planted feet kept where the take has them (`ikrig.feet_set_raise`) so the legs straighten under a landing. UAL1's jog and sprint, 20 to 24 cm, run at 9.1. UE5 does the same with stride warping's pelvis adjustment or a Control Rig pelvis offset.
- **Orientation warp** (`orient_warp`): the feet turned up to 15 degrees (`ORIENT_MOST`, eased over 0.1 s) onto the velocity where a blend by direction is off its way; UE5's default cap is 90 degrees.

Measured (`test_anim_pipeline`, 2026-11-19, `bea4c991`): the 1D blend's feet carry the ground at the speed asked within 0% from 1 to 8 m/s; the 2D blend at 8 directions and 0.6, 1.0 and 1.3 m/s slides a planted toe 0.49 mm at worst (held to 5 mm), its speed 2e-14% off the speed asked; idle, walk, jog, sprint and back, in step, turned no joint faster than 35.80 rad/s against the takes' own 35.54 (held to the takes' own plus 2%).

Measured (`test_walk_cadence`, 2026-12-08): walked straight on the RIGIFY figure at 0.8, 1.2 and 1.6 m/s, its alternate-foot touchdowns counted over 6 s: steps 0.545, 0.672 and 0.754 m against the law's 0.545, 0.673 and 0.780; 88, 108 and 127 steps a minute against 88, 107 and 123 (held to 5%); a planted toe skated under 0.5 mm (held to 10). Run at 2.5, 3.5 and 4.5 m/s: steps 0.909, 1.227 and 1.525 m at 165, 173 and 177 a minute, against a runner's 0.909, 1.228 and 1.525 m at 165, 171 and 177 (`run_strides`: 75.01 + 3.006 v strides a minute, van Oeveren et al. 2019). Played at UAL1's jog's own 129 steps a minute, the figure stepped 2.10 m at 4.5 m/s (#1236).

## Transitions

`add_transition(a, from, to, seconds)` with conditions (`transition_when`: a parameter `ABOVE`, `BELOW`, `IS`, `IS_NOT` a value, `TRIGGERED`, or the state `ENDED`). `from` may be `animator.ANY`.

- **Inertialized** by default (David Bollo, "Inertialization: High-Performance Animation Transitions in Gears of War", GDC 2018). At a change the new state plays from where it enters; the offset from the pose drawn the frame before, and the speed it was changing at, decay to nothing along a quintic over the transition's time. Only one clip plays, so no foot is dragged between two strides. A joint's offset takes 31 floats: its axis and four quintics (`INERTIA_FLOATS`).
  - `ease_head_by(a, rate)`: the next one turns the head on the chest no faster than `rate` radians a second, the neck and head taking as long as that needs and the rest of the body the transition's own time. It is for a change between poses that look different ways. A get-up's hand-over to the stand asks for 2 rad/s (#1937).
- **Cross-faded** (`transition_crossfade`): halfway through a 0.6 s cross-fade from the idle to the walk, two poses 83 degrees apart, the pose drawn was 42 degrees from one and 43 from the other (`test_anim_pipeline`, 2026-11-19, `bea4c991`).
- **Synced** (`transition_synced`): the next gait taken at the stride's phase.
- **Whichever's feet match** (`transition_or`): of a stop and its mirror, the one whose feet are where the walk's are.
- **Matched** (`transition_match`): entered at the time in the target whose feet best match the pose drawn, and never so late in a take that it hands on before a quarter of the change is over: a start entered on its last step played one frame, and the walk took a figure still standing, its front foot at 44 rad/s (#1788).
- **Played by distance** (`clock_by`, `clock_from`, `clock_pace`): a start played by the metres come since the figure stood, a stop by the metres left to rest, so its feet plant where the clip planted them whatever the braking. This is distance matching as Epic showed it for Paragon (GDC 2016); the code and the issues name no paper. A start counts from its take's move-off (`clock_from(clips.moving_at(...))`), and the mover holds the start's pace to `set_start_pace` times its own: counted from its first frame and outrun by the springs, 100STYLE's StartStop start raced up to 28 times its pace (#937).
- **A gait timed by its way** (`blend_cadence(a, s, CADENCE_WAY)`, #1031): the blend's clock goes as far as the figure does, with no least pace, and a stop does not hold it. For a gait whose limbs no IK holds, such as a crawl's. `transition_enter` starts it at a phase the game knows.
- **Stops that rest** (`transition_rests`, `hold_cadence`): a stop on a gait's loop holds the gait's cadence and weights and plants its last foot in the stand's stance ([character.md](character.md#starts-and-stops)). Each foot turns toward that stance over the swing before it lands (`ikrig.feet_set_stance_swing`), so it lands on the heading it stands on: at most 1.5 degrees in the frame it is planted over 12 stops from 1.4 to 2.8 m/s, where a turn taken at contact took up to 12.7 (`tests/test_stop_settle.ae`).

## Motion warping

A take whose root moves the figure (`set_root_motion`) can be bent so that a part of it is at a point, the figure facing a way, at a time in the take: a hand on a ledge, a foot on the far side, a pelvis on a seat. The take keeps its shape. What it lacks of the way is spread over the window as the take travels (as its time passes, where it hardly travels), so the part is there at the window's end and not before.

- **One, from now** (`warp(a, state, until, point, facing, slot)`): bent however far it takes. The character's seats and handles use it.
- **Windows** (`warp_window(a, state, begins, until, point, facing, slot)`): each has a start and an end, in the take's own seconds, and several can be set on one take, each after the one before. Begin one as the part leaves what it stood on and end it as the part lands. Between two windows the take is its own. A vault is two:

<!-- example: examples/docs/over_wall.ae#windows -->
```aether
animator.play(a, vault, 0.1)
grip = animator.warp_window(a, vault, toe_off, hand_down, ledge, over, pose.HAND_L)
land = animator.warp_window(a, vault, hand_off, foot_down, far_side, away, pose.FOOT_R)
if land != animator.WARP_SET { println(animator.warp_answer(land)) }
```

- **Height** (the last argument). `WARP_FIGURE`: the whole figure goes up or down, its object too, with the window's travel. `WARP_BODY`: the pelvis is raised or lowered over the feet, which stay (`lift_to`). `WARP_LEVEL`: over the ground only. Left out (`WARP_PART`), it is `WARP_BODY` for the pelvis and `WARP_FIGURE` for any other part. From the first window that moves the figure whole to the last window's end its capsule is held up (`physics.character_carry`). Gravity has it again after that.
- **What it refuses.** A window that asks more than the body has is not set, the take is left as it was, and `warp_window` answers why. Nothing is bent part of the way in silence. `warp_asks` gives the same three measures, each as a share of what there is, for a game to choose among its takes by:

| answer | what is asked | of what |
|---|---|---|
| `WARP_FAST` | the pelvis's straight way over the window, by its time | the fastest the take itself carries the pelvis in the window: past it, it could not be there though it went at its fastest all the way |
| `WARP_REACH` | the furthest a hip is from the ball of a foot planted under it, the foot held where it was set down | the thigh, the shin and the foot laid end to end: past it, the foot is dragged |
| `WARP_TURN` | the speed at which the turn the take lacks carries the joint furthest out | that same fastest |

`WARP_NONE` is no such take playing or no such part, and a foot asked for by `WARP_BODY`. `WARP_TIME` is a window behind the clock, over the one before it, or past the take. Asked for past two bounds, it answers with the one asked for most.

- **At a slower rate** (`set_every`) an evaluation goes no further than the first frame at or past the next beginning or end of a window, so each part is on its point on the same frame as at the full rate.
- **Let go of** when the take is: its state played again or another one, the figure paused, or its root motion turned off. A capsule brought up onto something keeps no speed upward from its last window.
- **On a character** play the take as an act (`character.act`). It neither falls nor lands while the act has it, and an act begun in the air of a jump is the end of that jump.
- **In a snapshot** (`state_write`) the windows go with the rest, the capsule held up on the other peer as well.

### Over an obstacle

Three things a take over a wall needs besides its windows (#2016). Each lasts as long as the windows do and goes with them.

<!-- example: examples/docs/over_wall.ae#over -->
```aether
animator.play(a, vault, 0.1)
animator.warp_through(a, wall)
grip = animator.warp_window(a, vault, toe_off, hand_down, on_top, over, pose.HAND_L)
land = animator.warp_window(a, vault, foot_from, foot_down, far_side, away, pose.FOOT_R)
hold = animator.warp_hold(a, vault, pose.HAND_L, hand_off)
```

- **The object let through** (`warp_through(a, object)`): from the first window's beginning to the last one's end the figure's capsule does not meet it ([`physics.character_pass_object`](../physics.md)). Every other character does. Have the last window land clear of it, by the capsule's radius.
- **The feet are the take's** from when each leaves the ground until the window that lands it, or until the last window ends where none does. Until then a foot has no ground under it to step up on. Its leg is eased off the ground's solve and back onto it over 0.1 s (`ikrig.AIR_EASE`), and the pelvis is not let down for it. `ikrig.feet_set_taken` does it for one foot, for a mover of your own.
- **A hand kept on its point** (`warp_hold(a, state, slot, until)`): from the end of its window until `until` seconds into the take. The body goes on, and the arm alone is solved from its shoulder to the hand, which stays as it was put down, its turn too. Then it goes back to the take's place in 0.15 s (`ikrig.RELEASE`), or longer where that would be faster than the take ever carries the pelvis.
  - Set the windows after it first. The way the body goes by is read through them, and a hold that would take the shoulder further than the arm reaches is refused (`WARP_REACH`). `warp_hold_asks` gives the share, as `warp_asks` does.
  - A hand has one hold to come at a time, and may be on another's point meanwhile: up a ladder, one rung after the last.
  - At a slower rate (`set_every`) the hand is on its point on the frames evaluated. Between them it is eased with the rest of the pose.

A physical figure's bodies follow the pose as kinematic bodies, which static geometry does not stop. What the take puts inside the wall goes in: the windows say where the parts are, and nothing keeps the rest of the body out.

### Which take, for the ledge ahead

`physics.ledge_ahead` finds what stands in a character's way ([physics.md](../physics.md)). A `Way` says how one take goes over or onto such a thing: each window with what of the ledge its part is brought to, and a hold. Make one a take, once, from what the take does. `way_choose` gives the one the ledge at hand asks least of, or null when it asks too much of them all.

<!-- example: examples/docs/over_wall.ae#way -->
```aether
low = animator.way_new(vault)
animator.way_part(low, toe_off, hand_down, pose.HAND_L, animator.AT_EDGE, hand_over_edge, hand_off)
animator.way_part(low, foot_from, foot_down, pose.FOOT_R, animator.AT_GROUND, foot_past_wall)
ways[0] = low as ptr

l = physics.ledge_ahead(controller, facing, 3.0, 1.2, 1.0, 0.1)
way, why = animator.way_choose(a, ways, count, &l)
if way == null { println(animator.warp_answer(why)) } else {
    animator.play(a, way.state, 0.1)               // or character.act, for a character
    animator.way_set(a, way, &l)
}
```

- A point is what `at` names (`AT_EDGE` the near edge, `AT_FAR` the far one, `AT_GROUND` the ground past it) and an offset from it, in the frame of a figure facing over it: x to its left, y up, z on. For `AT_GROUND` the ground is read where the part comes down.
- `way_asks` gives a way's answer and the greatest share its windows and holds ask, played from where the figure stands now. It plays nothing and changes nothing. It costs what the windows' `warp_asks` cost: the take sampled once a frame of its own through each, and once more through a hold.
- `way_set` sets the windows and the holds on the take just played and lets the ledge's object through. All of them or none.
- Three answers more than a window's. `WARP_ROOM`: no ground where a foot is to come down, or no room for the capsule where the last window leaves the figure. `WARP_HEAD`: something over the ledge is lower than the figure goes over it, its highest joint each frame of the take, carried through the windows, and over that what a standing figure has over its own. `WARP_WIDTH`: the ledge is narrower than the capsule, or ends before a point a part is put on.
- `way_choose` gives the answer too: `WARP_SET`, or why the first of the ways was refused.
- When to look, how far, and whether the player asked for it are the game's.

### Other engines, and what holds it

Other engines do it so. Unreal's [Motion Warping](https://dev.epicgames.com/documentation/en-us/unreal-engine/motion-warping-in-unreal-engine) sets warp windows on a take's timeline, each toward a named target, and its skew warp bends the root motion onto it; [its modifier](https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/RootMotionModifier_SkewWarp) can clamp the speed to a ratio of the take's own (`max_speed_clamp_ratio`, 0 for none). ae3d refuses such a window before it plays instead, since a clamped one need not reach its target. Unity's [`Animator.MatchTarget`](https://docs.unity.com/en-us/engine/current/script-reference/unityengine/animator/matchtarget) takes a body part, a place and a start and target time, one at a time: one asked for while another runs is discarded.

Held by `tests/test_warp.ae`: a part within 1 cm of its point, height and all, and the figure within 1 degree of its facing, for one window, for a hand and then a foot, and on a capsule; the take its own before and between them; and each bound by an ask past it. Begun at toe-off and warped half as far again and 45 degrees aside, the roll asks 0.71 of its fastest and 0.86 of the leg; two and a half times as far, 1.19 of its fastest, and is refused. Getting up over both feet, a window nine tenths as far aside as a leg reaches is set, one eleven tenths as far is not. Over a wall 0.6 m high, the hand put on its top where the roll has it on the floor and kept there 0.2 s, its hold asks 0.92 of the arm; over one 1.0 m high 0.93, no joint inside either. The roll dives over the wall on one hand: no vault or mantle take is in the repository, so what a vault's push and weight look like is not shown by it.

## Layers, aims, events, poses held

- `add_layer(a, take, from, additive, loop)`: masked under joint `from` (-1 the whole figure), blended or added; `layer_weight(a, layer, weight, seconds)` eases it. A layer that plays once eases out over its last 0.25 s (`LAYER_OUT`). The chest hit added over the idle turned a joint 8.5 degrees at most, none at its first frame (`test_anim_pipeline`, 2026-11-19, `bea4c991`).
- `aim_at(a, point, weight)` and `aim_off(a)`: the trunk's aim (ikrig) turned onto a point and let go. Let go, it keeps its own point and eases its weight out there, as `look_off` does the look's; eased out toward the world's origin, the trunk swung round to it (#1098). `tests/test_aim_off.ae` on 2026-11-30 at `83958b0e`: the fastest joint 0.84 rad/s lowering, the takes' own 14.86 ([items.md](items.md#aiming)).
- `add_aim(a, from)`, `aim_add(a, aim, take, yaw, pitch)`, `set_aim(a, aim, yaw, pitch, weight)`: a pistol aimed down, level and up put the right hand at 0.90, 1.40 and 1.80 m; aimed level, the pose is the idle's within 2.4e-6 degrees (same run).
- Events: each footfall (`clips.FOOT_LEFT`, `FOOT_RIGHT`) and a program's own (`clips.add_event`) fire as the clock passes them, a blend's from its heaviest take. A game asks `animator.fired(a, "cue")` after the pose phase: over three cycles of the walk, a cue at 0.25 s fired 3 times (same run).
- `snapshot(a, title)`: the pose drawn now as a state, what a get-up blends out of. A pose held for a second stayed within 1.7e-6 degrees of the pose taken (same run).
- `pause` and `resume`: the figure handed to another writer (a ragdoll, the frozen `ae3d.motion`), the animator reading it back while paused, then taking it back inertialized: from 61.8 degrees off the walk, the fastest joint turned 9.3 rad/s over 0.3 s, against 60.9 rad/s taken at once (same run).

## Breathing and weight shift

`breathe_on(a, seed)` adds a standing figure's breath and shifting weight before the feet, so planted feet stay put and the legs take the sway. The chest pitches back 2 degrees at the top of each breath (`BREATH_PITCH`), about every 4.2 s (`BREATH_SECONDS`), the pace drifting 15% either way over a 23 s cycle; the hips sway 2.5 cm (`WEIGHT_SHIFT`) over 7.3 s (`WEIGHT_SECONDS`), a period that never falls in step with the breath. Both fade with ground speed and are gone at 0.4 m/s (`BREATH_STILL`). These values are the engine's choice; no source is named in the code. `tests/test_idle.ae` holds 30 s of the box man's idle beside a twin without it: 7 breaths of 3.7 to 4.9 s, the hips' sway within 2.5 cm, the breath and the sway correlated 0.009, and a walking figure at 1.0 m/s drawn as its twin within 3e-8 (as written into the docs at `3cf26060`, 2026-10-03).

## Motion matching

A state can be a matcher (`add_matcher`, `matcher_add`, `matcher_build`; in a graph file, `matcher`): every frame of its takes known by its feet's places and velocities, its hips' velocity, and where its root will be and face a third, two thirds and a whole second on (Simon Clavet, "Motion Matching and The Road to Next-Gen Animation", GDC 2016). Every 0.1 s the frame nearest the pose drawn and the way ahead the mover predicts is played, changing only for a clear gain and only to a frame that keeps each planted foot planted. With `mover.set_follow`, the figure goes by its takes' root motion and the mover's springs are a simulation it is eased toward. `character.match_add` builds one from whole captures ([character.md](character.md)).

Through a stand, a walk, a side step, a turn and a stop (`test_anim_pipeline`, 2026-11-19, `bea4c991`): 144 searches, 23 changes, a planted toe's slide 1.22 mm at worst, the fastest joint 14.8 rad/s against the takes' own 17.6. The search over 1,655 frames: 2,000 searches in 1.44 ms against 22.8 ms by brute force, and the same frame as brute force in all 110 checked.

`ae3d.matching` is the older matcher that drives an `ae3d.figure` directly (#586), still used by figures without an animator. Its database, spring (a 0.27 s half-life after Holden) and bounded search are the header of `src/ae3d/matching/module.ae`; `tests/test_matching.ae` holds it on the Fox (2,000 searches over 316 frames in 0.83 ms against 7.8 by brute force, as written into the docs at `72a58615`, 2026-10-03), and its 18-float state, written by a host and read by a client, keeps all 24 bones of two Foxes equal to the bit over 240 frames (`bab87c1e`, 2026-10-03).

## Secondary motion

`animator.springs(a)` (`ae3d.springs`, #989): spring chains and jiggle for hair, a ponytail, a tail, straps, a held lantern, as UE5's AnimDynamics and VRM's spring bones. Each joint aims at a point mass pulled toward where the pose puts it, by semi-implicit Euler with damping and drag taken implicitly (no setting is unstable), held at the joint's length and put out of the chain's colliders. A free chain comes within e^-1 of rest in 2 / (damping + drag) seconds. Run after the IK, on the job pool, the same to the bit run to run and on every platform (core's fdlibm math). At a slower rate (`set_every`) the chains are off, each tail following its pose. A VRM file's own spring bones are read with `springs.from_scene`. `tests/test_springs.ae` holds it.

## The figure's own player, below the animator

A figure with no animator plays clips through `ae3d.figure` itself: the crowd's handed-over figures and the frozen modules use it. Its behaviour, kept here because those users remain until #860 retires them:

- `figure.play_blended(f, clip, rate, loops, seconds)` inertializes a change of clip (Bollo 2018, #574). On the Fox, a cut from Walk to Run jumps a bone 59 units (centimetres) and turns one 89 degrees in a frame; inertialized, the largest step in any frame is 6.7 units and 12.5 degrees, inside the clips' own 8.4 units and 25 degrees (`tests/test_blend.ae`, as written into the docs at `142dcc5d`, 2026-10-02).
- `figure.layer_play(f, clip, bone, weight, additive, loops)`: masked and additive layers; on the Fox, a layer under `b_Spine01_02` poses 10 of its 24 bones and leaves 14 as the walk beneath (`test_blend`, same date).
- `figure.add_clip(f, animation, clip, node)`: a clip made at run time, named `"<animation>:<node>"` as the file's are (#645); `tests/test_runtime_clip.ae` blends one in from Walk and from rest to within 1 mm of its pose (`010eb854`, 2026-10-07).
- Several writers on one node (#673): each takes its own last move off before the next, and `figure.put_back` says whether the figure put a node back this frame. Under a lift that differs each frame, the box man's hips do exactly what they do with no lift, to 1e-4 m; before, they stepped 5.6 cm in a frame (`tests/test_blend_writers.ae`, `0a828d7a`, 2026-10-08). With the animator the question does not arise: it is the one writer.

## State

`animator.state_write(a, out, at)` writes everything the animator carries from one step to the next, so a copy on another peer draws as this one does from there ([networking.md](networking.md#what-a-snapshot-holds)): the poses it drew and eases from (nine of them, including the frame shown and the two steps it is drawn between), every joint's inertialization (31 floats a joint), each state's clock and blend weights, its layers, parameters, fades, lift and warp, and its feet, look, aims and springs whole. Its graph, takes and rig are not in it: each peer builds them the same way. `state_size` gives the floats it needs; for the UE5 mannequin that is a few thousand floats, most of them poses.

## Costs

| | measured | where |
|---|---|---|
| one figure's graph evaluation (states, blends, transitions), UE5 mannequin | 6.3 µs | `benchmarks/bench_animlod.ae` at -O2, #862, 2026-11-09 |
| a whole figure every step: graph, feet, look, mover, pose write | 27.0 µs | the same |
| 2,000 motion matching searches over 1,655 frames | 1.44 ms | `test_anim_pipeline`, 2026-11-19, `bea4c991` |
| a graph's cost as the budget sees it | `animator.graph_cost(a)`, measured each evaluation, a stalled one capped (`animator.cost_averaged`) | [performance.md](performance.md) |

## Limits and known issues

- Legs flicker between steps beyond the takes' own: through the starts and stops a leg flickered 0.20 rad past its takes' own at most, the bound 0.1 held only under `AE3D_FLICKER_ALL=1` (#1012; `test_anim_pipeline`, 2026-11-19, `bea4c991`).
- Starts: a clocked start raced up to 25 times real time before `set_start_pace` (#937).
- Walk and run as separate gaits with a timed change, not mixed by weight (#974); orientation warping for figures that face freely (#971).
- Turning stops never played (#1029).
- Milestone: #856 (closed); the review of the motion code against Aether's design: #1028.
