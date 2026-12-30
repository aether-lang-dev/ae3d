# Crowds and navigation

How the engine carries a horde: a figure's walk baked once into a pose
bank, its instances kept in dense columns rather than objects, the
simulation's passes run over the job pool, the flow field the horde
follows, and the tiers the renderer sorts it into. The draw side -- the
pose bank sampled in the vertex shader, the impostors, the sort on the
device, the indirect draws -- is in [rendering.md](rendering.md); this page
is the simulation.

![Twenty thousand zombies filling the street from end to end, the near ones the full mesh, the far ones pictures](images/zombie-horde.png)

## The entity store

`ae3d.ecs` is the other shape a scene can take. A game object is a heap
block and a vtable of phases, the right shape for a handful of scripted
things and the wrong one for a million: an allocation and a virtual call
per entity per frame, and no two entities' data adjacent. In the ECS an
entity is an integer handle (a slot and a generation, so a handle kept
past its entity's death fails `entity_alive` instead of reading a
stranger's data), and component data lives in dense preallocated columns
a system walks front to back. Nothing is allocated per entity after the
world is built. Twenty-four index bits hold 16.7 million live entities.

## The pose bank

A skinned draw is posed by one bone palette. A crowd cannot be: a thousand
figures at a thousand points in the walk would be a thousand palettes.
`crowd.posebank_bake` samples a clip into a bank of `frames` poses, each a
full palette at one time in the clip; every instance carries a phase and
is posed in the vertex shader from the frame its phase picks. The bank is
fixed at `frames` poses however large the crowd grows, which is what lets
an animated crowd scale the way a static one does. `posebank_travel` and
`posebank_speed` say how far the clip's root moves in a cycle, so a
figure's feet plant: the step each frame is the bank's pace, not a number
chosen to look right. `gltf.bake_bank` strikes any glTF clip into a bank,
so a figure from a public pack is a horde in one call (`examples/gltf_crowd.ae`).

### In the depth prepass

A crowd stands behind itself: most of its people are partly hidden by the next
row. On Vulkan its copies go into the depth prepass with the rest of the scene,
posed there as their lit draw poses them, so a pixel is lit once however many
figures lie behind it (#2193). That goes for every level, for a figure with
holes cut by its picture's alpha, and for a crowd the device sorts itself
(`ae3d.vkcrowd`), whole or by its cluster cut; only such a cut of a picture with
holes is left out. The picture is the same to the byte
(`tests/test_crowd_prepass.ae`) but for one thing it gains: occlusion, by the
screen or by ray, is worked out from that depth, so a crowd now has it as any
other surface does.

### Drawn by its clusters

The copies posed from a bank are cut into clusters as a prop's are
([rendering.md](rendering.md)): the camera, each of the sun's cascades and
each lamp's face draw the clusters they reach, and a crowd behind the camera
draws nothing (#2065, Vulkan). A figure reaches past its bind pose, so a copy
is bounded by the bank and not by the mesh: `core.model_posed_sphere(m)` is
the sphere the mesh stays in at every frame of the bank and between any two,
worked out once from what hangs on each bone and where the bank takes it.

A prop's clusters wait until it stands still. A crowd's are kept while it
walks: each frame its clusters' spheres are fitted to where the copies are,
and the crowd is cut again only once the people of a cluster have gone apart,
by half a metre and a quarter more than they were. A crowd whose phases alone
go on is not touched.

Distance levels go with the clusters. They are given as to any instanced
model, and draw through the crowd's own pipelines with the same bank, phases,
colours and data, so a level keeps its place in the walk:

```aether
people = core.model_clone(gltf.primitive(scene, 0))
core.model_enable_instancing(people, 4000)
core.model_set_pose_bank(people, bank, 48)
core.model_enable_instance_phases(people)
core.model_add_instance_lod_decimated(people, 0.03, 15.0)   // 3 cm cells past 15 m
core.model_add_instance_lod_decimated(people, 0.08, 40.0)
```

The bank is set first; copies posed by one skeleton take no levels.
`mesh_decimate` and `mesh_simplify` keep the skin.

**A level with no skin stands still** (#2167). Far enough off, a breath or a
turned head is under a pixel, and posing for it is all cost: each vertex reads
the bank for its four bones, twice over for the motion vectors. A level whose
mesh has no skin is drawn as the mesh stands, as plain instances: no skin and
nothing of the bank is read in the opaque pass or the shadow maps, and
in the shadow rays (`crowd.pose_bank_rays`) each is traced by the level's own
mesh. The near copies go on moving:

```aether
far = core.mesh_simplify(core.model_mesh(people), 0.04)        // or a mesh of the program's own, already posed
core.model_add_instance_lod(people, core.mesh_in_pose(far, bank, 0), 60.0)
```

`core.mesh_in_pose(mesh, bank, frame)` makes one: the skinned mesh as that frame
of the bank stands it. **Such a level does not move**: every copy at it is in that
one pose, whatever its phase. A mesh that lost its skin by mistake is therefore
drawn, standing as its vertices are; one that reaches outside the sphere the
bank's poses stay in, as a mesh in a bind pose of another size or turn does, is
refused (`core.instance_lod_refusal()`). A crowd that sits, stands or waits takes a still level well; one that walks would
slide there, and its motion vectors leave the walk out. How far off that may be
is below. Seen as a jump, the
change is faded as any level's (`core.model_set_instance_lod_fade`). A level is
still by its mesh alone, so posed levels may come before it.

From how far (#2183), for a figure of 1.8 m, a lens of 45 degrees and 1080 lines;
for another, by its height on the screen:

| The crowd | A still level from | Its height there | What is lost |
|---|---|---|---|
| sits, stands, waits | 70 m | 33 pixels | a hand's sway, a pixel in all |
| walks | 200 m | 12 pixels | legs a pixel wide or less; the feet are 6 pixels from where they should be at most, and each goes on by 0.4 a frame |

![Walkers 100 m off (above) and 200 m off (below): posed on the left, one still level on the right](images/still-walk.webp)

*The same walkers, posed (left) and at a still level (right), five times as large
at 100 m and ten times at 200.*

In a still picture the two are not told apart at 200 m, and at 100 only by the
legs being alike. Moving, they differ further off: at 200 m 44 pixels of a posed
walker go through more than 20 levels of 255 in a cycle against bare ground, at
100 m 159, and of a still one none. So 200 m is for people among others, and one
walker the eye is led to keeps its posed level.

The same 4,000 people as below, their two levels posed or standing still
(`benchmarks/bench_posed_levels`, RTX 4070 Ti, 1920x1080, 4x MSAA, the sun's
cascades on; the median of 40 frames, scene pass and shadow pass in ms, the
three taken in turns):

| The camera | At full detail | Posed levels | Still levels |
|---|---|---|---|
| Among them, 3,055 of them past 40 m | 10.8 and 3.6 | 6.1 and 1.1 | 2.9 and 0.8 |
| At their edge, 3,705 past 40 m | 11.1 and 4.8 | 5.7 and 1.2 | 2.8 and 0.9 |

Measured on an RTX 4070 Ti at 1920x1080, 4x MSAA, Vulkan
(`benchmarks/bench_posed_levels`): 4,000 people 2.5 m apart of 5,732
triangles each, 3,005 past 15 m and 983 past 40 m, with the sun's cascades on,
walking. Each figure is the median of 40 frames, scene pass and shadow pass in
ms; other programs were building on the machine.

| The camera | Drawn whole, as before | By clusters | And by levels |
|---|---|---|---|
| Among them | 13.5 and 10.3 | 12.5 and 3.8 | 6.8 and 1.1 |
| At their edge, all in front | 11.1 and 10.3 | 11.6 and 5.3 | 6.4 and 1.3 |
| At their edge, all behind | 4.5 and 11.7 | 0.54 and 0.09 | 0.54 and 0.09 |

The processor's side of a frame went from 0.5 to 0.6 ms to 0.5 to 0.8 where
they walk and are fitted every frame. Standing, only their phases going on, the
card's times are the same.
`tests/test_posed_levels.ae` holds the sphere to every vertex in every pose, the
crowd in its clusters to the picture its figures make as models of their own,
walking too, and every copy to being drawn once over the levels' borders.

## The horde's passes

`ae3d.horde` is the crowd's simulation, in Aether over the columns and the
engine's pool. Each pass is the same few lines on every figure with nothing
shared but the arrays, run in blocks of a few thousand (`horde.GRAIN`):

- **The separation.** Pushing a crowd apart is the one super-linear pass:
  every figure against the neighbours in the nine cells around it, tens
  of millions of tests a frame at half a million. A counting sort packs
  the positions themselves cell by cell (a per-cell offset table over
  packed arrays), so the neighbour scan walks a cell's figures as one
  contiguous run; the only scattered access left is one write of the
  accumulated push to each figure's velocity. A cell keeps at most
  `per_cell` figures, so a jammed cell costs a bounded number of tests
  and the few not pushed this frame are a different few next frame.
- **The wander** (a heading drifted by noise) and **the step** (a figure
  along its heading at the bank's pace, its phase advanced).
- **The tiers**: the sort by distance from the camera into the full mesh,
  the stand-in and the impostor, over fixed runs (`jobs.parallel_for_fixed`)
  so every worker writes its own stretch of the compacted buffers and the
  order is the order one thread would have written.
- **The audit**: every figure against its last position, so a figure
  that teleported is a failed test and not a frame someone has to notice.

The trigonometry is approximate on purpose -- a facing needs to be right
to a degree, not to a bit -- and several times cheaper than libm's at
half a million a frame. Measured against the C it replaced, in the same
run on the same 24-thread machine: the separation of half a million on
one thread 51.4 ms against 51.5; the city's 200,000 over the pool
separate in 5.5 ms against 5.45, step in 0.92 against 0.80, wander in
0.18 against 0.26. With the sort on the device the whole simulation of
half a million is 8 ms of a frame at 79 fps ([performance.md](performance.md)).

`ae3d.crowd` wraps the passes for a scene (`crowd_wander`, `crowd_step`,
`crowd_tiers`, `crowd_audit`, `horde_separate` over a `CrowdGrid`) and
owns the device crowd (`device_crowd_new`, `device_crowd_update`), the
buffer the compute sort reads.

## Moving crowds on Vulkan

For straight paths and constant turns, let the device evaluate each
figure at the requested time. The compute shader advances motion and
animation before it chooses a tier, culls or writes a ray instance.
There is no extra dispatch. OpenGL 4.1 callers keep the CPU step.

```aether
dc = crowd.device_crowd_routes(pos, yaw, phase, tint, rates, count)
if dc != null {
    crowd.device_crowd_bind(dc, near_model, 0)
    crowd.device_crowd_bind(dc, far_model, 1)
    ready = crowd.device_crowd_time(dc, seconds, cx, cz, 20.0, 0.0, 100.0)
}
```

Pass column data pointers. Each figure takes three position values,
one yaw in radians, one bank phase in cycles, an optional RGB triple
(pass null for white) and three rates in metres, radians and cycles per
second. At yaw zero, forward is +Z. Positive yaw turns toward +X.
An optional final argument, `facing`, adds a mesh yaw offset in radians
after motion. It changes the returned mesh yaw and leaves velocity intact.
The constructor copies the columns into 48 bytes per figure shared by
every frame slot. Release the input columns after construction. Add the
models to the scene as usual and call `device_crowd_time` each frame.
Use elapsed seconds since the start of the route. The shader uses
single precision, so avoid absolute wall clock timestamps. Seeking and
rewinding do not accumulate integration error.

Try the three-fox tracking shot from the repository root. Use the
camera controls to explore and press F to resume tracking.

```sh
./build.sh examples/gltf_crowd.ae
AE3D_API=vulkan AE3D_TRAIL=1 AE3D_ROUTES=1 AE3D_RAYS=1 ./build/gltf_crowd
```

Omit `AE3D_TRAIL` to see the whole field on circular routes.
`AE3D_CROWD` controls the population in that view.

### Handing a figure to a character

If you already have a figure ID, skip discovery. Otherwise pass a
positive final argument to `device_crowd_time` to search a small radius
around the camera in the XZ plane. This example asks for five metres.

```aether
ready = crowd.device_crowd_time(dc, seconds, cx, cz, 20.0, 0.0, 100.0, 5.0)
id = crowd.route_candidate(dc, 0)
```

Read indices 0 through 63 until the result is negative. Each frame
slot has a separate 256-byte result list. The renderer reads that slot
after its existing fence signals. Until then the result is empty or
from an earlier frame. The list contains the lowest qualifying IDs in
ascending order, regardless of GPU execution order. It excludes culled
figures and characters already reserved when the sort ran. Check
current distance and ownership again before promotion, particularly
after seeking or moving the camera. Passing zero clears the list and
turns off the search.

The application selects which IDs to promote. Reserve the ID before
drawing a character in its place. The next sort omits that figure from
all instance draws, including its shadows and ray geometry.

```aether
if id >= 0 && crowd.route_graph(dc, id, true) {
    sample = crowd.route_pose(dc, id, seconds)
    animlod.enter_character(bank, person, sample.phase, sample.velocity, dt, 0.3)
}
```

Place the character at `sample.position` with `sample.yaw`. Sample only
the figures changing representation. The CPU evaluates each from its
immutable seed without waiting on a GPU readback. A crowd can reserve
64 distinct IDs. An invalid ID or a full set leaves the existing set
unchanged. Releasing with `crowd.route_graph(dc, id, false)` resumes the
original route at its current time. Match the character back to that
pose first if it has left the path. Remove the models before calling
`crowd.device_crowd_free(dc)`.

### Measuring the step

Run `benchmarks/bench_crowd_routes.ae` with an optimized build. It uses
skinned quads, a 100 m draw radius and a 320 x 180 render target. Every
figure is classified, including those outside the radius. The streamed
baseline uploads stationary figures each frame. The route path advances
moving figures. CPU time includes the update and renderer command work.
GPU frame time includes the sort. The last two rows exclude 64 IDs
without drawing their replacement characters. The final row also
collects candidates within five metres.

Medians of five runs on an RTX 4070 Ti with 4x MSAA, each averaging
90 frames after ten warmup frames, in milliseconds.

| Figures | Path | CPU | GPU frame | GPU sort |
| ---: | --- | ---: | ---: | ---: |
| 100,000 | Stream | 0.425 | 0.168 | 0.012 |
| 100,000 | Routes | 0.110 | 0.170 | 0.013 |
| 1,000,000 | Stream | 3.421 | 0.196 | 0.023 |
| 1,000,000 | Routes | 0.116 | 0.309 | 0.129 |
| 1,000,000 | Routes with 64 exclusions | 0.124 | 0.310 | 0.133 |
| 1,000,000 | Exclusions and 5 m search | 0.127 | 0.318 | 0.137 |

Set `AE3D_BENCH_CROWD` for a single population and `AE3D_BENCH_FRAMES`
for the measured frame count. CI uses 4096 figures for a smoke test.

## Navigation

A path per figure is a search per figure; a hundred thousand of them want
one search. `ae3d.nav` is a flow field over the ground:

```aether
field = nav.flow_new(x0, z0, x1, z1, 1.0)            // the ground, metres, a cell a metre
nav.flow_block_mesh(field, fence, -0.3, 2.2, 0)       // what nothing walks through: its own triangles
nav.flow_block_model(field, bin)                      // or a compact thing's bounding square
nav.flow_clearance(field, 2, 30)                      // walls kept at a body's distance
nav.flow_build(field, core.vec3(px, 0.0, pz))         // the target: the player
nav.flow_steer(field, positions, yaws, count, 2.0 * delta)   // every heading toward it
```

The field is the price from every cell to the target, found by one flood
from the target outward over the cells nothing stands in: a Dijkstra
eight ways, a straight step 10 and a diagonal 14 (tenths of a cell, as
integers, so the frontier is a ring and not a heap), plus what the cell
stepped into costs, and no diagonal past a blocked corner so nothing is
told to walk through the edge of a wall. Each cell's direction is set with
its cost, toward the cell it was reached from, so it points along the walk
its cost was paid for; where two ways in tie, the one from nearer the
target. A figure reads the direction under its feet and turns toward it by
at most `turn` a step, so the horde swings round rather than snapping;
where the field says nothing it keeps its heading and the wander and
separation carry on.

### What blocks a cell

- `flow_block(f, x0, z0, x1, z1)` a rectangle, and `flow_open` the same
  rectangle open again (a wall torn down).
- `flow_block_mesh(f, model, low, high, grow)` the cells under a model's own
  triangles, each instance's for an instanced model, cut to the band of
  heights from `low` to `high` (where a body is, in the world's heights),
  then grown by `grow` cells. A 40 m fence 0.2 m thick blocks its 40 cells;
  its bounding square closed over 1,600. A shack keeps its doorway, a water
  tower blocks its legs and not the ground under its tank (#817). A cell is
  covered where the triangle's shadow is inside it by more than a
  ten-thousandth of a cell, and more where float32 is coarser, so a block
  a cell across placed on the cell's lines, by an instance matrix too,
  blocks its one cell. A face on a cell line blocks the cell behind it,
  into the solid (the faces wound counter-clockwise, as glTF and the
  loaders wind them), so a lone panel on a line blocks one row and leaks
  nothing. Growth is a disc by the flood's own measure: one cell round a
  row of 20 is 62 cells, and two round a single cell is 13. A skinned mesh
  and a model drawn as points block nothing.
- `flow_block_model(f, model)` the bounding sphere's square: cheap and
  right for something compact, wrong for anything long, thin or hollow.

A cell counts what blocks it. `flow_unblock_mesh` (the same model, band and
growth) and `flow_unblock` (the same rectangle) each take one blocker off
each cell of the footprint, so a cell stays blocked while anything else
still blocks it. A streamed cell's walls let go leave its neighbour's
standing, and the game's own blocks stay. A grown footprint changes each of
its cells once, however many of its marks reach it: a stamped footprint's
cells are listed as they are first reached, and the count changed over the
list. The fence below costs 0.43 ms where it cost 0.42 before the count.
`flow_open` still opens a rectangle whatever blocks it, and `flow_clear`
opens the whole field.

### A walk between two places

`nav.flow_path(field, from, to)` gives the walk between any two places on
the field, not only toward its target: whether there is one, its cost and
its corners. It is a search of its own (A*), using the rule the flood
walks by: a straight step 10, a diagonal 14, each cell's price on top, no
diagonal past a blocked corner. Its cost is therefore the flood's, and it
leaves alone the target, the costs and the ways the walkers steer by. The
corners are the cells' middles where the walk must turn. From each, the
walk goes on to the farthest cell of it that a straight line reaches
without crossing a blocked cell or one dearer than the stretch it replaces,
so the zigzag of a grid's ties between straight steps and diagonals is not
reported as turns. Either end blocked, or off the field, or walled in:
no points and cost -1. On the agent channel this is `nav.path`, over the
fields a game exposes with `navagent.expose(field, name)`.

### Dear cells and the clearance

Blocked is all or nothing. A field that kept bodies off walls by blocking a
margin closed every doorway narrower than two margins, and left whoever
stood in the margin on a cell with no direction (#819). A cell can be dear
instead: every step into it costs its price more, in tenths of a cell for
each cell crossed (a diagonal 1.4 times it).

- `flow_clearance(f, cells, extra)` prices the cells within `cells` of a
  wall: `extra` beside it, falling evenly to `extra / cells` at `cells` away.
  The field then leads round a wall at a body's distance, through a doorway
  when that is the only way, and out of the margin for anyone already in it.
  It stays with the field: as walls go up and come down, only the cells
  within reach of the change are priced again (a 20 m wall, 1.05 us; the
  whole million-cell field, 5.7 ms).
- `flow_cost_rect(f, x0, z0, x1, z1, extra)` sets an area's own price, for
  mud, a fire, a road the crowd keeps off; 0 takes it off.
- `flow_price(f, x, z)` reads a cell's price, `flow_cost` the walk's price in
  metres (its length plus what the dear cells on it add).

A price is at most `MAX_PRICE` (1000, a hundred cells' walk), and less on a
field of more than about 1.5 million cells, where the cap keeps every walk's
cost inside an int.

### Ledges

A cell's mark cannot say that the side of a ramp is a wall from below, a way
down from above, and nothing where the ramp is still low. The height of the
ground can (#1982):

```aether
heights = (calloc(nav.flow_width(field) * nav.flow_height(field), 8) as float[])[0..nav.flow_width(field) * nav.flow_height(field)]
// ... each cell's ground at nav.flow_middle(field, column, row), a row at a time
nav.flow_ground(field, heights, 0.35, 0.35)   // climbs 0.35 m, drops 0.35 m
```

- A step from one cell to the next over the climb or the drop is no way, each
  read on its own: a figure that drops further than it climbs is led down a
  ledge and not up it.
- The flood, `flow_path` and `flow_clearance` all hold to it. The clearance
  keeps a crowd off a ledge as it does off a wall.
- The rise is over a whole cell, so keep a cell no longer than a stair's tread.
- `flow_flat(field)` takes the heights off. A field that never had any holds
  no memory for them.

Where there are ledges, take a figure to its goal along a path and not in a
straight line: `character.move` is given a direction only, and cannot tell a
figure meant to walk up to a ledge from one meant to go past it.

```aether
walk = nav.flow_path(field, from, goal)               // once a goal
to = core.v3_sub(nav.path_follow(walk, at, 0.1), at)  // each frame: the next corner
character.move(person, core.v3_mul(core.v3_normalize(to), speed), core.vec3(0.0, 0.0, 0.0))
```

The last argument is how early a corner is turned, in metres, which cuts it.
Keep it to half a cell, or give the field a clearance that holds the walk off
its ledges and walls. A walker pushed past a corner goes on along its way and is
not sent back. `path_done(walk)` says when the last corner is the one being
walked to.

### What it costs

`benchmarks/bench_nav` on a field of 1024 x 1024 cells (a city of 24 m
blocks with gaps, 520,026 cells reached), best of nine on an M-series Mac:

| | ms |
|---|---|
| flood, every cell one price | 12.1 to 13.2 (16.2 before the directions were set in the flood) |
| flood, with a clearance of two cells | 14.7 to 16.4 |
| the clearance over the whole field | 5.7 |
| a 20 m wall up or down, clearance on | 0.001 |
| a 600-instance fence's footprint (7,200 triangles), grown by a cell | 0.35 to 0.40 |

A bucket queue (Dial's), which settles each cell once, was measured on the
same field at 19.7 and 15.9 ms: its lists cost more writes a step than the
second relaxations it saves (0.8% of cells at one price, 18% with the
clearance). The marks, prices and costs are ints and the direction one int
naming one of eight ways, 28 bytes a cell. The steer runs over the pool and
reads a cell's way and its heading from a table of eight. A cell points
one of eight ways, so the heading it asks for is one of eight constants,
not libm's `atan2`, which isn't the same function on every platform: a
horde stepped on every peer of a game
([networking.md](networking.md#the-horde)) turns by the same bits on each. The city's horde hunts the camera with it, so it fills the
view it is seen from (`AE3D_HUNT=0` lets it wander instead).

## What is checked

`tests/test_horde` starts a crowd in a wide ring and checks its mean
distance to the target collapses (a horde moves as one); `test_horde_separate`
starts 1,500 figures on one spot and checks the crowd's spread grows as they
shove apart; `test_horde_scale` runs the whole update over half a million
and fails if a step blows past real time; `test_nav` floods a field and
checks the directions and the headings turned by them, the footprints a
cube, a fence straight and on the diagonal, a shack, a water tower and a
lone panel take, by exact cell counts, the clearance's prices to the tenth,
every cell's way against its cost and the step it names, and prices kept
up as walls go up and down against prices made at once; `test_posebank`
checks each baked frame against the skeleton driven live to the same
time; `test_crowd_ecs` and `test_ecs*` the store; `test_device_crowd` the
device sort against the CPU's; `test_jobs` the pool's pass and block
counts at one thread and many; `test_net_horde` a horde stepped alone and
over four threads, compared bit for bit. Every pass but one gives the same
bits at any thread count: the separation with no pool visits each pair once
and pushes both, the same pushes added in another order than the pool's
gather, so its velocities can differ in their last bits (1,773 of the 4,500
velocity components of a knot of 1,500). `horde.separate_exact` gathers alone too, at twice the pair tests, and
is what a networked horde steps by. The tests run at one thread and many.
