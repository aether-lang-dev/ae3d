# Overlap queries: what a volume touches

A melee swing asks what its arc reaches, an explosion what its blast
covers, a pick-up what lies within an arm's length, a guard what stands in
its view. Each is a volume asked of the world -- a **sphere**, a **box**, a
**capsule** or a **cone** -- answered as a list of what it touches, nearest
first, in the same order on every machine.

```aether,fragment
import ae3d.overlap
import ae3d.physics

// Made once, with room for 32 hits; the block sets what is passed over.
hits = overlap.overlaps(32) {
    overlap_mask(physics.ALL_LAYERS ^ physics.layer_mask(DEBRIS))
    overlap_exclude(player)            // a *GameObject or a *Model, up to 16
}

// Every frame: nothing allocated.
n = physics.overlap_volume(p, hits, overlap.cone(eye, ahead, 0.6, 12.0))
k = 0
while k < n {
    seen = overlap.hit_object(hits, k)      // nearest first
    how_far = overlap.hit_distance(hits, k)
    k = k + 1
}

// The same volumes asked of plain models and their instances.
n = overlap.models(hits, engine.models(e), overlap.sphere(blast_at, 6.0))
```

## The volumes

| Volume | Made by | Its reference (what distance is measured from) |
|---|---|---|
| sphere | `overlap.sphere(centre, radius)` | its centre |
| box | `overlap.box(centre, half_extents, rotation)` | its centre |
| capsule | `overlap.capsule(a, b, radius)`: the points within `radius` of segment a-b | its segment |
| cone | `overlap.cone(apex, axis, half_angle, radius)`: a sphere's sector, within `radius` of the apex and `half_angle` radians of the axis | its apex |

`overlap.point_distance(volume, p)` is a point's distance from any of them,
0 inside; `overlap.touches_sphere(volume, centre, radius)` is whether a
sphere touches one. A cone's distance is worked in the plane through its
axis and the point: within the half angle, from the cap; outside it, from
the sector's edge.

## Asked of the physics world

`physics.overlap_volume(p, hits, volume)` finds every collider the volume
touches. aephysics's tree gives the candidates and its GJK tests each
against the volume's exact shape (a sphere and a capsule as a point and a
segment with a radius, a box as its eight corners); aephysics counts shapes
within half a millimetre as touching, so each is then measured again and
kept only if it truly meets the volume. A cone is its inscribed polytope
(`overlap.cone_points`: the apex, the cap's pole and rings of 24 points no
more than 15 degrees apart): never past the sector, within 2.5% of its radius
of the cap and 1% of its side, and taken to a right angle at most (past
that the sector is not convex). Triggers are not hit.

Each hit names the object whose Rigidbody was met (`hit_object`), or a
ragdoll and its bone (`hit_ragdoll`, `hit_bone`, `hit_object` its object),
whether it was the static world (`hit_static`), its distance from the
volume's reference and the collider's point nearest it (`hit_point`). A
mesh's or a height field's distance is its nearest triangle's.

The filters, set in the block or called with the Overlaps first:

| Setter | What it does |
|---|---|
| `overlap_mask(mask)` | The physics layers seen, a mask as `physics.layer_mask` makes (every layer by default) |
| `overlap_exclude(thing)`, `overlap_include(thing)`, `overlap_clear_excluded()` | Objects (their bodies and ragdolls) or models passed over, up to 16 |
| `overlap_statics(on)` | Whether the static world is hit (true by default) |
| `overlap_moving(on)` | Whether bodies that move are hit (true by default) |

## Asked before a figure is put somewhere

