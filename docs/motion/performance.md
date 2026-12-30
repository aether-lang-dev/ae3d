# Performance

What a figure costs, where that work runs, and how a scene of many figures stays within a frame: the job pool (`ae3d.jobs`), the levels of detail (`ae3d.animlod`, #862), and the numbers. The program is [`examples/docs/lod.ae`](../../examples/docs/lod.ae).

## Budgets per figure

The plan for a scene, from #853's road to the merge (2026-11-09):

| tier | what runs | target |
|---|---|---|
| full figures near the camera | the graph, IK and physical animation every step | 100 to 200 figures under 2 ms, on the job pool |
| graph figures further off | the graph and the feet, one step in 2, 4 or 8, no physical animation | thousands under 4 ms |
| crowd instances | a position, a heading and a phase, posed on the GPU from a pose bank | 100,000 to 1,000,000, the CPU's share near zero (#991) |

A game's own plan was 2 ms for the 100 nearest figures and 2,000 in the crowd. On 2026-11-10 (#862, `bench_animlod`): 100 full figures and 2,000 crowd instances 3.85 ms on one thread and 1.18 ms on a 24-thread job pool.

## Measured on this head

`benchmarks/bench_animlod.ae` (`-O2`) on 2026-11-30 at `83958b0e`, the machine shared with up to three other jobs (its numbers are the fastest of its blocks, but a busy machine still reads slower), beside the same at `bea4c991` (2026-11-19, shared too) and #862's run on a quiet machine on 2026-11-09 and 2026-11-10:

| | `83958b0e`, shared | `bea4c991`, shared | #862, quiet |
|---|---|---|---|
| a full figure, graph every step | 57.3 µs a frame | 113 µs | 27.0 µs |
| the graph one step in 2 / 4 / 8 | 39.8 / 31.5 / 27.9 µs | 80.6 / 66.5 / 57.0 µs | 17.7 / 13.7 / 11.1 µs |
| a crowd instance's step and sort, one thread | 202 ns | 411 ns | 201 ns |
| 2,000 figures as crowd instances | 0.40 ms | 0.82 ms | |
| the 100 nearest full figures and 2,000 in the crowd, one thread | 6.14 ms | 12.1 ms | 3.85 ms |
| the same on the 24-thread job pool | 3.64 ms | 7.57 ms | 1.18 ms |

A full figure's frame by system at `83958b0e` (one thread, profiled over 120 frames; the timers add their own cost): the graph 6.2 µs, inertialization 0.03, layers, aims and root motion 0.82, the pose to rig space 1.12, the feet (ikrig and their ground rays) 27.1, the look and eyes 2.11, the hands, body and aim IK 0.06, the pose written 6.3, the mover 10.2, steering 8.4, the engine's and the physics' step 1.5; the skinning palette 8.0 besides. The feet are still the largest share, as they were on #862 (20.7 of 34.5 µs). The ratio between levels holds on every machine: one step in 8 costs about half a figure every step.

The plan's 2 ms for 100 near figures and 2,000 in the crowd was met on the quiet machine on 2026-11-10 (1.18 ms) and is to be measured again on a quiet machine before the merge (#853's road to the merge, phase D); on the shared machine at `83958b0e` it read 3.64 ms.

### What else a figure costs

What the suites print for the parts a figure adds when it uses them, each on 2026-11-30 at `83958b0e` on the shared machine, built `-O2` unless marked:

