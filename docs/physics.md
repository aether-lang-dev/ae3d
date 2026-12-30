# Physics

The engine's physics is [aephysics](https://github.com/aether-lang-dev/aephysics),
a rigid body engine written in Aether on Box3D's design, and `ae3d.physics`
is the seam that puts its world in the engine's loop in the shape Unity
gives it: a `Rigidbody` component on a game object, colliders on it, the
engine's fixed step driving the world, the world's transforms driving the
draw.

![A car on wheel joints through the zombie street at night, its bystanders standing on the pavements](images/street-drive.png)

<sub>`examples/street_drive.ae`: the buildings, kerbs and road collide as their own triangles, every prop as the convex hull of its own mesh, the car as a chassis and four wheels on wheel joints, the bystanders as ragdolls sprung upright until struck. 501 bodies, stepped four times a fixed step over every hardware thread; 144 fps hidden on an RTX 4070 Ti at 1280×720 with ray-traced shadows on, the physics 0.09 ms of the frame.</sub>

## The engine underneath

aephysics is a port of Box3D, chosen by a bake-off against Jolt's design
(`bench/RESULTS.md` there): hulls, triangle meshes, height fields and
compounds; a character mover; joints of every kind (revolute, prismatic,
spherical, weld, distance, wheel); sensors and events; continuous
collision; a soft-step contact solver with graph colouring and islands;
a wide contact solver on native float lanes; and a persistent scheduler
that steps the world in stages over any number of threads and gives the
same answer to the bit at every count. Every layer is tested against the
reference and benchmarked beside it; the cross-platform tests prove the
bit-exactness across Linux, macOS and Windows. Its twelve-bone human
(`aephysics.human`) is the ragdoll.

