# Creatures: flocks, herds, schools and wildlife

Birds wheeling over a valley, sheep grazing a hillside, fish in a pond, a
dog after a ball, rabbits that bolt when the player comes near, an RTS's
ambient units: things that move about on their own and make a world feel
lived in, many of them, cheaply. `ae3d.creatures` is a layer for them:

- each creature is a **body and a few rigid parts** (wings, a head, legs, a
  tail), each part one instanced model, so three hundred birds of three
  parts are three draws;
- they are **steered** by Craig Reynolds' behaviours (`ae3d.steer`): wander,
  seek, arrive, flee, pursue, evade, separation, alignment, cohesion, path
  and flow-field following, obstacle and boundary avoidance, an altitude
  band, and standing on the ground;
- they are **animated without a skeleton**, by writing the parts'
  transforms: a bob, a waddle, wings that flap and glide, a body that banks
  into its turns or leans with the slope, a tail that sways or wags, a head
  that goes down to graze, legs that swing in pairs.

`ae3d.steer` underneath is the arithmetic alone, plain functions of a place
and a velocity, for a game that wants one behaviour without a flock.

```aether,fragment
import ae3d.creatures

// Three hundred birds of a body and two wings hinged at its sides.
birds = creatures.flock(bird, 300) {
    seed(7)
    around(0.0, 12.0, 0.0, 14.0)          // placed in a ball round here
    speed(7.0, 3.0)                       // most and least, m/s
    wander(0.5)
    separate(1.4, 2.0)                    // radius, weight
    align(4.0, 1.0)
    cohere(7.0, 0.9)
    bounds(0.0 - 36.0, 0.0, 0.0 - 36.0, 36.0, 26.0, 36.0)
    ground(hills, null)                   // a function of (x, z)
    altitude(7.0, 18.0)                   // metres over it
    flee_camera(camera, 10.0, 3.0)        // radius, weight
    part(left_wing, 0.07, 0.0, 0.0, creatures.FLAP_LEFT)
    part(right_wing, 0.0 - 0.07, 0.0, 0.0, creatures.FLAP_RIGHT)
    flap(0.85, 5.0)                       // radians, beats a second
    glide(0.6)
}

// Sheep that graze, scatter from the dog (a pusher) and swing their legs.
sheep = creatures.herd(fleece, 60) {
    around(0.0, 0.0, 0.0, 9.0)
    ground(hills, null)
    rest(0.25, 2.0, 7.0)                  // a chance a second to stand 2 to 7 s
    flee_pusher(dog_push, 9.0, 3.0)
    part(face, 0.0, 0.8, 0.55, creatures.NOD)
    part(leg, 0.2, 0.42, 0.38, creatures.STRIDE_A) { part_amount(0.5) }
    ...
}

// Every frame, from the game's update:
creatures.advance(delta)
```