| | measured | suite |
|---|---|---|
| a figure's ragdoll and physical animation, a step (eight walking: 0.776 ms with their ragdolls, 0.263 without) | 0.064 ms a figure (bound 0.5) | `test_physanim` |
| the same with the physics asset on (`AE3D_ASSET_BONES=1`: 1.027 against 0.293 ms) | 0.092 ms a figure | `test_physanim` |
| a figure's physical animation, memory | 0.28 MB | `bench_animlod` |
| a get-up's hand-over: its planning, spread over the steps while the body lies | 3.11 ms mean, 14.97 ms at worst (seed 49); swept landings 2.74 mean, 41.3 at worst (seed 42, landing 2) | `test_knockdowns` |
| the same, the most of it in any one step | 0.96 ms mean, 6.87 at worst; swept landings 0.84 mean, 37.7 at worst | `test_knockdowns` |
| each frame of the hand-over after | 0.012 ms mean | `test_knockdowns` |
| a get-up take added (rooted and grounded), once | 2.18 ms mean | `test_knockdowns` |
| a pair's get-up planning, a figure | 7.4 ms mean, 16.6 at most | `test_get_up_pair` |
| IK solves: two bones; a limb; a FABRIK spine of 5; the whole body; the look; the aim | 0.0040; 0.24; 18.6; 11.9; 2.19; 1.28 µs | `test_ik_constraints` |
| sixteen walkers' graphs a frame; their budget at 35% (`-O0`, as CI builds the suite) | 4,324 µs; 1,502 µs planned, the nearest every step and the farthest every 8 | `test_animlod` |
| a held pistol aimed or at a ready, over carried (a step of the holder and an empty-handed twin: 103.6 and 103.8 against 76.0 µs) | about 28 µs | `test_hold_pistol` ([held items](items.md#costs)) |

## The job pool

`ae3d.jobs` is the engine's one scheduler: aephysics's (Box3D's `scheduler.c` in Aether: threads made once that wait on a semaphore, tasks claimed by compare-and-swap, the calling thread helping while it waits), lent to the physics world too, so the engine has one set of worker threads ([architecture.md](../architecture.md#the-job-pool)). `AE3D_JOBS=n` sets the count; the default is the machine's.

Each step group's animators are evaluated on it (`animator.on_pool`, on by default), as UE5's and Unity's animation runs on worker threads. It is safe because a figure's evaluation reads only its own state and the static world, by rays that only read it (no physics runs inside a group); the pose is written to the joints at the figure's own turn, on the main thread. So the poses are the same to the bit whatever the pool's size, and with no pool. Not on the pool: a paused animator (another writer's), one moved by its root motion (its capsule moves in the physics world as its graph is evaluated), and one between evaluations at a slower rate.

Rays from many threads contend: on 2026-11-10 a ray at 24 threads cost 994 ns against 87 on one, `ground_below` 2,726 ns against 254 (#862). The feet's ground reads were cut from 97 to 53 a figure a frame for that reason.

A get-up's planning spreads its work over the pool (#1056): each joint's way round the take read in blocks of frames, the limbs' lifts one limb a worker, the ground grid's rows, the playback's frames with their feet; and it runs a stage a fixed step while the body lies, so no one step carries the whole plan ([physical.md](physical.md#get-ups)). Its costs are in the table above. A job of its own off the main thread, as `agent/toes` tried for pairs (#835), is not on this line.

## Levels of detail

A figure's motion at three levels, the same clip data at each:

1. **The graph every step**, for the figures that matter most.
2. **The graph one step in 2, 4 or 8** (`animator.set_every`), each step drawn between its last two evaluations, for the ones further off. What such a figure leaves out goes by the seconds between its poses and not by its steps: at 20 poses a second or more its spring chains swing, its arms are kept off its body, a limp times its steps and its feet are locked; at fewer they are not. `animlod.screen_every` and the budget give their rates for 60 steps a second, and in a world of another step as many as come to the same poses a second (`screen_every`'s last argument is the step).
3. **A crowd instance**: a position, a heading and a phase, posed on the GPU from a pose bank baked from the figure's own graph, so a crowd figure is the cheap level of the very motion the full figure plays, not a clip imported a second time.

### Not posed while nothing shows it

<!-- example: examples/docs/lod.ae#rest -->
```aether
character.rest_unseen(c, true)                     // its pose left alone while no picture shows it
```

As Unity's `Animator.cullingMode` and Unreal's `VisibilityBasedAnimTickOption`: a figure that no picture of the frame shows has its clocks go on (its states, transitions, events, layers, breath and root motion, and its mover) and no pose sampled, solved or written. Off as made; `animator.rest_unseen` is the same for a figure without a character. What counts as shown is `engine.shows(e, at, radius)`: the window's camera, the views drawn with the frame, the figure's shadow in either, by the sun, the moon or a lamp that casts, and 30 m round a camera while reflections are traced. `radius` (2 m) is a ball that holds the figure and what it carries.

- **Where it is and when does not depend on who looks.** It walks as far, reaches a slot and comes onto its loop at the same step. What its pose decides, it is posed for, seen or not: an arrival, a slot's enter and exit, a start, a stop, a turn, a jump, a fall, a get-up, an act, an aim, a hand on its way to a hold. It rests after half a second with none of those.
- **The first frame that shows it is whole**, at a cut too: its feet on the ground, its hands on what they hold and its eyes where they look, with nothing left to ease. The frame's cameras are read in the pose phase, after every update, so a cut made in a frame counts for that frame.
- **At any rate, and with its hands full.** One posed a step in 2, 4 or 8 (`animator.set_every`) rests at the end of an interval, as one posed at every step does. An item it holds or carries rests with it: it goes where the figure goes, in its hand as it was drawn last, and asks for no pose (#2112).
- **A figure with a physical animation is always posed**: its ragdoll's bodies follow its pose, and they are what a shot or a car meets.
- **What reads the pose gets one.** `animator.pose_now` poses it first. What reads its joints' models directly (an object hung on a hand by the game) calls `animator.whole(a)` before, or finds them where the figure began to rest.

**Measured** (`tests/test_unseen_figures`, 60 steps a second, Windows): twenty standing figures cost 0.187 ms a frame posed and 0.061 at rest. Cut to at once, one that stands, waits or sits is where the posed one is to the last digit; one that walks has its worst joint 20 mm from it and one that has just set off 25 mm, closing over the strides after, because its feet and its arms' swing are built up over the steps before and it is taken through its last three again (`animator.REST_LEAD`). A hand on a hold is on its point.

What the drawing needs of the fixed steps, each figure's joints in its own space for the last two of them, is worked out once a frame in the pose phase, and not for a figure at rest (#2093): in a frame of six steps it was worked out six times and four were thrown away. The profiler has it as `animator: pose kept for the frame`.

### No steps while it stands

A figure that stands, asked nothing and touched by nothing, takes no steps of its mover, its steering or its own (#2197). It is so as made, and there is nothing to set. Unreal's and Unity's controllers move once a frame; a game whose world steps 120 times a second and is drawn 20 times moved each of its people six times for a picture, the standing ones with them.

A step of a figure is worked out from the figure, its mover, its capsule and what is about them, and from nothing else. When a step has left all of these as they were, the next would do so again, so it is left out, until any of them is another:

- **What the game sets, through whichever call.** The three are compared whole, not by a list of what may be set. A point it looks or aims at is not among them: its gaze follows that at rest.
- **What is about it** (`physics.character_about`): every shape its capsule could meet and the ground under it, where each is and how it moves; the solid characters beside it; the bodies lying near it. A body coming at it, a door on its way, the deck it stands on setting off, a floor taken away or a neighbour's step wakes it in the step they happen in, not one later.

The step left out would have changed nothing, so a figure is where it would be **to the last bit**, on every run, saved, restored or driven over the network, with the rest or without. `character.at_rest(c)` says whether it rests; `character.rest_standing(c, false)` has it step always, for a check of the one against the other. Its pose, its feet and its breath are the animator's and go on (`rest_unseen` above leaves those out where nobody looks). A figure in a slot, an act, the air, a fall or a stagger steps as before.

**Measured** (`benchmarks/bench_people_steps.ae`, `-O2`, 2026-12-30, one Windows machine shared with other builds; a world of 120 steps a second drawn at 20 frames): the mover, the steering and the character's own step of 70 people who stand cost 1.30 to 1.50 ms a frame, and 0.38 to 0.41 at rest: 3.3 µs a step each, and 0.9. With every other one of them walking the three cost 4.8 to 5.1 ms, and 4.6: a walker's step is some 21 µs, half of it the steering, so the walkers are the larger part of what is left. `tests/test_rest_standing.ae` holds ten people, each woken in a way of its own, to the same place, facing, velocities and joints as without the rest, to the last bit, at every step.

One change it does not see: ground made another shape in place through aephysics itself (`shape_change_height_field`, `shape_move_mesh_vertices`), which leaves the shape its id, its place and often its bounds. `physics.heightfield`'s own changes make the shape anew and wake who stands on it. A program that calls aephysics so tells those standing there with `character.rest_standing(c, true)`, which has the next step taken.

### A walker's step at its own rate

A figure on its way steps its mover, its steering and its own step once in each 60th of a second at most, however fast the world steps (#2197): `character.STEP_SECONDS`, as made. In a world of 60 steps a second or fewer that is each of the world's steps, as before. In one of 120 it is every other, and the figure is moved over both in equal shares, so what is drawn, what its capsule meets and what its starts and stops play by go on at every step of the world.

`character.step_seconds(c, 1.0 / 30.0)` sets another rate, and 0 has it step at each of the world's. A step carries the whole of the time it stands for, never a shortened one: its springs, its braking and its capsule's move are given those seconds, and its steering eases and weighs its ways by seconds too (a tenth between two weighings), so a figure goes the same way and as far at any rate. The people take turns by their place among them, and a world's step carries its share of them.

Only who goes by its mover alone is stepped so. A use, an act, a jump, the air, a stagger, a get-up, clips followed and motion matching step at each of the world's, since a pose decides them. So does one that stands, until it rests: what touches it is answered in the step it does. `tests/test_own_rate.ae` holds a walk, a turn, a run and a stop at 30, 60 and 120 steps a second to within 1 cm of the same at every step.

### Joints written once a frame

<!-- example: examples/docs/lod.ae#once -->
```aether
character.joints_once(c, true)                     // its joints written by the frame, not by every fixed step
```

A figure's graph goes on at the fixed step, and each step writes its joints, which the engine records and puts between the last two steps for the drawing. A game at 120 steps a second drawn at 20 frames does that six times for a picture. With `joints_once` (#2093) the pose phase writes the frame's own pose once, as Unity and Unreal do, whatever the physics' steps; it is drawn alike, and its graph, its feet and its mover go on at every step as before. Off as made.

Within a step its joints' models are then where the last frame drew them. `animator.pose_shown` and `animator.pose_now` give the step's own pose; a script that reads the models themselves there calls `animator.joints_now(a)` first. A figure with a step after its graph (its physical animation, whose bodies follow the joints) is written by each step all the same.

Twenty people walking at six steps a frame take 2.37 ms a frame with their joints written once, and 3.27 ms with every step writing them (`tests/test_joints_once.ae`, one core, 2026-12-29). Each joint is drawn within 0.000001 mm of where it is otherwise.

### The budget

<!-- example: examples/docs/lod.ae#budget -->
```aether
b = animlod.budget_new(e, 0.001)                       // the graphs' share of a step, seconds
i = 0
while i < PEOPLE {
    animlod.budget_add(b, character.animator_of(people[i] as *Character))
    i = i + 1
}
animlod.budget_view(b, core.vec3(0.0 - 2.0, 1.6, 0.0), core.vec3(1.0, 0.0, 0.0), 0.8)   // the eye, its way, its half angle
```

The program then sets the budget to less than its figures need, from what each graph was measured to cost:

<!-- example: examples/docs/lod.ae#tighten -->
```aether
whole = 0.0
i = 0
while i < PEOPLE {
    whole = whole + animator.graph_cost(character.animator_of(people[i] as *Character))   // measured each evaluation
    i = i + 1
}
animlod.budget_set_seconds(b, whole * 0.4)             // 40% of what every graph every step costs
```

As Unreal's animation budget allocator: each figure ranked by its significance (its distance, more off the view), and each given the rate (1, 2, 4 or 8) that keeps a step's graph evaluations within the seconds asked, measured from each figure's own `animator.graph_cost`. A frame that runs two steps spends it twice. `tests/test_animlod.ae` holds sixteen walkers within a budget of 35% of their cost, the nearest every step, each no faster than one nearer: on 2026-11-30 at `83958b0e`, built `-O0` as CI builds it, sixteen graphs at 4,324 µs a frame, the budget of 35% planned at 1,502 µs, the nearest every step and the farthest every 8.

The cost the budget reads is each figure's average over about its last ten evaluations, each timing capped at twice that average (`animator.cost_averaged`). A thread preempted mid-evaluation, as on a shared CI runner, times one evaluation at hundreds of times its work. Taken whole at a tenth's weight, one such timing read the nearest walker at 7 times its neighbours' cost and slowed it to one step in 4 ([#1033](https://github.com/aether-lang-dev/ae3d/issues/1033)). Capped, a 10 ms stall on a 20 µs graph reads 22 µs where it read 1,018 µs, and a graph that truly turns ten times heavier is still followed: its average doubles within 8 evaluations.

### The bank

<!-- example: examples/docs/lod.ae#bank -->
```aether
walker = people[0] as *Character
bank = animlod.bake(character.animator_of(walker), character.move_state(walker), 64)   // its move blend as it plays now
```

`animlod.bake` samples a state of the figure's graph (its takes, blended as the graph blends them at the parameter it plays at) into a pose bank of `frames` palettes, the layout `ae3d.crowd`, `gltf_crowd` and the horde draw. `test_animlod`: the bank walks at 1.199 m/s like the graph, 0.036 rad off its pose (#862, 2026-11-09).

### A figure between the crowd and its graph

<!-- example: examples/docs/lod.ae#handover -->
```aether
stood = people[PEOPLE - 1] as *Character
animlod.enter_character(bank, stood, 0.37, core.vec3(0.0, 0.0, WALK), STEP, 0.3)   // from the instance at phase 0.37
k = 0
while k < 60 {
    character.move(stood, core.vec3(0.0, 0.0, WALK), core.vec3(0.0, 0.0, 0.0))
    engine.update(e, STEP)
    k = k + 1
}
phase = animlod.leave(bank, character.animator_of(stood))   // the phase the instance goes on from
```

Handed to the graph (`enter`, `enter_character`), the graph takes over from the bank's two poses about the instance's phase and eases the difference out as a transition does; handed back (`leave`), the pose it draws is matched against the bank's frames for the phase the instance goes on from. On 2026-11-09 (#862, `test_animlod`): the first frame after entering turned a joint 8.2 rad/s against the walk's own 10.56, and a figure handed back matched the bank to 3e-8 rad within a second.

### The struck of a crowd

A crowd's members have no bodies. The few that are struck become whole characters for as long as they need one, and go back once they walk again (`ae3d.handover`, #860). It takes a pool of the game's own people, kept ready (`ae3d.people`), and the bank the crowd is drawn from:

<!-- example: examples/horde_strike.ae#ready -->
```aether
kept = people.people_new()
k = 0
while k < POOL {
    c = character.humanoid(e, "Struck", MANNEQUIN, g)
    if c == null || character.get_up_add(c, GET_UP) < 0 {
        println("horde_strike: ${character.error()}")
        engine.stop(e)
        return
    }
    if k == 0 { g_bank = animlod.bake_walking(c, SPEED, FRAMES) as ptr }
    _kept = people.add(kept, c)      // out of the world, costing nothing, until taken
    k = k + 1
}
```

<!-- example: examples/horde_strike.ae#struck -->
```aether
pool = handover.pool_new(e, g_bank as *Bank, kept)
handover.set_horde(pool, g_pos, g_yaw, g_phase, g_count)
handover.set_facing(pool, FACING)
handover.set_colors(pool, g_color)
handover.set_despawn(pool, 8.0)      // a killed one lies this long
```

- **`people.add(kept, c)`** puts a person out of the world as they are: not drawn, not stepped, their bodies out of the physics, in nobody's way. `people.take` stands them somewhere as they were made, whatever happened to them since (a fall, a death), and `people.give` puts them away again. Any game that spawns people can use it without a crowd.
- **`handover.strike(pool, member, point, impulse)`** takes the member out of the crowd and stands a person where it was drawn, going on in its pose at its pace. The blow is `character.shove`: a small one is stepped out, a hard one knocks them down. `handover.kill` is `character.die`.
- **The pool gives them back.** One lying still gets up after `set_get_up` seconds by the way that suits how it lies. On its feet it walks on, and after `set_settle` seconds in the bank's own walk it is the crowd's again, at the phase whose pose is nearest.
- **With everyone in use**, the farthest one on their feet goes back first. When all are down, the strike is refused and the member stays in the crowd.

`tests/test_handover.ae` holds it (2026-12-29, 400 members, Windows): a frame after a member is handed over its worst joint is 1.6 mm from where the crowd draws it, and the person given back is 0.8 mm from the pose the crowd takes up, because it is eased onto that pose over its last 0.3 s first. A frame of the crowd costs 13 us without a pool, 20 us with twelve people kept ready and 2.2 ms with twelve of them handed over at once. That is what twelve people walking cost whoever moves them: handed over, one costs 0.98 times the same person walked by the game.

### The crowd's own feet and heading

A crowd instance's bank is baked in place, so its feet move back under its root at exactly the root's travel (#575; `tests/test_crowd_feet.ae`): its speed is the root's travel over exactly the stretch the step plays; a speed limit slows the walk by the same share; a standing instance's walk stops; a clip made in place takes its travel from the foot on the ground. The heading turns toward the way an instance goes at no more than 3.5 rad/s (`TURN_RATE`), so a neighbour's shove turns it over a few frames, not one; walked into an edge, it turns back by no more than the cap a frame (3.34 degrees, as written into the docs at `5f00ce2b`, 2026-10-02).

## Memory

A UE5 mannequin's animation held about 59 MB on 2026-11-09 (#990). Takes are now made once per figure file and skeleton and shared (`animator.share_take`, `character.gaits`, graph files, #944, #992), and compressed within 0.1 mm of the skin ([clips.md](clips.md#compression)). `tests/test_anim_memory.ae` holds what the first figure makes for all and what each holds. `bench_animlod` on 2026-11-30 at `83958b0e`: shared once a file and skeleton, the mannequin file's parse 51.7 MB (its 43 animations and 0.84 MB of meshes) and the gaits' 14 takes 0.55 MB compressed (4.69 MB as they were); each figure's own 0.34 MB (its scene of the file 0.18 MB; figure, animator, graph, mover, feet and capsule 0.16 MB); its physical animation 0.28 MB more; 100 figures 86.3 MB on the heap. The file's parse keeps every animation the file has, used or not (#992).

## Limits and known issues

- Crowd instances stepped on the GPU, for a million figures with the CPU's share near zero: #991. On the CPU an instance's step and sort cost 201 ns (#862, 2026-11-09), 200 ms at a million.
- Animation memory, the rest: #992. Shared meshes' bounds and the job pool: #999.
- The plaza on characters: 24 mannequins took the frame from 6.9 to 9.7 to 15.7 ms mean (#980).