`physics.ragdoll_inside(r, by)` reads every bone of a figure at once: how deep
the deepest of them would lie in something that moves (another figure's bone, a
Rigidbody), were the figure moved by `by`. Ask it before you place a figure or
call `character.resume`. Bones put inside another body are not always pushed
out again: a shin put where another figure's hips and waist meet is pushed from
both sides at once, and stays (#1090). A foot without an ankle is read with the
calf that carries it.

```aether
room = physics.ragdoll_inside(r, core.v3_sub(to, behaviour.object_position(o)))
if room.depth < 0.02 { behaviour.object_set_position(o, to) }
```

`object`, `ragdoll`, `bone` and `other_bone` say which thing and which bones.
The reading is of the figure as its bodies are posed now: of one lying down, it
tells whether there is room to lie there, not to stand.

`physics.ragdoll_put_in(r)` is the same reading for the last time the figure
was put somewhere, so a placement nobody asked about first can still be caught:
by `character.resume`, however short the way, or by its object moved farther in
a step than a body is driven (0.33 m at 60 steps a second). Read it three steps
after: it takes the bodies that long to be there. Tell a shorter move of your
own with `physics.ragdoll_mark_put(r)`. A figure getting up is not put anywhere:
the reading stays that of its last placement. The static world is not read: a figure's
feet touch the ground it stands on.

`physics.ragdoll_in_ground(r, by)` reads the static world alone, the same way:
how deep a figure lies in the floor, a kerb, a step or a wall. Its height does
not tell: a person lying over a kerb has a hand on the road, under the kerb's
top and in nothing (#1074). A contact at rest reads a few millimetres.

## Asked of models

`overlap.models(hits, list, volume)` and `overlap.model(hits, m, volume)`
take engine models: each is its bounding sphere, and an instanced model's
every instance is its own (its mesh's bounds through the instance's matrix,
or a point instance's place and scale), tested exactly. `hit_model` and
`hit_instance` name what was hit. Models have no layers; the exclude list
applies.

A model of many copies is asked as a whole first: a query that does not touch
the sphere round them all costs one test, whether it has 100 copies or
120,000. Points that travel by themselves (`core.model_set_drift`, a rain) are
in their box wherever they are now, so one sphere round the box does for
them. A query that touches it goes to the copies one by one, and of a mesh's
copies that a renderer has cut into clusters
([instance uploads](instance-uploads.md)) only to those in the clusters it
touches. A field whose copies have moved since it was last drawn, or whose
mesh has changed, is asked copy by copy until it is drawn again. The hits
are the same each way; `overlap.copies_asked(hits)` says how many copies the
last query was put to.

## The order, and room

Hits are in order of distance from the volume's reference to the nearest
point of what was hit, 0 when the reference is inside it. Ties go by the
order the world made the bodies in (then the shapes), models by their place
in the list and instances by index: the same world asked the same thing
gives the same list everywhere. An Overlaps has room for `capacity` hits;
more keeps the nearest, and `hit_missed` says how many were left out.

## What it reuses, and what is new

The physics already had queries: rays (`ray_hit_object`,
`ray_static_hit`, `ray_dynamic_hit`), `box_touches` (a yes or no by bounding
boxes) and the character's own capsule tests, all over aephysics's
`overlap_shape`, `overlap_aabb` and `cast_ray`. `overlap_volume` uses the same
`overlap_shape` and the same layer filter (`query_filter`) and the same way
of naming a body's object as `ray_dynamic_hit`. What is new is the volumes
themselves (a cone above all), the ranked and filtered hit list that is
made once and reused, the exact second test, and the same volumes asked of
models. `ae3d.raycast` stays what it is, a line's first hit.

## Cost

On this machine (unoptimised, shared with other builds), 10,000 sphere
queries of 3 m among 300 bodies took 38 ms, 3.8 us each; cones of 8 m, with
their polytope, 205 ms, about five times that.

## What is checked

`tests/test_overlap.ae` (no window): each volume's distance at points on,
just inside and just outside its faces, edges, corners, a cone's rim, edge
and apex; a cone's polytope inside its sector; models found at exactly the
sum of the radii and not 1e-6 m past, nearest first, ties in list order,
excluded models passed over, room for one keeping the nearest and counting
the rest, an instanced model's instances each found; a stream of travelling
points and a field of 4,096 copies, in clusters and not, against every copy
asked by itself, none asked where the query is away from them, a copy moved
and a mesh grown since the clusters were cut still found; in the physics world,
balls and a wall found by each volume at exactly the distance they touch
and not a millimetre short, with the distance and point each is at;
layers, exclusions, statics, moving bodies and triggers; a mesh's and a
height field's nearest triangle; the same query twice; and 400 random
queries of each kind among 300 random balls, every ball found exactly when
its own geometry says it touches (a cone's within 2.5% of the radius either
way), nearest first at the distance worked out apart.

`examples/terrain_queries.ae` turns a view cone over a height field and
draws what it sees red.