`examples/creatures.ae` is a meadow of all three: 260 birds, 60 sheep
scattering from a dog that runs a figure of eight through them (one of the
world's pushers, [pushers.md](pushers.md)), and 40 rabbits that bolt from
the camera, over rolling ground with trees the walkers go round.

![The meadow: birds wheeling over rolling ground, sheep grazing among the trees and rabbits in the near corner](images/creatures.png)

## The three kinds

| Made by | Kind | What holds it up | Defaults |
|---------|------|------------------|----------|
| `creatures.flock(model, n)` | `FLY` | kept between `altitude(low, high)` metres over the ground, never under it (by its `body` radius), never slower than its least speed | 6 m/s, at least 2.5; flocking on; wings beat 6 times a second |
| `creatures.herd(model, n)` | `WALK` | stood on the ground every step, `lift` metres up, leaning with the slope; turned only on the ground | 1.4 m/s; loose flocking; stops to graze (`rest`) |
| `creatures.school(model, n)` | `SWIM` | free in three dimensions; give it `bounds` for its water | 2 m/s, at least 0.6; body and tail sway |

`creatures.flock_new(model, n, kind)` is the three in one. Each setting is a
function taking the flock first: inside the block the flock is passed for
you, and outside it is called on the flock (`creatures.separate(birds, 2.0,
2.5)`), at any time. A weight is how much of the creature's strength
(`force`) a behaviour asks for; 0 turns it off.

## Steering

Every behaviour is a **steering force**, the velocity it wants less the
velocity there is. A creature sums the ones it weighs, truncates the sum to
its strength (`force`, m/s²), adds it over the step and holds its speed to
`speed(most, least)`, as Reynolds' vehicle does.

| Setting | What it does |
|---------|--------------|
| `wander(weight, distance, radius, jitter)` | Reynolds' wander: a point on a circle `radius` across, `distance` ahead, drifting `jitter` radians a second (and up and down for fliers and swimmers) |
| `seek(x, y, z, weight)` | toward a point at full speed |
| `arrive(x, y, z, slow, weight)`, `arrive_off` | to a point, slowing in proportion over the last `slow` metres, and stopping on it |
| `pursue(model, weight)` | after a model, toward where it will be (its velocity taken from where it was last advance) |
| `flee_point`, `flee_model`, `flee_pusher`, `flee_camera` (`radius`, `weight`) | away from a threat inside `radius`, ahead of where it is going, the harder the nearer; while one is near a creature is *alarmed*: `fright` times faster and stronger, done resting. Each returns the threat (`threat_move`, `threat_set`) |
| `separate(radius, weight)` | apart from the others nearer than `radius`, each pushing by (r - d) / r: full speed away when crowded, fading as they spread |
| `align(radius, weight)` | the mean velocity of those within `radius`, matched |
| `cohere(radius, weight)` | toward the middle of those within `radius` |
| `neighbours(most)` | at most `most` neighbours weighed, the first the grid gives: a bound on a dense flock's cost |
| `bounds(x0, y0, z0, x1, y1, z1)`, `bounds_margin(margin, weight)` | turned back within `margin` of a side, and never past one (held on it, its velocity out of it reflected at half) |
| `obstacle(x, y, z, radius)`, `avoid(seconds, weight)` | spheres (posts, for walkers) steered round by looking `seconds` ahead; a walker that comes inside one anyway is put back on its edge |
| `waypoint(x, y, z)`, `path_follow(radius, loop, weight)`, `path_from_nav(path, y)`, `path_clear` | a path every creature follows, each on its own waypoint, on to the next within `radius`; round again, or arriving at the end. `path_from_nav` takes the corners of an `ae3d.nav` walk (`nav.flow_path`) |
| `field(flow, weight)` | the way an `ae3d.nav` flow field says, from wherever each stands |
| `ground(height, context)`, `ground_flat(y)`, `ground_from(models, cell)` | the ground: a function of (x, z) as `ae3d.grass` takes one, a flat height, or the height field `ae3d.scatter` samples from models |
| `lift(metres)`, `follow_slope(on)` | a walker's origin over the ground; whether it leans with the slope (pitch and roll from the ground ahead, behind and to each side) |
| `altitude(low, high, weight)` | a flier's band over the ground |
| `rest(chance, least, most)` | each second wandering, a chance to stand `least` to `most` seconds: grazing, pecking, looking about. A resting creature is brought to a stop and pushed only by those within half its separation radius, so a grazing herd does not drift on its feet |
| `speed(most, least)`, `force(most)`, `turn(rate)`, `body(radius)`, `fright(share)` | the creature itself. Each creature has its own pace, 0.85 to 1.15 of the speed, so a flock does not move in rank |

The steering functions themselves, in `ae3d.steer`:

```aether,fragment
f = steer.seek(p, v, target, 4.0)
f = steer.arrive(p, v, target, 4.0, 3.0)
f = steer.flee(p, v, threat, 4.0, 8.0)
f = steer.pursue(p, v, them, their_v, 4.0, 2.0)
f = steer.evade(p, v, them, their_v, 4.0, 1.0, 8.0)
f = steer.wander_force(p, v, facing, angle, lift, 2.0, 1.0, 4.0)
f = steer.separation(v, push, 4.0)            // push: the summed (r - d) / r ways apart
f = steer.alignment(v, velocity_sum, count)
f = steer.cohesion(p, v, place_sum, count, 4.0)
f = steer.boundary(p, v, lo, hi, margin, 4.0)
f = steer.avoid_sphere(p, v, centre, clearance, look_metres, 4.0)
f = steer.altitude(p, v, ground_y, low, high, 4.0)
v = steer.truncate(v, most)
```

`arrive` asks its change over a quarter of a second (`steer.ARRIVE_TIME`),
the others over a second. Asked over a second, a mover slowing in
proportion is a spring too soft for its damping: a walker at 1.4 m/s
slowing over 3 m sailed 0.21 m past its mark and back. Over a quarter it
settles on it without passing it.

## The neighbour grid

Separation, alignment and cohesion ask who is near, every creature every
step. `ae3d.steer`'s grid answers that without the square of the count: the
places are binned by a counting sort into cells of the ground plane (the
largest of the three radii across), the cells hashed into a power-of-two
table (twice the count, at least), and packed bucket by bucket into one
run (CSR), the way `ae3d.horde` packs its own. A query walks the cells its
radius covers, a bucket two cells share once, and checks the distance in
three dimensions, so stacked birds are told apart. The table is hashed, so
a flock can range anywhere, with no box to set up first.

```aether,fragment
g = steer.grid_new()
steer.grid_build(g, positions, n, cell)                    // float[3 n]
found = steer.grid_near(g, x, y, z, radius, skip, out, most)   // indices into int[most]
```

## Animation

Each creature has a phase: strides for a walker (a cycle every `stride`
metres, so its legs keep pace with the ground), beats for a flier, beats
for a swimmer (faster the faster it swims). From it, each frame:

| Setting | The body | The part motion it drives |
|---------|----------|---------------------------|
| `bob(metres)` | a walker rises at each footfall (twice a stride), the more the faster; a flier dips against its wings' beat | |
| `waddle(radians)` | a walker rocks foot to foot | |
| `flap(radians, hz)`, `glide(share)` | | `FLAP_LEFT`, `FLAP_RIGHT`: wings turned about the way it faces, mirrored. Gliding (descending, not alarmed, as `glide` says), the beat slows and the wings are held a little up |
| `sway(radians, hz)` | a swimmer's body sways a quarter as much | `SWAY`: a tail side to side, behind the body's sway; a walker's with its stride and idly when it stands |
| `wag(radians, hz)` | | `WAG`: a tail on the clock, still when alarmed |
| (`rest`) | | `NOD`: a head down to graze while resting, dipping now and then; a little with each step walking |
| `stride(metres, swing)` | | `STRIDE_A`, `STRIDE_B`: legs swung about +X, the two pairs half a stride apart |
| `bank(gain, most)` | a flier or swimmer leans into its turn, `gain` radians a radian a second of turn | |
| `facing(radians)` | the model's forward turned, for one not built facing +Z | |
| `vary(size, shade)`, `tint(r, g, b)` | each creature its own size, 1 ± `size`, and brightness (instance colours) | |

`part(model, x, y, z, motion)` puts a part's pivot at (x, y, z) in the
body's frame (+Z forward, +X its left, +Y up). Its own block takes
`part_amount(radians)`, to move it by other than the flock's amount, and
`part_phase(radians)`, to put it ahead of the creature's phase. Where the
part's mesh sits round its pivot is the model's own transform when it is
given: a wing whose model was placed at (0.21, 0, 0) is hinged at its root,
a leg placed at (0, -0.21, 0) swings from its hip.

`hook_data()` writes each creature's numbers into its instances' data for
a program's own lit hooks ([lit-hooks.md](lit-hooks.md)): its phase, its
speed's share of its most, 1 while alarmed, its index. A vertex hook can
then bend a fish's body along its length, or a bird's feathers, on the GPU.

## Drawing

The body model and each part's are made instanced, one instance a
creature, and every frame each instance's matrix is written whole
(`geometry.inst_matrix_data`): position, heading, climb and roll, the
animation's offsets, the creature's size, the part's pivot and turn, and the
model's shape. The renderer puts a model's own matrix over its instances,
so a model given to a flock is held at the origin, its own rotation, scale
and position kept as its shape under every creature's transform. Add each
model to the engine once (`engine_add_model`); nothing about the drawing is
particular to creatures, so they are lit, shadowed, culled by bounds and
drawn the same on Vulkan and OpenGL.

## Stepping, and the same from the same seed

`creatures.advance(seconds)` advances every flock, in the order they were
made, and writes their instances; `flock_advance(f, seconds)` one. A game
calls it once a frame from its update (as `core.pushers_advance` is called
by the engine once a frame). 0 seconds writes them where they are. An
advance longer than `creatures.STEP` (1/30 s) is cut into equal steps no
longer than it, so a slow frame does not throw a flock through its bounds.

The same seed and the same advances give the same flock to the bit, on every
machine: every random draw (the placing, each creature's pace and size, the
wander's drift, a rest's start and length) comes from the flock's own seeded
stream, taken in creature order; the trigonometry is fdlibm's; every
neighbour is visited in the grid's fixed order; and every creature's new
velocity is made from the others' old ones and then all are moved at once,
so no creature's step sees another's half-taken. `seed(s)` and `around`
place the flock afresh; `vary` draws sizes from a stream of its own so a
flock keeps its places.

## What it costs

On the machine these were measured on (a Chromebook, one core), three
thousand birds flocking -- separation, alignment and cohesion over the grid,
wander, bounds and the altitude band -- take 4.3 to 6.5 ms a frame (as busy
as the machine was) to step and to write into their instances. A creature costs its neighbours: a dense flock
whose radii take in dozens can be bounded by `neighbours(most)`.

## What it is built on, and why it is a module of its own

The engine already moves crowds; this is built on what fits and stays
clear of what does not:

- **`ae3d.horde`** pushes up to half a million walkers apart over a CSR
  grid that keeps a cell's first few. Its separation is the right kernel for
  a zombie horde and is what this grid is modelled on (the counting sort,
  the packed runs), but it only separates, keeps a capped few a cell and is
  bounded to a square from the origin. A flock needs every neighbour, for
  means (alignment) and middles (cohesion) as well as pushes, over ground it
  ranges freely, so `ae3d.steer` has a hashed grid of its own that answers
  "who is near" exactly (checked against brute force).
- **`ae3d.avoid`** is ORCA for people on a pavement: the least change to a
  walker's velocity that passes the others, reciprocal and planned seconds
  ahead. It is the right answer for characters who must never touch; a
  herd of sheep is better served by Reynolds' separation, which is cheaper
  by an order and lets them jostle.
- **`ae3d.nav`** is reused as it is: a flow field leads a flock
  (`field`), and its paths (`nav.flow_path`) are followed (`path_from_nav`).
- **`ae3d.scatter`**'s height field is reused as a ground (`ground_from`),
  and the ground function is the one `ae3d.grass` takes, so a game hands the
  same terrain to both.
- **The world's pushers** (`core.pusher`) are a threat a flock can flee,
  so what bends the grass scatters the sheep.
- **Instancing** is the engine's own (`core.model_enable_instancing`, the
  instance colours and per-instance data); nothing new is drawn.