The engine lends the world its own job pool (`WorldDef.scheduler`), so the
physics step and everything else a frame spreads over the cores share one
set of threads ([architecture.md](architecture.md#the-job-pool)).

## Using it

```aether
p = physics.attach(e)                                              // the world, as a behaviour on the engine
ground = engine.object(e, "Ground", loader.cube(1.0))
physics.box_collider(ground, core.vec3(20.0, 0.5, 20.0), physics.material(0.6, 0.0))  // no Rigidbody: static
crate = engine.object(e, "Crate", loader.cube(1.0))
physics.rigidbody(crate, physics.DYNAMIC)
physics.box_collider(crate, core.vec3(0.5, 0.5, 0.5), physics.material(0.6, 0.0))
```

`attach` puts the world on the engine: gravity down, four sub-steps a
fixed step. Every `fixed_update` it drives each kinematic body toward
where its object was put (as a velocity, so the solver sees it move and
what rides on it comes along), steps the world, and writes each dynamic
body's transform onto its object and each ragdoll's bones onto theirs.
The object keeps no transform of its own -- it points at its model's --
so the draw reads what the world wrote. A body lives in the world and
an object may live in a group (its model parented to another's), so the
transforms cross in world space: `object_world_position` in, and back
to the object's local place under its parent
(`object_set_world_position`); a group can be moved and its bodies still
fall where it is.

A world takes memory for contacts as they come, so the first step of a big
crash pays for it as well. `physics.set_contact_room(n)` before `attach` takes
it when the world is made, for that world and those of the scenes loaded
after it. `physics.most_contacts(p)` says how many a world has held at once:
play the busiest moment, read it, ask for it. `AE3D_PROFILE=1` prints it as
the world goes. The steps are the same to the bit either way (#2178).

| | |
|---|---|
| `rigidbody(o, DYNAMIC \| KINEMATIC \| STATIC)` | the component; a collider on an object without one makes a static body |
| `box_collider`, `sphere_collider`, `capsule_collider` | shapes about the object's origin, with a `material(friction, restitution)` and a density |
| `compliant(m, stiffness, ratio, mass)` | material `m` made to give like a spring of `stiffness` N/m damped at `ratio`, for a body of `mass` kg against it (for two moving bodies, their reduced mass): a tyre wall, foam, a mattress (#1440). `test_contacts`: a 600 kg car at 10 m/s into `compliant(m, 140000.0, 0.7, 600.0)` goes 0.281 m in at 20.1 g, where the spring and damper give 0.30 m and 21.8 g; rigid, 61.6 g in a step |
| `cylinder_collider(o, center1, center2, radius, m)` | a round cylinder between its caps' centres: a wheel or a barrel rolls on it, its contact under its axis, where a hull of its section spun fast strikes the ground with each corner |
| `hull_collider(o, hull, m)`, `convex_collider_of_model(o, m)` | a convex hull, or the hull of the object's own mesh at the model's scale |
| `mesh_collider(o, mesh, m)`, `mesh_collider_of_model(o, m)` | the object's triangles themselves, for ground and buildings |
| `mesh_collider_of_models(o, models, materials, count)` | several models of the static world as one collider, each with its own surface ([below](#one-collider-of-several-models)) |
| `collider_material_count(id)`, `collider_material(id, i)`, `collider_set_material(id, i, m)` | a collider's surfaces, read and changed: a road gone wet. What stands on it takes the change on the next step; a body asleep on it is not woken by it (wake one that should now slide), and each call goes over the ground's contacts, so change a surface when it changes, not every step |
| `rigidbody_set_velocity`, `rigidbody_apply_impulse`, `rigidbody_apply_force`, `rigidbody_set_damping` | the usual |
| `rigidbody_enable_hit_events(rb, true)`; `hit_event_count(p)`, `hit_event(p, i)` | contacts above the world's hit speed, reported after each step with the shapes, the point, the normal and the approach speed |
| `physics_body_count`, `physics_step_count`, `physics_set_gravity` | the world's counters and gravity |
| `physics_free(p)` | the world and its shape data; the objects stay the scene's, without their Rigidbody components |
| `spec_of(o)`, `apply_spec(o, spec)`, `attachments(p)` | the scene file's record of a body, and a body from one (below) |

Hulls and meshes are held by the world by reference; `physics_free`
releases them after the world, so a program never frees one itself.

### One collider of several models

A circuit or a town built as a mesh a material gives each material its own
collider, and each of them spans the whole of it. Every moving shape then
stands in a pair with nearly all of them for as long as it drives there:
19,465 pairs for 24 cars of 101 hulls, none touching (#1709). Made into one
collider, a shape has one pair with the ground.

```aether
tarmac = physics.material(0.9, 0.0)
tarmac.user_material_id = ROAD as long
stones = physics.material(0.6, 0.0)
stones.user_material_id = GRAVEL as long

models = [road as ptr, gravel as ptr]
surfaces = [tarmac, stones]
ground = physics.mesh_collider_of_models(circuit, models, surfaces, 2)
```

- Each model's triangles go in where the model is in the world, its scale and
  its parents' applied. One mirrored by its scale still faces out.
- Contacts, rays and wheels take the friction, the restitution and the
  `user_material_id` of the triangle they meet. A `Collision` says which
  (`material`, `material_index`).
- Vertices the models share are welded, so nothing catches where one surface
  meets the next: `test_mesh_materials` slides a crate over two joins at
  10 m/s and it stays at 10 m/s.
- The models are read once. Moved or edited after, make the collider again.
- The scene file keeps an object's collider as its own model's, so one made of
  several is made again by the game.

### The scene file

A body is recorded on its model in the scene file (`ae3d.scene`,
`PhysicsSpec`): the body's kind, its first collider's kind as one of the
five the object's own mesh can make -- `box` (its bounds), `sphere`,
`capsule`, `hull` (its vertices), `mesh` (its triangles) -- and the
surface's friction and restitution and the density. `spec_of(o)` answers
it for an object with a body; `apply_spec(o, spec)` gives an object a body
and a collider from one, which is what the editor's Simulate does for
every object with a record. `attach` registers the module as one of the
engine's attachment providers, so `engine.save_scene` -- and
`AE3D_SCENE_OUT=path`, which writes any program's scene on its first
frame -- carries the record of every body, and the street opens in the
editor with its 299 bodies ([docs/editor.md](editor.md)). A ragdoll's
bones are the ragdoll's and are not recorded one by one.

A trigger is recorded as one: `"trigger": true` beside its collider, written
only when it is one, so a file with none reads and writes as it did.

## Collisions and triggers

After each step the physics tells the objects what touches what, as Unity's
OnCollisionEnter, Stay and Exit and OnTriggerEnter, Stay and Exit (#508). A
component has the phases ([scripting.md](scripting.md#its-phases)):

```aether
landed(p: ptr, go: *GameObject, hit: *Collision) {
    if hit.speed > 4.0 { play_thud(go, hit.point, hit.impulse) }
}

component.set_collisions(kind, landed, null, null)
component.set_triggers(kind, picked_up, null, null)       // fn(ptr, *GameObject, *GameObject)
```

**What a collision says.**

- `hit.other`: the object met.
- `hit.point`: the deepest point of the step's contact between the two
  shapes. It is the middle of the two bodies' anchors, as the solver's hit
  events place it.
- `hit.normal`: from this object's shape into the other's.
- `hit.impulse`: what the step pushed them apart with along the normal, in
  N s, over all four sub-steps. A crate resting on the ground reads its
  weight over a step, `test_contacts` to 0.05.
- `hit.speed`: the fastest closing speed at a point, in m/s.
- `hit.centre`: the centre of the step's push, the contact's points
  weighted by their impulse: the middle of a face met square, where
  `point` is one of its corners. A crash's dent is pressed here
  (`ae3d.crumple`).
- `hit.material`: the `user_material_id` of the other's surface at `point`, on
  a collider of several models its triangle's; `hit.material_index`: which of
  that collider's surfaces it is. A `StaticRayHit` (`ray_static_hit`,
  `ray_static_ground`) and a crash's `Crush` carry both too.

An exit says only `other`: they no longer touch.

**When.**

- *Enter*: the step two shapes begin to touch.
- *Stay*: every step after, while they do.
- *Exit*: the step they part, or either side goes (destroyed, its collider
  taken off, its character freed). The side that went is not told; it is
  being freed.

The ends are told before the beginnings, so a pair that parts and touches
again in one step is told it exited and then entered. Each pair of shapes is
told: a body of three colliders resting on the ground on two of them is told
twice.

**Triggers.** Any convex collider is a trigger when it is made with
`trigger = true` (`box_collider(o, half, material, density, true)`, and the
same last argument on `sphere_collider`, `capsule_collider`, `cylinder_collider`, `hull_collider`
and `convex_collider_of_model`). A trigger is a sensor: it collides with
nothing, and it tells what overlaps it and is told it.

- **Characters.** A character is told the triggers its capsule is in and
  walks through them. Its own moves and room checks pass over triggers: a
  pickup is not a wall.
- **Static pairs.** Two bodies that never move are never told of each other,
  so a trigger laid on the ground does not enter the ground.

**Who is told.**

- **Only a running component.** It must be enabled, on an active object.
  Unity also tells a disabled script of its collisions, so one switched off
  to stop it reacting went on reacting.
- **Only pairs someone listens to.** A pair is kept only where one side
  listens, so a pile of rubble no script hears costs the world's events and
  nothing more.
- **Pairs that began earlier.** One that began before its object had a
  listener is not told: what is told is what began while it listened.
- **A scene being freed.** A scene freeing every object at once tells none of
  them.
- **Destroying from a phase.** Use `behaviour.scene_destroy_later`, as from
  any phase.

**What it costs.** Every collider raises the world's contact and sensor
events: a record as each pair begins and ends, none a step between. A
contact's object is read off its shape (each collider's shape names its
body), with no search. The characters' trigger query runs only while the
world holds a trigger: one capsule query per character per step.

**What is checked.** `tests/test_contacts.ae`, headless:

- a crate dropped on the ground enters once, with its normal down and its
  point on the ground's top, and stays at its weight;
- a ball falls through a trigger to the ground and rests in it, and is
  thrown out of it;
- a character walks through a trigger;
- a disabled listener hears nothing;
- a body destroyed, and a trigger taken off, while something touches them,
  each told once;
- nothing told again a step later.

### Objects that do not collide, and layers

A game keeps two objects, or two groups of them, from colliding while each
still collides with everything else (#1261): a part broken off a car falls
from inside the car's collider without the two being thrown apart; debris
meets the road and not other debris; a camera's probe passes the car it
follows.

```aether
physics.ignore_collision(wing, nose, true)          // a pair, as Unity's IgnoreCollision
physics.set_layer(debris, DEBRIS)                   // a layer, 0 to 63; every object starts on 0
physics.set_layers_meet(p, DEBRIS, DEBRIS, false)   // a pair of layers: the layer matrix
physics.ray_hit_object(p, eye, ahead, 30.0, physics.ALL_LAYERS ^ physics.layer_mask(CAR))
```

- **A pair** is a filter joint between the two bodies, as the ragdolls keep
  their own limbs apart: their contacts go that step, and set back
  (`ignore_collision(a, b, false)`) the broad phase pairs them again at the
  next, so two left overlapping push apart. `ignoring(a, b)` reads it.
- **Temporary separation** uses `ignore_until_clear(a, b, shape)` for a
  convex collider on `a`. Before each solver step the engine checks it
  against solid colliders on `b`. The pair can collide again when the
  shape is clear or removed. An explicit exclusion takes precedence.
  The first request owns the pair until it clears or is cancelled with
  `ignore_collision(a, b, false)`.
- **A layer** is the shapes' filter, its bit their category and its row of
  the matrix their mask, so two layers that do not meet are never paired by
  the broad phase at all. The matrix is symmetric; `layers_meet` reads it,
  `layer_of` an object's layer. Changing either refilters the shapes it
  touches.
- **The object's, whatever its colliders**: a collider added later takes its
  body's layer, a filter joint holds between bodies, and a pair or a layer
  set before the object has a body is kept until it has one, and forgotten
  when the body goes.
- **Queries** take a mask of the layers they see, every layer unless given:
  `ray_hits`, `ray_hit_object`, `ray_distance`, `ray_static_hit`,
  `ray_static_distance`, `ray_static_hits`, `ray_dynamic_hit`. Characters,
  ragdoll bones and wheels are on layer 0.
- **Moving a body** (`rigidbody_place`) wakes a dynamic one, so one asleep
  on the ground and put in the air falls.

Held to (`tests/test_collision_filter.ae`): two boxes 0.3 m apart, 1 m wide,
set to ignore each other land on the ground and come to rest still 0.3 m
apart within 1 cm; set back they push apart to 1 m. A pair set before one
of them has a body, and a collider added to the other after, keep to it. A
box on a layer the slab's does not meet falls through the slab to the
ground while a box on layer 0 rests on it, and with a collider added later
still falls through; the layers set to meet, the slab holds it. A ray down
through the slab sees the slab, with the slab's layer masked out the box
under it, and with only that layer the slab. Two runs of the same scene
are the same to the bit. A pair costs about 1.5 µs to set and 0.3 µs to set
back (Apple M1 Pro), and 240 steps of 200 boxes take the same 34 ms with 199
pairs set as without.

## Ragdolls

`ragdoll(e, name, position, friction_torque, hertz, damping_ratio)` is
aephysics's twelve-bone human with a game object per bone (named
`"<name>/<bone>"`, drawn as the bone's capsule), following its bones every
step. `ragdoll_kick` and `ragdoll_set_velocity` act on all of it.

Use the identifiers in `ae3d.physics` when working with ragdoll bodies.
For example, `physics.ragdoll_bone(r, physics.BONE_NECK)` returns the neck
object. A standard figure uses `physics.BONE_COUNT` slots. When allocating
pose buffers for extended figures, use `physics.MAX_BONE_COUNT` and check
optional slots with `physics.ragdoll_has_bone(r, index)`. Animation joints
have a separate numbering scheme.

`physics.ragdoll_bone_reference_rotation(r, index)` returns the body's rest
orientation. To measure rotation from rest in world space, multiply the
current body rotation by the conjugate of this reference. Both accessors
return identity for an absent body.

For collision geometry use `physics.ragdoll_bone_bounds(r, index)`. When
`.found` is true, `.lower` and `.upper` give the world-space corners of
the axis-aligned box. `physics.ragdoll_bone_friction(r, index)` reads the
body material before mixing friction with the surface it touches.

For contact effects, `physics.ragdoll_flesh_extreme(r, index, direction)`
returns the world-space point on the posed mesh furthest along a unit
direction. Read `.at` only when `.found` is true. With a nonnegative radius,
`physics.ragdoll_flesh_extreme_near(r, index, direction, centre, radius)`
restricts the search to the cylinder through the supplied centre,
parallel to the direction. Pass a downward direction to find the bottom
of a foot, or use `ragdoll_flesh_lowest` for just the height and flag.

`ragdoll_stand(r, ground, hertz, damping_ratio)` makes the figure stand:
its pelvis is sprung upright to the ground's body and every bone is held
at its pose by a kinematic anchor through a parallel joint -- the pose
drive of an active ragdoll, rotation only -- so it stands, and stays
standing, until `ragdoll_release` lets the springs and anchors go and it
falls as the figure it is. `ragdoll_turn(r, yaw)` turns the whole figure
about its pelvis before it stands. `ragdoll_of_shape(p, shape)` answers
which ragdoll a hit event's shape belongs to, which is how a car knows
what it struck.

`ragdoll_set_solver_iterations(r, position, velocity)` sets how many
times the solver works over every bone's contacts and joints each
sub-step, and `rigidbody_set_solver_iterations(rb, position, velocity)`
one body's (aephysics#384, PhysX's `setSolverIterationCounts`): 1 to 255,
1 and 1 the world's one pass and the default, bit for bit the solver
without them. A pair runs the most either of its dynamic bodies asks for.
A light body pressed between a heavy one and the ground wants more: a
limp figure under a 1380 kg car dropped 3 m was pushed back up at 2.12 m/s
at one pass and 0.32 at 4 and 4. Each pass costs about 65 ns a
constraint (25 figures lying: 0.64 ms at one pass, 3.44 at 4 and 4), so
the people plaza sets 4 and 4 only on the figures its car can reach
before it stops, back to 1 and 1 once out of reach, and 2 and 2 on its
wheels.

`ragdoll_dress(r, skeleton)` puts a skinned figure on the ragdoll: a
`skin.Skeleton` whose bones are named as the engine's Blender pipeline
names them (`Hips`, `Spine`, `Chest`, `Neck`, `ThighL`, `KneeL`,
`ShoulderL`, `ElbowL`, ...; `ragdoll_dress_named` takes another rig's
names). Dressing builds the ragdoll again as the rig's own figure
(#529): the rig is put in its bind pose (`skin.skeleton_strike_bind`:
every bone where its inverse bind matrix says the mesh was modelled, not
wherever the file's nodes were saved -- a Blender export carries the
scene's pose, a stride, a turned body; #539), faced the ragdoll's way
from where each one's feet point and stood on its pelvis, then every
body's joint is put at its rig bone's head and every bone turned to run
along the rig's line -- pelvis to spine, spine to chest, chest to neck,
each thigh to its knee, each arm to its elbow, the neck and forearms to
their own child (head, wrist) and each calf to its ankle -- its capsule
stretched to the length (aephysics.human's `human_fit_shape`). An ankle
is the calf's child or, on an IK rig whose feet hang from its root (the
Quaternius characters, Rigify's), the bone heading on the leg's line
below the knee; a foot with no toe bone points along its own +y, the way
a glTF bone runs. Where the skeleton carries its skinned mesh (a glTF's
does: `skin.skeleton_add_mesh`), the feet are fitted to the flesh: a toe
the rig has no bone for is the foot's farthest point forward, and both
shins end, by one length, where the lower fitted foot's underside meets
the mesh's sole -- an IK rig's ankle bone can sit at the sole, and a foot
hung below it stood the Adventurer 6.4 cm off the ground. An IK foot is
carried by its calf from then on, so it goes where the shin goes.
Measured in the bind pose, the figure is then left as it stood: the rig
back in the pose it had -- a clip's frame, or the pose the file saved --
the bodies put on it and the root riding the pelvis as the two stand
there, so dressing moves no bone and a figure dressed mid-clip starts in
the clip's stance (#542). The rig's bind pose is then the
ragdoll's rest pose: each joint's spring sits where the reference's did
about its rest, and its limits are a person's ranges measured on the
figure itself (aephysics.human's `human_anatomical_limits`: up from its
pelvis to its neck, forward the way its toes point). Kept as the
reference had them about its rest, the hips' cones turned with the
pelvis body, fitted along the rig's pelvis bone: an MPFB one runs 20 to
32.5 degrees up and back, each cone leaned that far forward of the
figure, and a thigh hanging straight down was past it (#706). The
rotation a body carries to its
bone is a twist with no bend, so a spine that curves -- an MPFB human's
leans 7 degrees forward, then 9 back, its neck's base 14 cm forward -- is
held curved instead of driven straight. The figure is set down with its
feet where the reference's were; a standing ragdoll stands again, its
bodies new and its game objects the same. A ragdoll dresses once.
Every fixed step the root rides the pelvis and each
mapped bone takes its body's rotation, parents before children, and the
unmapped bones (wrists, toes, the crown) follow their parents, so the
mesh weighted to the rig stands, falls and lies as the ragdoll does with
its own bone lengths intact. The ragdoll's capsule models go unseen.

`ragdoll_follow(r)` turns it round: the rig drives the ragdoll. Every
fixed step each mapped bone's kinematic anchor is driven to where the
rig has the bone (the dressing's offsets, inverted), and the bodies
follow through their joints' springs -- the pose drive of an active
ragdoll. So a rig animated by a clip walks its figure as an animated
character while the figure collides as the ragdoll it is, and
`ragdoll_release` -- on the car's hit event -- lets the anchors go and
the bodies drive the rig again from wherever they were: the character
animated until the moment it is struck is the ragdoll that falls. The
street's walkers are this: the export's gait cycle on a player per bone,
the root placed each step where the walker has got to at the clip's own
pace (0.85 m/s), the ragdoll a step behind.

How the bodies are driven from an animation (anchors, motors within a
torque budget, aims, per-body modes and weights), and what is built on
them (hits, shoves, knockdowns, get-ups, deaths), is
[docs/motion/physical.md](motion/physical.md).

### Inspecting a fall

Read the ragdoll after a fixed step. Call `physics.ragdoll_energy(r)` once
to get both the kinetic energy in joules and the simulated mass in kg.
The sum includes rotation about each body's centre of mass. For example,
the maximum rise from converting all that energy into gravitational
potential energy, in metres, is

```aether
energy = physics.ragdoll_energy(r)
gravity = core.v3_len(physics.physics_gravity(physics.of(e)))
if energy.mass > 0.0 && gravity > 0.0 {
    rise = energy.joules / (energy.mass * gravity)
    println("Rise from kinetic energy alone: ${rise} m")
}
```

A powered joint can add energy after landing. Use
`ragdoll_bone_drive_count(r, bone)` to check for active springs, motors,
anchors, muscles and non-dynamic bodies. A zero-speed motor adds friction
and does not count. Contacts with moving objects can also add energy.

For motion matching, `ragdoll_bone_origin_velocity` reports the velocity
at the bone origin. `ragdoll_bone_linear_velocity` reports the velocity
at its centre of mass. They can differ when the bone spins.
`ragdoll_cone_gap` reports the remaining swing angle in radians, negative
past the limit. Missing bones and joints without an enabled cone return
zero. `ragdoll_foot_held(r, side)` reads the foot lock for the left (0)
or right (1) side.

## Vehicles

`vehicle(chassis, wheels, mounts, suspension_hertz, suspension_damping,
travel, max_torque, max_speed, max_steer)` builds a car from a chassis
(a rigidbody with its colliders on it) and four wheel objects, placed at
their mounts in the chassis's frame -- front left, front right, rear
left, rear right -- and joined by aephysics's wheel joints: a spring
along the chassis's up with a travel limit (the suspension), a motor
about the axle (the drive), and steering on the front pair with its own
spring and limit. `vehicle_drive(v, throttle, steer, brake)` sets the
motors each step: the rear wheels drive, the brake is every motor holding
its wheel still at full torque, and a wheel neither driven nor braked
rolls free. `vehicle_speed` is the chassis's speed along its heading.

Two things learned building it, both now in the module rather than in the
program: a wheel's collider is a sphere, because a faceted cylinder sits on
a facet and will not roll; and both joint frames share one basis with the
wheel body unrotated, so the wheel rests where the joint has nothing to
undo. A first car crawled because its free wheels had motors at speed zero
-- a motor holding a wheel still is a brake.

## Racing cars

`vehicle()` above is a car on joints, for a street. A car to race is
`ae3d.vehicle` (#1231): one rigidbody, its chassis, and four wheels that are
not bodies at all but a model each, stepped with the world.

- **The tyres** (`ae3d.tyre`) are Pacejka's Magic Formula 5.2: each
  force's peak, its slope at no slip (the cornering and slip stiffness)
  and how both fall with load, combined slip, and a contact patch that
  heats with the power it slides and cools rolling, gripping best in its
  window and wearing as it slides. The slips lag the road by a relaxation
  length scaled by how steep the force curve is, so a rolling tyre builds
  force over a few tenths of a metre and a sliding one, past its peak,
  follows at once instead of ringing through zero.
- **A racing tyre's heat** (#1303) is two nodes, as West and Limebeer
  model a slick (Vehicle System Dynamics 60, 2022). The tread sits on a
  carcass that conducts to it (`carcass_conductance`, p3 pi D W) and
  takes the heat of its own flexing as it rolls, slid or not (`flex`
  times the speed times kx |Fx| + ky |Fy| + kz |Fz|). The carcass is the
  store that keeps a raced tread in its window down a straight: on one
  node a raced super-soft fell from 97.5 C to 45 C in 15 km. The tread
  cools by forced convection over its face, less the patch (`air_area`,
  `air_length`; h = (K/L) 0.0239 Re^0.805, with the air's K and nu at the
  film temperature from Incropera's Table A.4). It also cools by
  conduction into the track (`VehicleSpec.track`) over the patch's
  adhering share (`road_conductance`, `patch_width`, `patch_coeff`,
  `adhesion_*`). Each term is off at zero, and `model_passenger` has none
  of them, so a road tyre heats to the bit as before. `heat_rolling`
  takes the forces, load and slip angle; `heat` is the same with none.
  `set_temperature` seeds both nodes, `set_carcass_temperature` the
  carcass alone.
  Eq. 5's forces are in kN (`flex` = p2 m_c / D / 1000 per N): in N the
  flexing heat would pass the rolling resistance's whole work many times
  over.
- **The car** (`ae3d.vehicle`): a ray down each strut finds the road under
  the wheel; springs and two-rate dampers with bump stops, anti-roll
  bars, roll centres that move the lateral force's height, Ackermann
  steering, brakes with a front bias, downforce and drag. The drivetrain is
  an engine on a torque curve with a gearbox, a clutch, and an open,
  locked or limited-slip differential, solved by sequential impulses
  between the engine, the axle and the wheels. Give `drive.crank_axis`
  the direction of positive crank spin in chassis coordinates to make
  the body react to a change in revs. The solver normalizes the axis
  and applies the opposite of the crank's net change in angular momentum
  over the step, including clutch take-up. Steady revs give zero reaction.
  The default zero vector leaves this off. Gyroscopic effects are outside
  this model. Traction control cuts the
  throttle between a target slip ratio and twice it; the clutch bites by
  the revs over idle or the road speed through the gear, whichever is
  more, and eases with traction control. A gear change cuts the drive for
  `shift_time`, then the clutch takes up over `engage_time`. With
  `rev_match` (a semi-automatic box), a change down blips the engine to the
  new gear's revs, so braking at the threshold stays within 1% of steady
  braking in that gear and the rears hold below their peak slip. Without
  it, the game blips through `set_throttle` and slips the clutch through
  `set_clutch`, heel and toe. `engine_throttle` is the throttle the engine
  is on, not the pedal: through traction control, open through a blip
  (`blipping`), held at idle, shut at the limiter. An ECU's blip ends once
  the revs arrive (54 to 62 ms for the reference car); a spec's `blip_time`
  holds it open at least that long while the drive is cut or taking up, as
  a driver's heel and toe does (0.1 to 0.3 s), the revs flaring over the
  gear's and the clutch pulling them back. The car's sound is told the
  load over each step's sub-steps (`heard_load`), not its end, so a
  downshift's blip is heard on load and as long at any step rate the car
  holds at (#1560). `save` and `restore` take the car's whole
  state as floats, for rewinds and replays.
- **Ignition cut and speed limiter** (#2191): `vehicle.set_ignition_cut(v,
  share)` makes a share of the engine's firings miss, 0 (none, the default)
  to 1 (all), and leaves the throttle where the pedal has it. It is for a
  law of the game's own: a launch's revs, a flat shift, an engine that
  misses. `vehicle.set_speed_limiter(v, m_s)` holds a road speed by the
  same cut, as a pit lane's limiter does with the foot flat; 0 is none. It
  cuts nothing `LIMITER_BAND` (0.5 m/s) under its speed, everything at it
  and in proportion between, so a car comes up to it and not past it. Where
  one step at full pull gains more than the band, the band is that gain. The
  speed it goes by is `vehicle.rolled_speed(v)`: what the car comes to once
  its driven wheels and engine roll with it, since wheels that slip carry
  speed the road has not had yet. It
  cuts and never brakes: faster than its speed, or downhill, a car is
  slowed by its drag and its engine alone. `vehicle.engine_cut(v)` is the
  share that misses now, the greater of the two. With `engine_throttle`
  open it tells a cut from a lifted foot. A cut engine is braked by its
  friction (`drive.friction`, `drive.friction_rpm`); `drive.pumping` is the
  share of that which a shut throttle makes and an open one spares. No
  source was found for that share, so it is 0: the same friction either
  way, until a car's spec says otherwise. The cut is in the saved state
  (`save`, `restore`: `STATE_FLOATS` is 88, it was 85), and a car that never
  asks for one runs the same to the bit. `tests/test_ignition_cut` holds it.
- **The tyre in the ride** (`set_tyre_ride(spec, corner, stiffness,
  damping, unsprung)`, #1301): the tyre's vertical stiffness and damping,
  and the corner's unsprung mass (the wheel, upright, brake and half the
  links). Set, each wheel is a mass of its own on its strut's line: the
  strut between it and the chassis, the tyre a spring and a damper between
  it and the road, as a quarter-car has it (Gillespie 1992, ch. 5). The
  tyre's squeeze is the load its grip reads; the strut's force is what the
  chassis gets; the wheel hops at sqrt((k_t + k_s) / m_u) / 2 pi. The
  road is met where each wheel will be at each of its sub-steps, a ray
  each from the mount carried on at its speed, so the tyre's spring and
  damper act on the road under it as it comes. There are enough sub-steps
  for no more than 0.3 m of road to pass between two (a contact patch's
  length) and for the hop to turn no more than 0.62 rad in one. Through the
  step the chassis answers (below).
  Give the
  chassis body the sprung mass (the car's less four unsprung): the wheels
  weigh on their own tyres. `wheel(v, k).deflection` is the squeeze, for
  drawing the tyre. Unset, a wheel meets the road as a rigid radius, as
  before, to the bit. It costs about 2.4 µs a wheel a step.

  Stepped at a game's 1/60 s it holds (#1310). Before, the road was met
  by one ray a step, its rise carried on from the step before, and each
  mount was held to its speed as the step began, so the chassis met a
  23 Hz hop 140 degrees late. The strut's damper then fed the hop: a front
  tyre's load at rest swung 550 to 2,260 N and grew, and at 70 m/s on a
  class A road the tyre was off the road more than half the time and the
  car slowed from 70 to 45 m/s. A step's load is its sub-steps' mean.
- **The chassis answers within the step** (#1800): the struts, the tyres
  and the wheels share one set of sub-steps, in which the chassis moves as
  the forces on it (its weight, the air, every strut and tyre) will have
  the world's step move it. Held at the speed the step began with, it met
  each spring a step late, which feeds a spring: near standstill a tyre is
  one, its stiffness over its relaxation length. `spec_formula` on its
  brakes, given a yaw rate of 1e-6 rad/s, shook itself to
  0.42 rad/s at 60 Hz and 0.33 at 120 Hz. It comes to rest now, under
  1e-9 rad/s after six seconds at 60, 120, 240 and 480 Hz, as `spec_gt`
  does, on rigid wheels and riding ones (`tests/test_vehicle_stand.ae`).
  A kinematic chassis answers nothing.
- **A braked car holds on a slope** (#1801): under 0.5 m/s a tyre is the
  spring its carcass is, wound up by how far its contact has moved, and it
  stays wound with the car still; past its peak it slides. On one in five
  `spec_formula` is within 0.01 mm of its place after a minute, along the
  slope and across, at 60 to 480 Hz, where it crept 5 to 7 mm/s, up to 42
  cm; on two in one it slides (`tests/test_vehicle_stand.ae`).

  Over the same 1/60 s windows, at 70 m/s on class A
  (`tests/test_tyre_ride.ae`, 2026-12-24), a front tyre's load swings, and
  is off the road:

  | the world stepped at | 60 Hz | 90 Hz | 120 Hz | 240 Hz | 500 Hz | 1 kHz |
  |---|---|---|---|---|---|---|
  | load swing over 1/60 s | 54% | 53% | 54% | 55% | 55% | 55% |
  | before #1800 | 43% | 40% | 44% | 48% | 52% | 53% |
  | off the road | 2.7% | 4.5% | 5.4% | 6.6% | 7.4% | 8.0% |

  So a game's 60 Hz has the load's swing within 4% of the fine step's. The
  shortest hops off the road still want 240 Hz or more
  (`engine.set_fixed_step`); racing simulators step their cars at 333 to
  400 Hz.
- **The tyre's cylinder** (`set_wheel_cast(spec, corner, WHEEL_CYLINDER,
  width)`, #1510): the wheel meets the ground with its tyre, not with a ray
  from its hub. The rim's two circles, `width` apart across the axle and
  steered with the wheel, are swept down the strut (aephysics#249's cast,
  a 48-gon, 0.07% of the radius off at most) from a radius above the
  mount, so the cylinder reaches as far as the ray and a wheel bottomed on
  its stop still finds the ground. Ground steeper than 60 degrees (a
  wall, or a kerb's far face) is passed through to what is under it, as
  Jolt's max slope angle does. The contact is taken in the wheel's middle
  plane, where the ray's is, and the strut's length is where the tyre's
  circle passes through it. So a kerb's edge meets the tyre's front as the
  tyre rolls up to it, not its hub once it is over the edge. 6 cm short of
  a 30 degree ramp's foot, the ray still sees the flat, and the cylinder
  lies on the ramp 16.41 mm up, as the circle's tangent gives
  (`tests/test_wheel_cast.ae`). Riding tyres meet the road ahead the same
  way. On the flat it is the ray, and a car on its tyres keeps to the ray
  car's path within 0.0001 mm over a second at 20 m/s. `WHEEL_RAY`, the
  default, is unchanged to the bit.
- **Two cars ship**: `spec_formula` (600 kg, an open-wheeler with wings)
  and `spec_gt` (1300 kg, a road-going GT on soft springs that rolls,
  dives and squats where it can be seen).
- **In the engine** (`ae3d.car`): `attach(chassis, spec, mass, inertia)`
  puts a car on the chassis's rigidbody and steps it from the physics's
  step hooks (`physics_add_step_hook`), before the world steps and after
  its transforms come back. Many cars' forces are worked out beside each
  other on the job pool (`physics_set_step_work`, #1687), the same to the
  bit on any number of threads: 24 cars take 64 us a step on 8 threads and
  291 us on one (i7-13700K, `tests/test_car_jobs.ae`). A game's own step
  hook can do the same with the part of it that touches nothing shared.
  `set_wheel` parents a wheel object to the
  chassis and places it each step at its strut, steered and turned by the
  road it rolled. The tyre effects are keyed on how far past its peak each
  tyre slips (#1279): `tyre.slip_share`, its slip ratio and angle each over
  the slip its Magic Formula peaks at (`tyre.peak_slip`), combined as the
  friction ellipse combines them, so 1 is the peak. Keyed on the tread's
  sliding speed, a car at its limit at 80 m/s (6 degrees of slip, 8.4 m/s
  of slide) smoked and marked through every fast corner. `marks(c, n)` lays
  skid marks past the peak (`MARK_SLIP` 1.0) and on until the tyre falls
  under half of it (`MARK_HOLD` 0.5, half its patch still sliding, #1398),
  so a tyre scrubbing in and out of its peak through a bend lays one mark,
  not dashes (`mark_on(c, k)` reads it). They are lines of
  `ae3d.groundmarks` ([rendering.md](rendering.md)), a segment every 0.3 m of
  the way at any step, the oldest laid over when all `n` are down, each end
  as dark as the tyre slipped there (`mark_dark`, #2087): nothing at the
  peak, all of it from twice the peak's slip (`MARK_FULL`). A tyre that
  touches its peak for one step leaves nothing, and a mark comes in and goes
  out with no edge across the road; `smoke(c, seed)` puffs from each tyre from 1.2 of its peak, full at
  2, weighted by the power its patch turns to heat (full at 50 kW), so a
  slow slide does not billow. Both ask the ground: `vehicle.set_surface_smoke(v,
  material, share)` and `vehicle.set_surface_marks(v, material, share)` give
  a ground's share of a road's, 1 unless told. A gravel bed gives way under a
  tyre before it burns, so give it 0 (#2175). A lock-up is a blue-grey haze seen through:
  born about the tread's width, grown to about the wheel's size, gone in 0.35
  to 0.7 s. A tyre sliding on builds it over 1.5 s (`SMOKE_BUILD`) to a spin's
  thick cloud, up to 4 m and 2.6 s, less the faster the car goes
  (`SMOKE_CLEARED`, 25 m/s) (#1554). Smoke and spray drift with the world's
  wind, 0.7 of it so near the road (`wind`, #1948). Rubber is worn off and
  heated where the tread touches the road and not the film on it, so marks
  are fainter and smoke is thinner by the scene's wetness (`engine.wetness`),
  and under a full film, or so near one that no mark could be seen
  (`MARK_SEEN`), there is neither (#2041). All of it
  is the game's to state (#1894): `look = car.tyre_smoke()` is the look a car
  starts with, its sizes in the tyre's own widths and radii so one look serves
  a kart and a lorry; change its fields and `set_tyre_smoke(c, look)`, before or
  after `smoke`. `tyre_spray()` and `set_tyre_spray` the same for the water,
  `smoke_emitter(c, k)` and `spray_emitter(c, k)` are each wheel's emitters.
  `spray(c, seed)` (#1377) throws the road's
  water from each tyre, by the world's wetness (`engine.wetness`) and the
  tread's speed (from 3 m/s, full at 50), from the back of the contact, up
  and back at 0.09 of the tread's speed. A damp road's spray has as many
  puffs as a soaked one's and less water in each (#2124): one `a` opaque from
  a soaked road is `1 - (1 - a)^w` from one of wetness `w` (Beer and Lambert),
  a thin even mist ([before and after](images/spray-damp-road.webp)). `thins` in the look says how much of the missing water
  thins the puffs, 1 all of it; what it leaves makes them fewer, down to 0,
  which costs less to draw on a damp road and shows them apart. `carries`, 0.05, is
  the least share of that water a puff has: at wetness 0.01 there are a fifth as
  many puffs with 0.05 each. The drops are mostly 0.1 mm and
  under (TRL's spray studies; Weir, Strange and Heffley, FHWA 1978), the
  air's within 0.03 s (Stokes), so the spray is a mist that rises a metre
  or so, hangs in the wake and settles at 0.3 m/s: the car behind drives
  into it. Soaked at 25 m/s, test_car has it about a metre up and metres
  behind; dry, or at a crawl, there is none; and `sound(c, cylinders)` plays an engine
  note pitched by the revs and the firing order, tyre squeal from 0.85 of
  the peak (a car is heard at its limit) and wind by the speed, made at
  start-up, so no audio file ships.
  test_car holds it to a corner: the formula car on a steady 0.3 lock,
  its speed rising 0.5 m/s a second, corners hardest at 9.47 m/s2 and
  27.8 m/s with its tyres at 0.955 of their peak; under 95% of that no
  tyre passes its peak and it lays no mark and puffs no smoke, and pushed
  past its limit it slides (10.8 of the peak), marking and smoking.

`examples/race_track.ae` is an oval with kerbs, tarmac and grass of
different grip: the GT from `resources/blender/car` drives itself round
on a pure-pursuit line until a key is pressed (`AE3D_CAR=formula` for the
open-wheeler), followed by a sprung chase camera that widens its view
with speed.

Held to numbers (`tests/test_tyre.ae`, `test_vehicle.ae`, `test_car.ae`,
`test_tyre_ride.ae`):
- the tyre's lateral peak and cornering stiffness are the formula's to
  the newton; the slip after one relaxation length is 63% of its step;
  three minutes of 40 kW sliding at 30 m/s brings the tread to 74 C;
- a road tyre heats to the bit as the one-node law, forces and a hot
  track or not (`test_tyre_heat.ae`); the air's K and nu at a 61 C film
  are 0.0288 W/(m K) and 19.33e-6 m^2/s, Incropera's rows interpolated; a
  10 kW slip step at rest lifts the front super-soft's tread 5.25 K in the
  first second and its carcass 0.025 K, the pair relaxing over 7.7 s
  and matching the two-mass closed form to 4 digits after 60 s, every
  joule accounted for; on a lap of a game car's duty
  (`tests/fixtures/tyre/duty_class_a.csv`, 71.6 s, looped 24 times) the
  super-softs' carcasses swing 0.3 to 0.5 K while their treads swing 10.5
  to 13.7 K, heating in every sample past 15 kW of slip, where a lumped
  one-node tyre swings 1.2 K. That car settles its treads at 40 to 49 C:
  it averages 2.3 kW of slip a front tyre, where holding 97 C takes about
  7.5 kW, so the paper's constants are a fit to its car, not every car's;
- at rest the wheels carry the car's weight, split as its centre of
  mass sits; flat out in sixth it settles at 84.84 m/s where the power
  balance says 85.17; the downforce is ½ρC_LAv² to the newton; on a
  skidpad it runs a 59.3 m radius where the bicycle model with its
  understeer gradient says 58.6; the open diff turns the wheels in the
  ratio of their radii within 1%;
- the GT at 0.49 g rolls 0.0137 rad where its springs, bars and roll
  centres give 0.0136; below the limit it brakes at 4.575 m/s² against
  4.572; at full pedal the wheels lock and stay locked;
- two runs with the same controls are the same car to the bit, and a
  restored car steps on to the bit as it did;
- stepped by the engine, the car is the car stepped by hand, to the bit;
  a front wheel's drawn turn is the road it rolled within 0.001 rad; a
  wheel rolling lays no marks, and wheels locked from 25 m/s lay a segment
  every 0.3 m of the road they slid;
- with the tyre in the ride (280 kN/m, 20 kg a corner): at rest each tyre
  is squeezed by its load over its stiffness to rounding, the four carrying
  the whole car; held and dropped 2 mm, a front wheel hops at 23.345 Hz
  where sqrt((k_t + k_s) / m_u) / 2 pi gives 23.337; at 30 m/s down 200 m
  of an ISO 8608 class A road (2.8 mm rms) the chassis's vertical
  acceleration is 1.91 m/s² rms against 2.04 from a pitch-plane car (heave,
  pitch and two unsprung masses) integrated beside it; a restored car steps
  on to the bit. Without it, `test_vehicle` reads the same to the digit.
- **The ground it stands on** (#1692): each tyre reads the velocity of the
  body under it at its contact, so its slip is against that ground, moving
  or not. Parked on a deck at 2 m/s, along it or across it, a car stays
  within 1 mm of its place for 10 s. A dynamic body takes the opposite of
  each tyre's force where it stands: a car's weight presses a raft, and
  pulling away drives the raft back by the momentum the car gains, within
  1%. A light body gives way within the car's sub-steps, so a 20 kg plate
  under driven wheels goes back no faster than the tread drives it. The
  forces on the ground are gathered with each car's own work and put on the
  bodies on the main thread, car after car (`physics_set_step_settle`), so
  two cars on one raft are the same at any number of threads
  (`tests/test_vehicle_ground.ae`). Stepping a car by hand, `vehicle.step`
  does both; `vehicle.step_own` and `vehicle.press_ground` are its halves.
- **The air it moves through** (#1328): `set_air_velocity(v, velocity)`,
  the air's velocity at the car (world space, m/s; zero, still air, by
  default), and `set_clean_air(v, downforce_share, drag_share)`, the
  shares of its downforce and drag it keeps in that air (each 0 to 1; 1,
  clean air, by default). The aero takes q = 1/2 rho u^2 from u, the
  car's velocity less the air's along its heading, so a head wind of w
  m/s gives the drag and downforce of w m/s more speed, and a tow behind
  another car less. The shares take what a wake's turbulence costs beyond
  its slower air: a wing in dirty air loses more downforce than q says.
  The side component of the air loads nothing (no yaw aero). The radiator's
  ram air is the same u. A steady wind, a gust and a wake are all these two
  inputs, set by the game each step. The wake model itself (the air and
  turbulence behind and beside a car) is the game's, as rFactor 2 and
  Assetto Corsa reduce the air speed the aero sees and UE5's Chaos
  vehicles take a settable wind. Both are in `save` and `restore`. With
  the defaults the car steps as before to the bit; `test_vehicle` checks
  that a head wind of w gives the still air's drag and downforce at w more
  speed, and that keeping 0.7 of the drag the car settles at the power
  balance for 0.7 of the drag area, within 1.5%.

### Damage (#1260)

What a crash does to how the car drives, each a number on the car that a
game, a save or a replay can read and set, and `repair` puts back:

- **The wheels' geometry**: `set_toe` (turned from true, added to the
  steer), `set_camber` (leaned: the tyre's camber thrust, and its grip
  falling away as it leans off its contact) and `set_strut` (bent longer
  or shorter: the corner rides higher or lower). A toed or leaning wheel
  pulls the car; a bent strut leans it.
- **The tyres**: `set_pressure` and `set_leak`. A flat (`ae3d.tyre`'s
  `flat_grip`, `flat_stiffness`, `flat_drop`, `flat_rolling`) has under
  half its grip, a third of its stiffness, rolls on a quarter less radius
  and drags twelve times as hard: a puncture pulls the car to its side.
- **The wings**: `set_aero(front, rear)`, the share of each wing's
  downforce left, its drag with it.
- **The engine**: `set_engine_health` scales its torque and pulls its rev
  limit in toward three quarters; `set_radiator` is how well the coolant
  sheds the engine's heat, read as a temperature (`coolant`) that holds at
  the thermostat's 90 C on a sound radiator and climbs with a broken one;
  past 120 C the engine harms itself.

**From crashes** (`ae3d.car`): `feel(c, crumple)` listens to the chassis's
crumple, and each crush harms what is near where it struck, weighted by
distance, by the energy it spent there:

- a wheel struck within its radius and 20 cm is bent about its centre as
  the blow's moment turns it -- toe, camber and strut -- past 400 J, about
  a degree for each 1.5 kJ more, to 0.2 rad;
- a sharp crush (a corner, an edge, a post) at the tyre punctures it past
  800 J, flat in seven seconds; past 6 kJ it bursts;
- `set_zone(c, ZONE_ENGINE | ZONE_RADIATOR | ZONE_FRONT_WING |
  ZONE_REAR_WING, centre, reach)` places the parts under the body: the
  engine's health is lost a joule in 60 kJ, the radiator's in 12 kJ, a
  wing's in 4 kJ. A wing made an `ae3d.breakoff` part is gone when it comes
  off: its `on_break` sets the wing's share to 0.

**Wheels torn off** (#1403): `set_wheel_strength(c, k, newtons)` gives a
corner's links and upright the force they carry before they fail. Each
step's contacts on the chassis load them by the force it takes to stop the
wheel with the chassis (its mass times the change of velocity the push and
turn give the chassis at the wheel, over the step) and by a blow within the
wheel's reach. Where the chassis's crush structure still crushes, the push is
no more than its force there: the chassis slows over its crush. Spent, at
its rigid stop, the push is whole. Past the strength the wheel is torn off:
its corner gives nothing more (`vehicle.set_wheel_off`, saved with the
car's state), the wheel object leaves as a body with the corner's mass,
a cylinder at the tyre radius and a tyre's material (the tyre
model's peak grip, a bounce of 0.5), set clear of the road it stood
squeezed into, at its hub's velocity and spin as the tearing step ended
(its links held through that step), and the game is told (`on_wheel_off`).
If it starts deep inside the chassis, its collision with that car is
suppressed until its cylinder clears the car. It can then hit that car
again. A chassis that carried the wheel's mass loses it, its centre and inertia
with it. `tests/test_car_tear.ae`: the GT with 0.6 m of crush at 300 kN
then its rigid cell, links at 60 kN: into a wall at 200 km/h the links see
450 kN and all four wheels leave, the chassis 80 kg lighter, the wheels on
toward the wall at 2.3 m/s at most (55.2 given the chassis's velocity from
before the blow), up at 2.4 m/s at most (9.9 started in the road), and
bouncing; at 40 km/h they see 7.8 kN and hold.

A blow takes as long as the structures between the two bodies take to stop
it (#1634, #1715). The solver stops a contact's closing speed within one
step whatever the step. The two bodies press on each other with one force,
so it is the weaker of their crush structures' forces F at that spot. Up to
F they are springs, one after the other: 1 / k is the sum of each one's
1 / k. A contact closing at v between bodies of reduced mass mu then peaks at
P = min(F, v sqrt(k mu)) and takes pi mu v / (2 P), as a half-sine of the
impulse that stops it. Each link takes the most a wheel on that spring takes
from the chassis's acceleration over that pulse (undamped): the wheel's mass
times the acceleration for a pulse far longer than the links' period, and
sqrt(k m) times the change for one far shorter.

`crumple.set_stiffness(k, newtons_per_metre)` gives a structure's stiffness
before it crushes. It is apart from the yield speed, which only says what
dents. Given none, the contact is taken to reach F at the yield speed, which
is stiff: 2.3e7 N/m for two 505 kg cars at 153 kN and 2 m/s. A 1988 to 1991
survival cell takes 2,000 kg on its side and narrows by 2 cm at most, so at
least 9.8e5 N/m. At a rigid stop the stiffness is the car's
`set_stop_stiffness(c, newtons_per_metre)`; given none, the blow comes at
once. ae3d.crumple notes the only rule-book figure for a survival cell's
stop: in 1995, a static 30 kN at most 20 mm (at least 1.5e6 N/m).

Where no crush structure gives the time (none attached, or none at the
point struck), a contact lasts the car's contact time (#1655):
`car.CONTACT_TIME`, 0.1 s, the shortest of the 98 to 215 ms that 30
staged low-speed collisions between cars lasted whatever their closing
speed (SAE 2002-01-0540), as a contact on a linear spring does. A game
sets its own with `set_contact_time(c, seconds)`, 0 for rigid.

Along the suspension's travel a blow reaches the wheel through its spring
and bump stop, not its links (#1651). The strike at a wheel counts only
the part of the push across that travel, and the damper's force is not
added as a blow; ae3d.vehicle gives it every step at the strut's speed.

| formula car, Paddock's corners (10.9 kN front, 13.2 kN rear) | links' peak, before | after |
|---|---|---|
| two cars with no crush structure, nose to tail at 1 m/s | 23.2 to 34.4 kN, all eight torn | 0.31 kN |
| the same at 2.7 m/s | 64.9 to 92.3 kN, all eight torn | 0.68 kN |
| its floor down at 1.6 m/s onto a kerb beside the front right wheel | 21.4 kN front right, torn | 1.32 kN |
| slid sideways at 10 m/s into a wall at the front right wheel | | 11.6 kN, torn |

| two 505 kg box cars, 150 kN of crush yielding past 2 m/s, one nudged into the other's back | links' peak, before | after |
|---|---|---|
| at 2.7 m/s | 71.2 kN every corner of both | 7.40 kN |
| at 1 m/s | 18.3 kN | 4.53 kN |

The game's corners hold 10.9 kN front and 13.2 kN rear: before, every wheel of both cars tore off.

Held to numbers (`tests/test_vehicle_damage.ae`, `test_car_crash.ae`):
- a degree of toe on both fronts turns the car as half a degree of steer
  does each (0.1725 rad against 0.1773 at their tyres);
- on a 120 m circle, the formula car holds 38.1 m/s with its wings and
  31.7 without, where its grip alone says 31.2;
- at half health the engine gives half its torque at 12 000 rpm and at its
  peak, and its limiter falls to 12 575 rpm; on a rolling road its push is
  its torque through the gears within 0.01%;
- the GT's front left punctured flat in four seconds keeps its wheel on the
  road and pulls the car right; a radiator at a tenth runs the engine to
  126 C and its health down to 0.70, a sound one holds 94.5 C;
- a 300 kg block at 14 m/s, broadside at the GT's front left wheel ahead of
  its axle, toes it right and leans its top in, touching no other wheel;
  driven straight the car turns 0.11 rad right in three seconds where an
  unstruck twin turns 10^-9; a 10 cm block's corner bursts a tyre, slower a
  slow puncture, a broad face none; a nose blow harms the radiator more
  than the engine behind it, the front wing and not the rear, and no wheel;
  a 3 m/s tap bends nothing.

## Dents

A struck body keeps the shape it was struck into: `ae3d.dent` (#1255)
presses an impact into a model's own mesh, a point, a push and a depth
falling off over a radius, the deformation field the racing and driving
games build their damage from.

```
dent.set_most(body, 0.12)                                 // no vertex further than 12 cm from its rest
dent.impact(body, hit, push, 0.08, 0.35, dent.ROUND)      // 8 cm deep at `hit`, gone 35 cm away
saved, bytes = dent.save(body)                            // for the game's save; the caller frees it
dent.reset(body)                                          // repaired
dent.load(body, saved, bytes)                             // as it was, to the bit
```

- **Profiles and the crush**: an impact pushes in the metal at its point
  and behind it, as a crash structure gives: the push is full over the
  depth along it and falls to nothing 2.5 depths behind, and across the push
  it falls off over the radius by its profile, `ROUND` a bowl `(1 - t²)²`,
  `SHARP` a crease `(1 - t)²`, `FLAT` a floor to half the radius rounding up
  to it. `impact_line` presses along a segment, a pole's or a rail's line, as
  one crease. `impact` takes the point, push, depth and radius in the world,
  in metres, through the model's position, turn and scale (uneven scale
  too); `impact_local` takes them in the model's own space, its bind space
  where it is skinned.
- **Folds**: `set_folds(m, height, spacing)` folds the crushed metal as
  sheet steel folds, bands across the push standing off it by `height` per
  metre of crush, `spacing` apart, with a fixed noise so the same crash
  folds the same way; 0 dents smooth.
- **Plastic and accumulative**: each vertex's distance is measured where
  it is now, so a second blow deforms what the first left; each vertex's
  offset from its rest is capped by the model's `set_most` or its own
  `set_vertex_most` (a panel held where it meets its frame). Vertices
  sharing a position, a UV seam or a hard edge, move together and are
  capped together, so the mesh does not tear.
- **Normals** turn with the surface: each vertex's authored normal is
  turned by the rotation its smoothing group's faces at its position went
  through, so a dent catches the light, a hard edge stays hard with each
  side turned as its face turned, and the shading meets the untouched
  surface without a seam.
- **Drawn everywhere at once**: the mesh is marked edited and both
  renderers upload it again before the next frame, so the scene, its
  shadows, the depth prepass, the pick and the rays' structures all see
  the dent; a model's shadow mesh (`core.model_set_shadow_mesh`) is
  pressed with it. `model_clone` copies the dents with the mesh; a new
  mesh (`model_set_mesh`) starts whole. A mesh several models draw
  (`core.model_share_mesh`, a glTF file's figures) is never dented in
  place: the model struck is given a copy of its own first. The bounds follow the surface.
- **Its state** is one block on the model, made at the first impact: the
  rest positions and normals, the offsets, a grid of the rest positions
  (about two vertices a cell) to find an impact's vertices, which
  vertices share a position, and the faces at each. An impact costs the
  vertices in its reach, not the mesh's.

Scratches and paint go on as damage masks (`ae3d.damage`, #544): a dent
is the shape, a mask the surface.

Held to numbers (`tests/test_dent.ae`): on a 2 m panel struck 10 cm deep
over 50 cm, every vertex inside the radius moves by the bowl's depth at
its distance within 4 nm, straight down, and none outside it; the slope's
normal at half the radius leans by the bowl's analytic slope (0.3) within
0.01 and the floor's stays upright; a second blow deepens the floor by
the 0.9216 its new distance gives; the model's and a vertex's caps hold
under a blow ten times as deep. A cylinder struck where its seam meets
its end's rim, and a cube struck on its corner, stay closed and keep
their hard edges. A save of three blows, repaired and loaded, is the
mesh and its shadow mesh to the bit; a save cut short, unmarked, of
another mesh or naming a vertex the mesh lacks is refused with the model
unchanged. A panel scaled (2, 1.5, 3), turned and moved is struck where
the world says within 0.13 µm. On Vulkan and OpenGL a roof dented while
drawn draws, its shadow on the ground too, exactly as one built dented,
and the two backends agree. On a 20,164 vertex panel (Apple M1 Pro,
-O2) the first impact, which builds the state, takes 2.0 ms; a 30 cm blow
(about 700 vertices) 0.14 ms; a metre-wide one 1.0 ms.

## Crashes

A body given a crush force dents where it is struck, as hard as it was
struck, from the physics's own contacts (`ae3d.crumple`, #1258); the game
works nothing out.

```aether
c = crumple.attach(car, 400000.0)           // a crush structure that gives at 400 kN
crumple.add_part(c, bonnet)                 // the body's own model is a part already
crumple.set_yield_speed(c, 2.0)             // no dent below 2 m/s of closing speed
crumple.on_crush(c, heard, game)            // each press: what struck, where, how deep, the joules
crumple.on_press(c, about_to, game)         // the same, before the parts are pressed
```

A game that draws a far car's parts at a coarser level of detail puts their
own meshes back in `about_to`: it is told once for each contact that is going
to dent, before any part is pressed, and never of one that leaves no dent.

- **How deep**: a contact's step takes `J (v + v') / 2` of the pair's
  normal energy, `J` its normal impulse, `v` its closing speed and `v' = v -
  J/m` after it, `m` the pair's reduced mass. What is past the yield,
  `(1 - v0²/v²)` of it, is spent crushing, and between two crumpling bodies
  shared as two crush structures in series share it, the softer taking the
  more. The crush is that energy over the crush force: `depth = E / F`.
- **How far it gives** (#1400): a crash structure is specified by its force
  over its crush. `set_crush_length(c, length, behind)` crushes `length`
  metres at the crush force, then gives at `behind` newtons, the stiffer
  member it is mounted on (a car's survival cell), so a fast crash's rest
  buys little more depth; `behind` of 0 is a rigid stop, crushed to its
  length and no further, the rest of the crash left to the contact;
  `set_curve(c, depths, forces, n)` takes a whole
  piecewise force-deflection curve (Kamal's lumped model). A press goes on
  along the curve from the crush already taken at its spot, kept in the
  body's own space (`crushed_at`): the depth whose integral of the curve is
  the energy (`crush_by`). Its spots go with a game's save beside
  `dent.save` (`crumple.save`, `load`, `reset` to repair). With neither, the crush force holds at every
  depth, and a formula car into a wall at 200 km/h dented 4.6 m, past its
  tail.
- **How wide, and how shaped**: the other body's surface at the contact
  (`physics.surface_radius`: a pole's thickness, a ball's radius, a wall's
  breadth) and the panel's own radius (`set_radius`, each part's bounding
  radius unset) make one Hertz radius `R = 1/(1/r1 + 1/r2)`; pressed to `d`
  the dent reaches `sqrt(2 R d) + d`. A presser under a quarter of the
  panel's radius presses `SHARP`, over four times it `FLAT`, else `ROUND`;
  a pole, a rail or an edge (`physics.surface_line`) presses along its line.
- **Where**: at the contact's centre (`hit.centre`), along its normal, into
  every part, so a blow across two panels dents both and their seam stays
  matched. Parts fold as sheet steel by default (`set_folds`).
- **No crash, no dent**: below the yield speed nothing is pressed, so a car
  at rest, a slide along a wall or a slow push leave the mesh alone. Each
  step a contact closes faster, at enter or while it stays, it presses again
  from where the dent is now. The physics is deterministic, and so is this.

Held to numbers (`tests/test_crumple.ae`, a 1000 kg box 2 m long at
500 kN): driven into a wall at 10, 20 and 30 m/s it crushes 0.0995, 0.411
and 0.930 m against `m (v² - v0²) / 2F`'s 0.096, 0.396 and 0.896, the
energy spent within 4% of the crash's past the yield, and stops against
the wall. At the yield speed, and resting on the ground two seconds,
nothing moves. A pole presses SHARP and narrow, reaching 324 vertices, a
wall FLAT and broad, 629, for the same crash's energy. The game hears each
press at the middle of the box's front. Two equal boxes met head on dent
equally, each as deep as its force says. The same crash twice is the same
mesh to the bit. At 40 m/s on 150 kN for 0.6 m, then 1.5 MN behind it,
the box crushes 1.09 m against the curve's 1.07 (E / F alone says 5.3 m,
past the box's own length). A crash's press, from the contact to the dent with the
state built, takes 0.2 to 0.7 ms on 1734 vertices (M1 Pro), an event's
time: the normals around it read the moved corners from the mesh, where
the press has put them, rather than working out each one's folds again
for every face around it; `press_ns(c)` reads what a crumple's presses
took, the listeners left out. Contact dents
without crashes cost nothing. `tools/crumple_showcase.ae` draws a pole
crash, a wall crash and a head-on one on Vulkan.

### A body's colliders given to another object

What comes off a body takes its colliders with it, as they are (#2215):

```aether
flap = engine.object(e, "Flap", flap_model)     // no body yet, its place where it is drawn
rb = physics.colliders_to(wing, ids, 3, flap)   // ShapeId[3], colliders of the wing's
```

Removed from the one and made again on the other, each would cost a hull
baked, a place in the broad phase and its contacts found again.

- `flap` gets a moving body with the wing's frame, in the wing's aggregate, and
  the colliders keep their ids, hulls, surfaces, hit events and contacts with
  other bodies. The object stays where it is drawn. Its body's frame is the
  wing's from then on, and every call that takes or gives the object's place, a
  point of it, or its mass data goes by the object's own frame. Only
  `dynamics` asked of `rigidbody_body(rb)` sees the body's: use
  `rigidbody_position`, `rigidbody_rotation`, `rigidbody_world_point`.
- It goes as fast as the wing did at the part's centre of mass, and turns with
  it.
- **Mass**: by default each body weighs what its colliders do; of a body whose
  mass the game set, the part's mass, centre and inertia are taken away. With
  `weigh` false neither is asked: the old body keeps what it had, and the game
  gives the new one its own (`rigidbody_set_mass_data`).
- **Collision with the body it left**: a part deep in it is kept from colliding
  with it until it is clear, and one beside it collides at once. It leaves the
  aggregate a step later or once it is clear, at most 64 colliders a step for
  all parts together. With `hangs` true it stays in the aggregate, set apart if
  it is deep, until `physics.leave_when_clear(part, from, set_apart)`.
- **Layer**: the one the object was given before the call
  (`physics.set_layer`), else the old body's, whose contacts it keeps.
- **Who listens** is told as if they had been removed and made anew: what
  touched the wing by them, that it left; what touches the flap, that it
  entered, at the end of the next step.
- **All or nothing**: null, with nothing changed, where one is not a collider of
  the first object or is given twice, the second has a body, or the first never
  moves.

`physics.collider_refit(o, id, hull, density)` gives one collider another hull,
its id kept.

### Parts that break off

A part held at points comes off as it is struck (`ae3d.breakoff`, #1259): a
bumper hanging by one corner and then dropping to the road, a mirror
knocked off, a door that swings open after a side hit and stays on its
hinges.

```aether
b = breakoff.attach(car)                        // the car has a rigidbody and a crumple
bumper = breakoff.part(b, bumper_object, 9.0)   // its model a child of the car's; 9 kg
breakoff.mount(bumper, core.vec3(-0.1, 0.0, -0.8), 100000.0)   // a bolt, in the bumper's own
breakoff.mount(bumper, core.vec3(-0.1, 0.0, 0.8), 100000.0)    // space, giving at 100 kN
breakoff.on_break(b, broke, game)               // each mount that lets go, the mass the car lost
breakoff.set_debris(b, 32, 60.0)                // at most 32 loose parts, none at rest past 60 m
breakoff.set_debris_triangles(b, 12000)         // negative restores unlimited geometry
// Query breakoff.debris_triangles(b) and breakoff.debris_sleeping(b) after a step.
```

A pre-cut panel can also break along authored seams. Keep the mount
returned by `breakoff.mount`. Pass its crack area in square metres and
the material's fracture energy in joules per square metre. Count the
area once. For a brittle seam the full cost must be available in one
strike. These sample inputs spend 10 J and leave 5 J for the next seam.

```aether
left = breakoff.fracture(seam, 0.125, 80.0, 15.0)
left = breakoff.fracture(next_seam, 0.125, 160.0, left)
```

Use a separate fracture budget after subtracting any energy already
spent on crush or motion. The call returns unused joules. Calling it
again on a pending or broken seam spends nothing. Release runs at the
next physics step and follows the ordinary mount lifecycle below.
The caller supplies the meshes and the order in which seams are loaded.

- **Rigid**: the part's hull (from its mesh) is a collider of the body at
  the part's place, its mass the body's, and it dents with the body. A
  body whose mass was set by hand (`physics.rigidbody_set_mass_data`, as
  `car.attach` sets a car's) keeps it: the part adds its own mass, centre
  and inertia (by the parallel axis) and takes exactly those with it when
  it hangs, so a 505 kg car with a 12 kg wing weighs 517 kg, not what its
  colliders' densities give (#1331). Any collider added to or removed from
  such a body does the same.
- **Its pieces** (#1549): a part whose mesh is not convex, a rear wing
  with its two endplates, collides as the hull of its whole mesh unless
  it is given its convex pieces: `breakoff.pieces(p, hulls, count)`
  takes a list of `*HullData` in the model's own frame (before its
  scale), as a UE5 mesh's UCX hulls or a Unity mesh's compound colliders
  are authored, and copies them. They are the part's colliders rigid,
  hanging and free, its mass shared over them by their volumes;
  `piece_count(p)` says how many (0 for its mesh's hull). The endplates
  as one hull of their mesh: a ray down between them meets it 15 cm over
  the body; as their two pieces, it meets the body.
- **What loosens a mount**: a crush whose point is on the part pushes at
  the body's crush force through the part's mounts still holding, each a
  share by how near it is, `1 / (d + 1 cm)`, as the bolt beside a blow
  takes most of it. A mount whose share is past what it has left lets go;
  one that holds is loosened by half its share, so blows add up.
- **Its own weight** (#1404): a contact on the body closing past the
  crumple's yield changes the body's velocity at the part's centre, and
  its mounts must give the part's mass times that over the step to keep it
  with the body, shared by nearness as a blow's push is. While the body's
  crush structure still crushes at the contact the push is no more than
  its force there: the body slows over its crush. A pull held through a
  crush's steps breaks a mount past what it has left and loosens nothing,
  and a body at rest loads nothing. So an engine, a gearbox, a battery is
  torn loose when its body is stopped under it hard enough:
  `tests/test_breakoff.ae`'s 150 kg engine on four 40 kN mounts, the car
  into a wall with 0.6 m of crush at 400 kN then rigid, lets go at 200
  km/h and holds at 40.
- **A stiff joint** (#1404): `breakoff.bolt(p, local, axis, pull, shear)` is
  a bolt with its axis (from what holds the part into the part) and its two
  strengths, in newtons: along it and across it. The bolts of a part are one
  group. A contact loads them by what keeps the part going as the body goes:
  its mass, its turning and that of everything mounted on it, less the
  contact's own push where the contact is on the part itself. The group takes
  the force evenly and its moment by each bolt's arm. So a long part whose body
  is stopped side on is broken off by bending: the bolts on one side are
  pulled, those on the other pressed, and pressed they take nothing. Pull and
  shear go together by an ellipse. A bolt past what it takes lets go and the
  rest are asked again, so a joint tears open from one side and two bolts
  left are a hinge. `mount_used(p, i)` is the most a bolt has been asked for,
  1 at its strength.

  ```aether
  axis = core.vec3(-1.0, 0.0, 0.0)                    // from the tub back into the engine
  breakoff.bolt(motor, core.vec3(0.3, 0.15, 0.15), axis, 90000.0, 60000.0)
  ```

  Use `mount` for a panel or a wing on clips, whose bolt beside a blow takes
  the most of it, and `bolt` for an engine, a gearbox, a boom, a mast.
- **What pushes a part without touching it** (#1404): `push_on(b, part, force,
  at)`, told every step it lasts, is a force on the body by no contact of its
  colliders, and the part it came in by: a thruster on a boom, a sail on a
  mast. The part's bolts hold it against the rest of the body. For a contact
  that comes in through something else, `on_hit_through` asks how much of it
  a part's bolts take.
- **A car's wheels on a part** (#1404): `car.wheel_on_part(c, k, part)` says
  that corner `k` is bolted to `part`, as a rear suspension is to a gearbox.
  The part's bolts then hold what the road pushes that wheel with, and what a
  wall does, up to what the corner's own links take. When the part leaves, the
  wheel leaves with it, turning on its axle on it, until a pull past
  `car.set_wheel_strength` takes it off that too. `car.wheel_hangs(c, k)` says
  whether it is still there.

  ```aether
  car.wheel_on_part(c, 2, gearbox)
  car.wheel_on_part(c, 3, gearbox)
  ```
- **Parts on parts** (#1404): `part_on(b, o, mass, holder)` mounts a part
  on another (its model a child of the holder's): a rear wing on the
  gearbox, a gearbox on the engine. Rigid with the body while its holder
  is; when the holder hangs it goes with it, a rigid part of the holder's
  own body (a breakoff of the holder's, heard by the same listeners), so
  the car loses both masses and the holder's body weighs both, and a blow
  on the wing later tears it off the flying gearbox. The holder's mounts
  hold the mass of all that is mounted on it.
- **One box in the broad phase** (#1532): the body is put in an aephysics
  aggregate (PhysX's `PxAggregate`) as it attaches, with its hanging parts'
  bodies. The broad phase tests the box round all their shapes against the
  world, and their shapes one by one only where two boxes overlap. Before,
  every rigid part's collider was a proxy of its own, and in Paddock's
  24-car race the broad phase's pairs were 31% of the physics step. They
  still collide with each other (a door against its frame). A part let go
  free leaves the box, to strike its own car as anything else. A world
  steps bit for bit the same with aggregates or without. Any assembly can
  use them: `physics.aggregate_new(p, self_collision)`, `aggregate_add`,
  `aggregate_remove`, `aggregate_of`, `aggregate_free`.
- **Hanging**: once a mount lets go, the part is a body of its own, as the
  body's material at its place was moving, held at each mount still holding
  by a ball joint: one and it dangles, two and it swings about the line
  through them (a hinge), three or more and it is held stiff, askew. A blow
  on it loads its mounts as one on the body did, and a joint the solver
  pulls past what its mount has left lets go (dragged, yanked). The part
  and the body collide, a door swinging back against its frame, unless
  the part's hull was authored deep into the body's: then the two keep
  apart until it is clear (`physics.shape_overlaps_body`).
- **Its colliders go with it** (#2215): the same ones, by the same ids, taken
  over from the body (`physics.colliders_to`) with those of every part mounted
  on it, so no hull is made in the step parts break in
  (`breakoff.hulls_made()` counts them). A part that was dented on the body has
  its hull made anew from its mesh in a later step, one part a step in the
  whole world. Until then it collides as it did on the body.
- **Free**: when the last mount lets go, a body in the world with its own
  hull, its dents in it, and its own crumple. It leaves the body's aggregate
  and meets the body as soon as its colliders are clear of the body's.
- **What the game hears**: each mount that lets go, with the part, where
  the mount was, how many still hold, and the mass the body lost (the
  part's, when it first hangs; the body's mass drops by it). A wing's
  downforce or a bumper's crush structure lost is the game's to take off.
- **The physics underneath**: `physics.ball_joint(a, b, at, force, data)`
  holds two bodies at a world point, turning freely about it, reported by
  `physics.broken_joints` / `broken_joint(p, i)` (its `data`) after a step
  that pulled it past `force`; `joint_free` lets it go.
  `physics.hull_of_mesh_placed` is a mesh's hull in another body's frame,
  and `hull_volume` what a density times it weighs.
- **Debris**: past the count the oldest free part is removed, and one at
  rest further than the distance from the body is.
- **When**: every change to the world (a collider off the body, a body and
  its joints made, a joint gone) is made at the start of the next step,
  from what the last step's crushes and joints asked, so nothing changes
  under contacts being told.

Held to numbers (`tests/test_breakoff.ae`, a 1200 kg car 4 m long at
400 kN, struck by a 300 kg block): a bumper on four 100 kN bolts struck at
a corner at 9 m/s loses that corner's bolt and hangs from the other three,
the car 10 kg lighter and the game told; struck at the other end at 12 m/s
it drops and comes to rest on the road. A door on two hinges and a 30 kN
latch, struck at its rear edge, loses the latch; the car struck again
behind it spins away and leaves the door swinging open 23 degrees on its
hinges, never through the body, and it stays on. A part with no mounts never comes off.
A wing's two endplates given as its pieces collide as them: the car's
mass is the same, and struck off, the part is a body of its own as its
two pieces. The same
run twice leaves the bumper to the bit where it lay. The step a bumper
lets go in takes about 65 us, its hull of 294 vertices made and jointed.
`tools/breakoff_showcase.ae` draws a car with its bumper hanging and its
door swung open, and one whose bumper lies on the road, on Vulkan.

Damage that changes how the car drives (#1260) comes next.

## Solids that give

![A tyre wall after a 600 kg body struck it at 30 m/s: the two units it hit keep the dent, the others are untouched](images/softbody.png)

`ae3d.softbody` stands solids that crush and spring back: tyre walls, foam
blocks, cushions. A set is one kind of solid, stood as often as wanted.

```aether
def = softbody.def()
def.nx = 7 ; def.ny = 2 ; def.nz = 2 ; def.edge = 0.525
def.corner = core.vec3(0.0 - 1.8375, 0.01, 0.0 - 0.525)
def.gives = 6.0e4                                // Pa: past it, it stays crushed
def.held = core.vec3(0.0, 0.0, 1.0)              // its back is fastened to the rail
walls = softbody.new(physics.of(e), &def)
softbody.part(walls, tyres)                      // a model for each material
softbody.part(walls, belt)
unit = softbody.stand(walls, place, facing)
softbody.reset_all(walls)                        // a new race: every wall whole again
```

- **Meshes.** A part's vertices are in metres, in the unit's frame. They are
  bound to the cells once for the whole set. A flat face needs enough vertices
  to bend: a square for every quarter of a cell or so.
- **Drawing.** Units with no dent to see are instances of one model a part. A
  unit whose dent is a pixel or more on the screen gets models of its own, at
  most `def.shown` units (16), the largest dents on the screen first. Its
  shadow and the traced scene use the dented mesh.
- **Cost.** 200 units of 7 x 2 x 2 cells, stepped at 60 Hz with 8 sub-steps:
  about 0.03 ms a step with all asleep, 0.3 to 0.5 ms on average over the
  second after one is struck, and up to 1 ms in a single step. While they
  settle after being stood a step takes 7 to 12 ms: stand them as the scene
  loads, or with `def.asleep`, which stands each as it is, at rest, until
  something comes near. These are headless runs on one Windows PC; sending a dented mesh to
  the GPU is not in them.
- **Contacts.** A body a unit pushes hears `on_collision_enter`, `stay` and
  `exit`, as from a collider. `Collision.other` is the unit's object
  (`softbody.unit_of(set, other)`), and `Collision.held` is the force it pushes
  with, in newtons; a rigid contact has 0 there. `ae3d.crumple`, `ae3d.breakoff`
  and a car's wheel links weigh that force against their strength, so a crush
  zone stronger than the push is not crushed at any speed. The unit's object is
  in no scene; a component on it hears the unit's side. `ae3d.worldsound` plays
  nothing for a soft contact: play the sound from `on_collision_enter`.
- **Against each other.** With `def.meets` a unit pushes the ones beside it and
  carries the ones on top, of its own set and of any other set that has it too.
  They lie skin on skin, so stand them flush. Leave it off for units that never
  touch: awake, a row that all touch costs about twice as much. Without it they
  pass through each other.
- **Several sets.** Sets of one `def.rate` on one physics are solved together,
  so a body between a tyre wall and a foam block is stopped by both. Sets of
  different rates are solved apart: they do not meet, and a body that touches
  both is stopped by each as if alone. `step_ns` is the time of the shared solve.
- **Folded onto itself.** `def.meets_itself` is for one with a slot or arms. A
  plain block does not need it.
- **Held against a wall.** The held side may stand flush to a static face, a few
  millimetres off it or inside it.
- **A car's wheels.** A soft solid meets the car's colliders. For an open
  wheel to strike it too, call `car.set_soft_wheels(c, true)`: each wheel gets a
  cylinder that only soft solids meet. The car's mass and its ride on the road
  stay the same. The cylinders do not steer or move with the suspension.

`tools/softbody_showcase.ae` draws the wall above.

## Cloth

`ae3d.fabric` makes cloth of a model: flags, banners, awnings, covers, a cape on
a figure. It is aephysics' cloth, stepped with the world and drawn by the engine.
`examples/cloth.ae` hangs out washing in a gusting wind, with a flag, a sack
thrown over crates and balls to throw through it all.

```aether
cut = fabric.sheet(1.5, 0.9, 0.05, 0.0)                              // 1.5 by 0.9 m in 5 cm cells; or any model
d = fabric.def()
flag = fabric.new(physics.of(e), cut, &d)                            // where the model stands is the cloth at rest
fabric.hold_edge(flag, core.vec3(0.0 - 1.0, 0.0, 0.0), 0.02, null)   // the edge by its pole
engine.set_wind(e, 1.0, 0.0, 6.0, 0.5)
```

- **The mesh.** Its triangles are the cloth's, so give it cells of 5 to 10 cm.
  Vertices in one place are one point: a texture's seam does not come apart, and
  a face modelled front and back is one sheet, each side lit as its own.
- **Holding it.** `hold(f, vertex, o)`, `hold_near(f, at, reach, o)`,
  `hold_edge(f, way, reach, o)`, and `hold_by(f, weights, least, o)` for a mask
  painted on the mesh. With no object a point stays where it is. With an object it
  goes where that goes: a `Rigidbody` or a figure's bone (`physics.ragdoll_bone`)
  bears what the cloth pulls with, and `set_strength(f, newtons)` lets it tear off.
  Let go of an object with no body before it is freed.
- **The wind.** The engine's, with the gust that passes where the cloth hangs:
  `core.wind_at(x, z)` is the field the trees and the grass sway by. `def.wind` is
  the share of it a cloth feels, 0 for one indoors, and `set_air(f, velocity)`
  adds air of its own, a fan or the wash of what passes.
- **What it meets.** Every shape in the world, and it pushes bodies that move.
  `def.meets` has fabrics lie on each other and `def.apart` one on itself; both
  cost several times as much. It passes through soft solids (`ae3d.softbody`) and
  tells no `on_collision_enter`.
- **Cost.** Asleep, next to nothing. In a wind a cloth never sleeps. Those within
  8 m of each other are stepped together over the engine's workers. `step_ns(f)`
  is what the last step took, and `tests/test_fabric.ae` prints it for 16 flags.
- **Drawing.** Its shadows and its place in the traced scene are the cloth's. The
  motion vectors are not yet: what moves its vertices is not seen by the temporal
  passes (#2007).
- **Saving it.** `fabric.solid(f)` is aephysics' cloth: `cloth.save_state` beside
  the world's snapshot.

## Sand and water

`ae3d.granular` puts sand, gravel and water in the physics world: aephysics'
grains and liquids, stepped with it. They push the scene's bodies and are
pushed by them.

![Sand pours into a heap in a timber pit](images/sand.gif)

```aether
import ae3d.granular

sand = granular.sand(e, 0.022, 20000)             // radius in metres, the most there can be
granular.fill(sand, low, high)                    // a box of them, at rest
granular.add(sand, at, velocity)                  // or one at a time
granular.surface(sand, low, core.vec3(high.x, top, high.z))

water = granular.water(e, 0.05, 6000)             // drops 0.1 m apart
granular.fill(water, low, high)
granular.surface(water, low, core.vec3(high.x, top, high.z))
```

- **Without `surface`** each grain is drawn as a chip of stone: gravel, shingle.
- **With it** they are drawn as what they stand for. Water is a closed mesh
  about its drops (`aephysics.surface`), so a wave that curls over keeps its
  hollow and a drop alone is a small ball. Fine sand is a sheet, and what flies
  clear of it is drawn as a puff of 40 small grains.
- `surface_height(g, x, z)` is how high it stands there, for sounds or feet.
- `airborne(g)` is how many are in the air, for a splash's sound.
- They are drawn between the last two steps, as bodies are:
  `drawn_place(g, id)` is where one is drawn, `place(g, id)` where the last
  step left it.
- `liquid(e, radius, most, density, viscosity, tension)` is a liquid of your
  own. `tension` pulls its surface together: a blob in the air goes round and
  stays in one piece, and what it touches it holds on to. It shows by the size
  of the drops: 200 N/m for drops 10 cm apart round what is under 14 cm. Up to
  `4 * density * gravity * d * d`, with `d` how far apart they lie, a pool still
  comes to rest.
- `gravel(e, radius, most, density)` is grains of a weight of your own, and
  `soak(water, gravel)` puts them in a liquid: stones sink and the water rises by
  what they take up, pumice (some 600 kg/m3) comes up and floats. One bed to a
  liquid, grains up to 3.7 drops wide; a wider one is a body. `soak(water, null)`
  parts them. 1,000 grains in 10,000 drops cost a quarter more than the drops
  alone, 10,000 some three and a half times as much (aephysics' own times).

  ```aether
  stones = granular.gravel(e, 0.04, 2000, 2600.0)
  granular.fill(stones, over, higher)
  granular.soak(water, stones)
  ```
- `drops_below(g, y)` takes out what falls under `y`. `substeps(g, n)` makes a
  deep heap stiffer. `awake(g)` is how many still move.
- A body in water should be five drops wide or more: a smaller one may rest on
  a layer of drops over the floor.

Under a surface the grains only carry what is drawn, so take them as large as
the bodies and furrows allow: 20,000 of 22 mm hold what 30,000 of 19 mm do, for
two thirds of the step. A bed at rest costs neither a step nor a surface. The
sand scene takes 8.8 ms a frame while it pours, 6.1 of them in the physics
(RTX 4070 Ti, 1280x800, traced light). The dam break's 4,800 drops take 8.2 ms,
2.6 of them making the mesh on an i7-13700K's workers.

`examples/sand.ae` pours a heap and ploughs it; `examples/dam_break.ae` lets a
tank of water go onto crates and a stone. `tests/test_granular.ae` checks that
sand holds a slope and water does not, that an iron block digs in, that a crate
of half water's density floats half under, and that a run repeats to the bit.

## Characters

`physics.character_controller(object, radius, height)` gives a game object a
player's body (#420). It's a capsule that walks the world rather than a rigid
body that tumbles through it, and the object's position is its feet.
`character_move(controller, walk, jump, delta)` takes the horizontal velocity
asked for and a vertical speed to jump at (only from the ground). Gravity
comes from the world. `character_carry(controller, velocity, delta)` is the
move of a character its animation holds off the ground
([motion warping](motion/animator.md#motion-warping)): the whole velocity, up
and down too, with no gravity. The world still pushes back. Its last argument,
`landed`, says it is the last such move, what holds the body having come to
where it was taken: no speed up or down is left of it. Until its first move of
either kind the world stands a character where it is, under gravity;
`character_drive(controller)` says that something moves it from now on, for one
put in the air before that first move (a peer's copy of a figure mid-vault).

What a character carries is met by the world too:
`character_set_load(controller, a, b, radius)` gives the controller a second
capsule from `a` to `b`, in the object's own axes from the feet, so it turns as
the figure does. A walker with a box before the chest stops with the box at the
wall, a turn beside one moves it off as far as the box needs, and
`character_reach` says how far it can go with it. The other solid characters
(`character_set_solid`) meet it as they do the figure itself, with their own
capsules and with what they carry, where the two are level with each other: a
box over a child's head passes. Where there is no room for
both, the figure's own capsule stays out of the walls and the box is left in
them, for [`ae3d.beside`](motion/ikrig.md) to draw in. A radius of 0 puts it
down. The thing's own collider is let through with `character_pass_object`.
`tests/test_carried_load.ae` walks a box at a wall, turns one beside a wall and
takes one through a door, and walks and turns it at people.

The mover is Box3D's, driven the way its documentation lays out (`reference/box3d/docs/character.md` in aephysics):
- cast the capsule along what is left of the move and move as far as the world allows;
- gather the planes it then touches and solve them for no move at all, only out of any overlap;
- clip what is left of the move, and the velocity, against those planes, so a wall is slid along.

The first version solved the whole move against the planes before casting. The solver's slop then took the capsule a few millimetres into a wall each step, and through a half-metre step in a second.

The capsule rides a step height (0.35 m) above the feet, so a kerb or a stair lower than that passes under it. A ray from there down finds the ground, and walkable ground (flatter than the slope limit, 45°) puts the feet on it. To a character on the ground, a plane too steep to walk on is a wall. Its normal is laid flat, keeping the separation it measures, so the round bottom of the capsule against a step's edge doesn't lift it over. In the air a steep slope is what it is, and is slid down. The snap down onto the ground is a cast of the capsule, not a jump: a ray can find a floor the capsule can't reach, like the pavement at the foot of a gap narrower than the capsule between two buildings, and snapping to it put the capsule 72 mm into their walls. Now the capsule is cast down the drop first and stops where it touches. Up is the same: a step is only stepped onto where the capsule's head fits (a step under an awning put it 250 mm into the awning). Where it doesn't fit, the step is a wall: the move is undone and the character stands where it stood. Left in the air there, it fell until its capsule rested on the step and walked over it with its feet inside it. On the ground a plane pushing the capsule down is laid flat too, since the ground holds the feet: a stair's underside over the head, or a shoulder of the walker beside it, pushed the feet into the floor, and the character fell through. After every move the capsule is solved out of whatever it ends in, since a ray under its middle found the lower of two floors a centimetre apart and left the capsule 10 mm into the upper.

`tests/test_character.ae` holds it to numbers:
- 3.00 m walked in a second at 3 m/s;
- up a 0.3 m step, feet at 0.30 m;
- stopped by a 0.5 m step at 2.745 m (the face at 3 m, less the radius);
- no drift in 2.75 s on a 40° ramp, and 4.6 m slid down a 50° one;
- a 5 m/s jump rising 1.29 m against v²/2g = 1.27 (within 2%);
- no character more than 5 mm into the world at the end, the solver's slop.

`AE3D_ON_FOOT=3 street_drive` wanders: 10,000 random moves through the street, strolling to running, turning every half second, jumping now and then, into the kerbs, steps, buildings and props. After every move it measures how deep the capsule is into the street itself (`character_overlap_world`: the static geometry, not a figure that walks into it or a crate it leans on) and whether it fell through. The last run: deepest 5 mm (the slop), 865 moves between 1 and 5 mm, none past 6 mm, no falls. `ci.sh` runs it and fails on any move past 6 mm or any fall (#420).

`street_drive` uses it. Press E by the car, stopped, to get out, and walk the street first-person: W/S and A/D where you look, the mouse to look, shift to run, space to jump. Press E by the car to get back in. `AE3D_ON_FOOT=1` starts on foot, and `AE3D_ON_FOOT=2` walks on its own for a run without a keyboard: 4.8 m in three seconds at a walk, on the road. A dynamic body the character walks into is pushed with a person's force (`push_force`, 400 N). The push is capped at what brings the body up to the character's pace, so a person leans on a crate at a walk rather than throwing it: a 20 kg crate slides ahead with its near face at the character's front. What 400 N can't move against its friction, such as an 800 kg crate, stops the character at its face like a wall.

**In the scene file.** A model's physics record with body `"character"` (the editor's Character kind) is a character: `apply_spec` makes it from the mesh -- a capsule as wide as the mesh's widest half and as tall as it -- with the object's origin `lift` above the feet, the mesh's lowest point, so a model centred on its origin stands with its bottom on the ground. `spec_of` and the scene's attachments write it back the same way. The world keeps a list of its characters; one that nothing has moved yet (no `character_move` from a script) is stood each fixed step, under gravity and on the ground. `character_of(object)` finds an object's character. `tests/test_character.ae`: a 1.8 m box centred on its origin, dropped from 2 m with a character record, stands with its middle at 0.90 m.

**Other figures' ragdolls.** `character_pass_ragdolls(controller, on)` lets a capsule pass every ragdoll's bodies, its figure meeting them by its own bodies alone, as Unreal's Ragdoll collision profile ignores the Pawn channel. A figure getting up has it on (ae3d.character): its capsule stands up from the ground under its pelvis while its body still lies there, and a limp body lying against it was inside the capsule as it rose, pushed out and carried along with the figure's kinematic hips and legs at up to 38 m/s (#1086). `ragdoll_pass_along(r, way)` does the same for a ragdoll's own bodies along one level way only, as Box3D's one-way platform passes a body going up and holds it coming down (its pre-solve callback): a get-up laid off a body lying against it ([physical.md](motion/physical.md#get-ups)) passes that body where it would push it along the lay and meets it as before across or against it. `character_ground_at(controller, feet)` is the ground the capsule's own move would find under a point: a get-up is laid on it, not at the height its body was struck at (#1075).

**One object let through.** `character_pass_object(controller, object, on)` has one character go through one object's body, all its colliders: neither met nor pushed nor stood on, until told off. Every other character meets it as before. It is for a move whose animation knows the object is there and the capsule cannot clear, a post as wide as the shoulders and as tall as the figure: [a warped take over a wall](motion/animator.md#over-an-obstacle) turns it on and off by itself. Told off while the capsule is in the object, the next move puts it out by the nearest way. An object that is one mesh with its ground is let through ground and all. A character lets through 32 at most.

**Its own ragdoll.** A character walks through the bodies of its own figure's ragdoll: `motion.on_figure` tells the ragdoll which object it stands for (`ragdoll_set_object`), and a character on that object ignores those bodies, whichever was made first. `character_ignore(controller, ragdoll)` pairs a character with a ragdoll made some other way. Unpaired, the capsule was pushed out of its own figure's bodies: the box man on its Walk, its bodies following the clip, was carried 6 m backwards in 2 s against its input (#851). `tests/test_character_bodies.ae` walks it 2 s: 1.58 m ahead, the capsule made before or after the ragdoll.

## The ground under a point

A foot, a get-up and a meter all ask what a point stands on. The static world answers, by rays that only read it, so they may run from the job pool's threads ([performance.md](motion/performance.md#the-job-pool)):
- `ray_static_ground(p, origin, direction, reach, least_up)`: the first static surface along a ray that faces up at least `least_up` (a cosine); steeper ones are passed.
- `ground_below(p, at, look_up, look_down, least_up)`: the ground under `at` as a foot reads it, looked for from `look_up` over it, or from just under the underside of whatever is over it nearer than that, down to `look_down` under it. A foot under something stands on what is under it: read from over it, a heel 6 cm under a bench's edge took the bench's top for its ground and the figure stood on the bench, 45 cm up. A planted foot whose edge goes from under it is let down onto the lower ground on a spring; onto higher ground it stands at once, so it is never drawn inside a kerb on its way up (#1815).
  A foot held on the ground reads it where the foot is drawn, not where its
  take has it (`ikrig.feet_solve`): over a kerb's edge the two differ by
  centimetres, enough to put a heel's hold over the road.
- `physics.set_static_query_cache(p, true)` shares a snapshot of the static
  tree across ground, ceiling, penetration and static ray queries in a
  world. Use it for crowds that cast many probes around moving bodies.
  It starts off. Enable it on the world thread after adding the level.
  That thread builds the snapshot and refreshes it after a physics step
  if the static version has changed. Between a geometry edit and the next
  step, rays use the live world. Calling the setter again with `true`
  refreshes the snapshot immediately. Join query workers before changing
  geometry, stepping the world or calling the setter. Dynamic and mixed queries
  still use the world. This uses extra memory for the tree, shape slots,
  materials and hulls, so measure rebuilds before enabling it in levels
  that stream geometry frequently. As with the live world, keep the mesh
  and height field storage alive. Passing `false` releases the snapshot,
  as does freeing the physics world.
- `ledge_ahead(controller, way, reach, high, deep, least)`: what stands in a character's way that is too high to step onto and no higher than `high`. A `Ledge` has the near edge, the level way over it (square to its side, however it is come at), its height over the ground before it, its depth and far edge where it ends within `deep`, the ground a capsule's radius past that, and the object it is of. The world is read a column every `least` metres along the one line, so a top at least that deep is met wherever it stands, and each edge is then halved to 1 mm. What hangs over the head, or lower but too high to go over, is passed under. `room` is the air over the top, a box the body's width that reaches a capsule's radius before and past it, up to the character's height; `left` and `right` are how far the top goes on to each side, up to `deep` or the body's own half width (#2019). A drop before it, a top too steep to stand on or a ceiling in the way is no ledge; what moves is not seen. Two casts a column on open ground: 80 for 4 m at 0.1 m, so look when asked to, not every step. Which take goes over it is [the animator's to choose](motion/animator.md#which-take-for-the-ledge-ahead).
- `ground_below_near(p, at, ..., near)`: the same as `ground_below`, with the static shapes about the point gathered once (`static_near_gather`), a ray where no shape's bounds come not cast, and the others cast on the shapes gathered, not down the world's trees: the same answer to the bit. A mesh or a height field is not asked for what it cannot answer (whether the point is inside it, or, with no triangle there facing down, what is over it).
- `static_near_about(p, near, lower, upper, spare)` (#2136): `static_near_gather` for a box that goes little way between asks (a figure's), gathered `spare` metres wider and kept while the box lies in it and nothing static has been made, moved or taken away (`static_version`). What moves (a lift, a crate) is not static ground and changes nothing. `near.rays` and `near.casts` count what the reads given it cast: rays through the world, and rays on one gathered shape. `ikrig.feet_ground_cost` gives a figure's.
- `ground_below_from(p, at, from, ..., near)` (#1083): for a point that came from height `from` (the ground its foot stood on last). A point inside a solid hanging over a gap, come from the solid's underside's height or over it, was pressed in from over it and stands on the solid however deep it is; come from under that height, it is read as `ground_below_near` reads it (nearer the underside, from under it; nearer the top, through its side). Read so whatever it came from, a toe pressed more than halfway into the plaza ramp's 0.1 m slab took the floor under the ramp for its ground and stood 37 to 51 mm inside the ramp.
- `static_depth(p, point, reach)`: how far a point is inside a solid, the shortest way out.

`tests/test_feet_slab.ae` (9 checks, 2026-11-30, `83958b0e`): a point 6 cm into a level 0.1 m slab 8 cm over the floor stands on the slab's top (0.18 m) come from its top or over it, and on the floor (0 m) come from under it, as does one 1 cm into its underside; walkers up the plaza's ramp onto its stretch over the gap at 0.52 and 2.58 m/s put no sole more than 0.0009 mm into it, the fastest joint 32.27 and 22.48 rad/s against 32.27 and 22.47 up the same ramp with no gap under it. `tests/test_ground_queries.ae` (10 checks, the same day) holds the rest on a kerb, a tilted plate, a ramp, a block, a bench and a step: down onto a plate tilted 60 degrees over a 5 cm kerb the ground is the kerb's top (0.05 m, the plate's slope passed); under a bench's edge it is the floor (0 m) where a ray from 0.6 m over it reads the bench's top (0.45 m); 15 cm into a 0.2 m step it is the step's top; a point 4 cm under a block's top is 40 mm inside it and one 5 mm into its side 5 mm.

## The physics asset

A person's ragdoll is aephysics' twelve-body human fitted to the rig, with fitted feet on a world that gives its ragdolls ankles. The physics asset (#858) adds the head, the clavicles, the hands and the second spine body where the rig has the bones, de Leva's segment masses, capsules fitted to the flesh, and drives scaled to the mass each body carries. It is off by default (`physics_set_asset_bones(p, bones, twist)`, or `AE3D_ASSET_BONES=1`); every loop over a ragdoll's bones asks `ragdoll_has_bone`. What it adds, its ranges and what holds it are in [docs/motion/physical.md](motion/physical.md#the-physics-asset).

## Repeated rigid fragments

Use `ae3d.debris` for many pieces with one shape and one material. Use
`ae3d.breakoff` for unique parts that deform or hang from mounts.
The pool reserves box colliders and one instance stream. Its capacity
is the smaller of the piece limit and the number of full meshes the
triangle budget can hold. Each additional emission recycles the oldest
slot. The cost is the full indexed mesh per piece before culling.

```ae
// After physics.attach(e), with ae3d.debris, ae3d.loader and aephysics.math imported.
block = loader.cube(0.2)
pool = debris.pool(e, block, core.vec3(0.1, 0.1, 0.1), 100.0, 256, 3072)
if pool == null {
    core.model_free(block)
    return
}
debris.emit(pool, core.vec3(0.0, 2.0, 0.0), math.quat_identity(),
            core.vec3(2.0, 1.0, 0.0), core.vec3(0.0, 0.0, 3.0))
// In the frame update after stepping physics
debris.sync(pool)
// At shutdown before releasing the world
debris.pool_free(pool)
```

Supply a fresh, centred mesh with its dimensions baked in. The pool takes
ownership on success. Keep its bodies and mesh alive until `pool_free`.
Emit outside solver callbacks. Call `sync` each frame to capture the last
pose as bodies settle. Sleeping bodies remain collidable and can wake.
`count`, `capacity` and `triangles` report the active budget. `sleeping`
and `writes` report sleeping pieces and transforms written at the last sync.

For permanent clutter, call `debris.consolidate(pool, 32)` after `sync`.
It visits up to 32 slots in turn and returns how many sleeping pieces
became static. Pieces resting against other dynamic or kinematic bodies
stay in the solver so a change to one cannot wake a sleeping pile.
Neighbouring slots share a static body in groups of 32.
The last pose stays in the same instanced draw. A consolidated piece
blocks collisions and static rays but can no longer wake on impact.
Reusing the slot removes its static shape and reactivates the pooled body.
The dynamic bodies stay allocated, and each group adds one static body
on first use. Use `debris.consolidated(pool)` for the current static count.
Skip consolidation if the player should be able to kick the pieces again.

To measure a full pool without a renderer, build `tests/test_breakoff.ae`
with optimizations and run it with `AE3D_DEBRIS_BENCH=1`. The benchmark
drops 4,000 separate boxes on a plane at 60 Hz. It reports setup and
emission costs, then mean update and sync times per frame in six blocks
of 60 frames. Set `AE3D_DEBRIS_STATIC_SLOTS=32` to include consolidation.
Update time includes sync. The gallery exercises denser
contacts with a smaller piece count.

## The scenes

Run **`examples/physics.ae`** with `AE3D_PHYSICS_SCENE=gallery` for a
cannonball hitting 288 bevelled blocks. The scene prints its triangle
count and final transform writes at exit. Set `AE3D_HOUR` to change the
sun position. Press Space to rebuild the wall and replay the impact.
For automatic replays, set `AE3D_GALLERY_REPEAT` to an interval in seconds
of at least three.

Set `AE3D_PHYSICS_SCENE=ring` for twenty walls of 200 blocks each.
The camera rises above the arena as cannonballs strike opposite walls.
Space and `AE3D_GALLERY_REPEAT` work here too. To compare the same
simulation with all 4,000 blocks at full detail, set `AE3D_GALLERY_LOD=0`.
The default reduces mesh detail for distant blocks while keeping their
physics active.

To try static clutter, set `AE3D_DEBRIS_STATIC_SLOTS=32`. The gallery
starts consolidating sleepers after three seconds and the arena after
seven so the walls can take the first volley. Press Space to recycle both
dynamic and consolidated pieces. The default leaves all pieces dynamic.

Both impact scenes use one emitter with a 128-particle limit. Each projectile
raises dust once at its first hard impact above the floor. The burst uses
the strongest contact in that step. Space resets the emitter and its seed.
Set `AE3D_GALLERY_DUST=0` to disable the effect and projectile hit reporting.

The four reference scenes are
`AE3D_PHYSICS_SCENE=pyramid` (seventy-eight crates
and an iron ball through them), `pile` (spheres, capsules and crates on a
wave of ground), `ragdolls` (eight figures falling onto a torus) and
`cloth` (a grid of spheres on spherical joints with a ball rolled into it).

**`examples/street_drive.ae`** is the street driven. The city block from
the Blender pipeline is loaded three tiles long, its ground, buildings and
kerbs as mesh colliders, its crates, bins and benches as dynamic bodies
with the convex hull of their own mesh (built to the vertex budget a hull
holds: a bevelled crate is 56 corners and more edges than the limit, so
its hull is the tightest 32-vertex one); a car is built from hulls and
driven on wheel joints; thirteen bystanders, people on the animation
pipeline (`ae3d.character`, the models of `resources/people`) with their
bodies in the world, stand on the pavements and in the road or walk the
pavements and turn back at the end of their stretch. They step round each
other, step out a nudge from the car (`character.set_met`), go down awake
from a hit, and get up after three seconds to walk on. The street is
five blocks into a fog whole by 230 m; `AE3D_CAMX/Y/Z` and
`AE3D_AIMX/Y/Z` place the camera by number. The chase camera hangs on a
boom from over the car (`physics.camera_boom`) against the world's
bodies, static or moving, all but the car's own (#1348), so a building or a lamp post between the car and where it wants
to be brings it in front, not through; `AE3D_DIAG=1` says the nearest it
came to them. Left
alone for three seconds the car drives itself up and down the street with
a lane controller and a U-turn on the open tarmac at each end, so the
scene runs unattended and `AE3D_FRAMES=n` gives a fixed run; `AE3D_DIAG=1`
prints the car's state, a ray cast under a wheel and every hit each step.

```
W / S   throttle and reverse      A / D   steer
space   brake                     shift   handbrake turn
```

## Which examples use it

Every example was audited for bodies the physics engine should own.
`physics` and `street_drive` are physics scenes. The others are not, each
for a reason: `spinning_cube`, `models`, `lights`, `backend_switch`,
`blender_pipeline` and `gltf_viewer` show the renderer and the loaders
and have nothing that falls or collides; `caustics`, `smooth_terrain`,
`voxel_world` and `black_hole` are environments with no moving body;
`sand` is a million point instances slumping to an angle of repose, a
particle rule of its own that a rigid body per grain would be a
thousand times the cost of; and the hordes of `zombie_city` and
`gltf_crowd` are the crowd's packed columns, separated and steered by
`ae3d.horde` and `ae3d.nav`, which is what a crowd of that size can be.
A figure that meets a car is a ragdoll, and the street shows that seam.

## What is checked

`tests/test_physics.ae` drives a scene for a fixed number of steps and
checks, among others: a collider without a Rigidbody makes a static body;
the world stepped as often as the fixed step ran; a crate fell onto the
slab, rests on it, followed its body every frame and is asleep at rest; a
kinematic lift rose and its rider rode it; a ball knocked a crate along; a
ragdoll fell; a sprung ragdoll is still standing after four seconds; a
scaled hull rests on its half height; a car drove forward on its wheel
joints and straight; its hits were reported and the figure in its way let
go; the rig that figure wears sits on its pelvis when dressed and still
does after the strike, its head down with the ragdoll's neck; a crate
made from a scene record fell and rests like the one made by hand; the
world written as a scene reads back with a record on every body; and
after `physics_free` the objects are still the scene's, with no
Rigidbody left on them. `tests/test_ragdoll_fit.ae` dresses two rigs of
one size, one straight up the spine and one curved as an MPFB human's
is: every joint lands on its rig bone's head and every bone on the rig's
line (each calf's shin, knee to ankle, not its foot), the bind pose is
the rest, the figure faces its toes, and both stand five seconds
`POWERED` and hold 90 N·s at the chest from behind, in front and the
side. `tests/test_ragdoll_ik_rig.ae` dresses `ik_man.glb`, a box figure
rigged as Blender exports an IK rig and saved off its bind pose: striking
the bind pose makes the palette the identity; dressed in it the figure
faces its toes, the mesh's sole is the ragdoll's lowest point and the
legs fit alike; dressed as saved it keeps that pose to the degree; the IK
feet fall with the shins; and `POWERED` it stands a 40 N·s nudge without
a step, holds 280 N·s from behind and 200 in front. The
physics engine's own suites (`scripts/test.sh` in the submodule) hold each
layer to the reference.

## Where the time goes

The step is stages over the pool: the broad phase, the contact begin, the
constraint solve by graph colour, the finalize, the continuous pass.
`AE3D_PERF=1` reports the fixed updates' time in `update_ms`: the street's
501 bodies at four sub-steps are 0.09 ms of a frame (277 steps over 420
frames, so about 0.13 ms a step) against 1.8 ms of device time for the
picture, on an RTX 4070 Ti with the rays on. At the reference's
benchmarks (`bench/RESULTS.md` in aephysics: pyramids, a joint grid,
ragdolls, the large pile) the parallel layer scales as the reference's
does.