- **`ae3d.crowd`**, **`ae3d.vkcrowd`** and **`ae3d.character`** are for
  skinned figures: pose banks, a sort on the device, motion-matched
  characters. Creatures are deliberately rigid and skeleton-free, which is
  what lets hundreds cost a handful of draws; a game that wants a skinned
  deer up close uses those and creatures for the herd in the distance.
- **`ae3d.agent`** is the engine's automation channel (a JSON socket for
  tools and agents), not creature agents. **`ae3d.behaviour`** is Unity-style
  game objects and components; a game drives `creatures.advance` from one.
- **`ae3d.mover`** and **`ae3d.springs`** move and wobble one character's
  skeleton; nothing of them is wanted here.

## What is checked

`tests/test_creatures.ae`:

- each behaviour against what it is: seek's full speed, flee's radius and
  urgency, arrive's slowing and brake, pursue and evade leading a mover,
  separation, alignment and cohesion, the boundary only near a side and not
  on a free axis, a sphere ahead pushing across the line and one behind,
  aside or beyond the look nothing, the altitude band; the seeded stream;
- the grid against brute force: two thousand places, two hundred queries at
  radii under, at and over the cell, the same set every time, none twice,
  the asker left out, a cap kept, the same order from the same places;
- the flocks: the same seed and three hundred steps to the bit, another seed
  another flock; a flock in its box every step for twenty seconds and never
  under the ground; aligning birds ordering themselves (polarisation 0.13
  to 0.97); separation spreading a clump; arrive stopping on its mark
  without passing it and staying; a herd fleeing a threat and calming;
  birds scattering from a pusher, and a removed pusher frightening nobody;
  a pursuer catching a moving ball; a herd standing on its ground every step
  and leaning with the slope (to its angle within 0.03 rad); fliers never
  under the ground and in their band; a walker round a post, never inside
  it; a path followed round; a flow field leading round a wall; grazers
  standing still;
- the animation and the instances: wings flapping within their angle,
  mirrored; a body's instance where its creature is, a part at its pivot
  turned with the heading, a model's scale kept as its shape; a standing
  walker not bobbing, a walking one bobbing within its height and waddling
  both ways; a grazing head down; a bird turning left banking left; sizes
  and shades;
- the cost of three thousand birds, held loosely;
- drawn on OpenGL and Vulkan, a few birds of red bodies and green wings
  seen from above: each drawn where it is and where it went after an
  advance, its wings beside it.
