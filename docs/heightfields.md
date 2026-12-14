# Height fields: terrain as a grid of heights

Terrain given as a grid of heights, or as a function of (x, z) sampled to
one, collides with everything in the physics world -- rigid bodies,
wheels, character controllers, rays and overlap queries -- as **one
collider**, with no triangle mesh of the whole terrain built for it.
`physics.heightfield` puts it on a game object; `heightfield_draw` draws the
same heights, so what is drawn is what is collided with.

```aether,fragment
import ae3d.engine
import ae3d.physics

// Rolling hills: height in metres at (x, z) metres in the field's frame.
rolling(x: float, z: float, context: ptr) -> float {
    return 1.5 + 0.8 * core.sin_of(x * 0.31) * core.cos_of(z * 0.27)
}

ground = engine.object(e, "Ground", null)
hills = physics.heightfield(ground, 129, 129, 0.5) {   // 129 x 129 points, 0.5 m apart
    field_from_function(rolling, null)
    field_origin(core.vec3(-32.0, 0.0, -32.0))          // grid point (0, 0) here
    field_friction(0.8)
}
physics.heightfield_draw(hills)                        // the ground's model: the same heights
y = physics.heightfield_height(hills, 3.0, -7.5)       // the surface's height there, as collided
```

Every setter also works as a plain call with the field first:
`physics.field_heights(hills, values)` after an edit makes the field again.

## What it reuses, and what is new

aephysics already has a height field: Box3D's `height_field.c`, ported as
`aephysics.height_field`, with its ray and shape casts, overlaps, the
character mover's planes and contacts against convex shapes (through
`aephysics.mesh_contact`, which takes meshes and height fields alike). Its
own suite (`test_height_field` in aephysics) holds those to a brute force.
What the engine lacked was the seam: no way to put one on a game object, own
its memory, give it heights from a function, draw it, or read its surface
back. That seam is all that is added here, in `ae3d.physics` beside
`mesh_collider`:

- `heightfield_collider(o, field, material)` -- a field made by hand with
  `height_field.create_height_field` as a collider on `o` (a static body made
  for it if it has none), the field freed with the collider. As
  `mesh_collider` is for a mesh.
- `heightfield(o, columns, rows, cell) { ... }` -- the builder over it, which
  keeps the heights and makes the field again when they change.

`ae3d.terrain` (voxel biomes) and `ae3d.scatter`'s ground (a height field
sampled from models for placing props) are different things: neither
collides. A scatter ground can be handed to a field's heights if a game
wants both from one source.

## The grid

Grid point (column, row) stands at `(column * cell, height, row * cell)` in
the object's frame: x along the columns, z along the rows, index
`row * columns + column` in a heights array. Each cell is two triangles,
split on the diagonal from (column + 1, row) to (column, row + 1), as
aephysics splits them; `heightfield_mesh` splits them the same way and winds
them facing up, so on hills, not only on planes, the drawn triangles are
the collided ones.

Heights are quantised to 16 bits over their range (aephysics's format: two
bytes a point). For a 4.8 m range that is a 0.07 mm step. The field keeps
the heights as quantised, so `heightfield_at`, `heightfield_height`,
`heightfield_normal` and the drawn mesh give the collided surface exactly
(the mesh to its 32-bit floats). Two fields side by side given the same
`field_height_range(low, high)` quantise alike, so their shared edge meets
exactly.

## Rays through a grid point

Four cells' triangles meet at each inner grid point. Before aephysics#334,
aephysics's ray-triangle test (Box3D's edge-midpoint form) was not
watertight, and its height field's cell walk could step past the cell whose
triangle owned a vertex, so a ray passing exactly through a grid point could
slip between the triangles there, on meshes and fields alike. Rays exactly
along a grid line, not through a point, always hit. aephysics now uses the
watertight test of Woop, Benthin and Wald and walks a ray as a box a
millionth of a cell wide; the aephysics ae3d pins has both, and
`test_heightfield` casts rays through every inner grid point, straight down
and slanted, and requires every one to hit.

## The API

| Call | What it does |
|---|---|
| `physics.heightfield(o, columns, rows, cell) { ... } -> *Heightfield` | A field on `o`, flat until given heights; null with no physics or a grid under 2 by 2 |
| `field_heights(values)` | The heights, a `float[columns * rows]`; the field made again |
| `field_from_function(height, context)` | The heights from `height(x, z, context)` at every grid point; made again |
| `field_origin(at)` | The object and its body placed with grid point (0, 0) at `at` |
| `field_friction(f)`, `field_restitution(r)` | Its surface (0.6 and 0 by default) |
| `field_height_range(low, high)` | The quantisation range, shared by neighbouring fields; made again |
| `heightfield_height(hf, x, z)`, `heightfield_normal(hf, x, z)` | The world surface's height and normal under the world's (x, z), on its triangle |
| `heightfield_covers(hf, x, z)` | Whether (x, z) is over the field |
| `heightfield_at(hf, column, row)` | A grid point's height in the field's frame, as collided |
| `heightfield_mesh(hf) -> ptr` | A mesh of the field in the object's frame: a vertex a point, uvs across it, normals from the slope |
| `heightfield_draw(hf) -> *Model` | The object's model given that mesh and put in the renderer |
| `heightfield_shape`, `heightfield_object`, `heightfield_bytes`, `heightfield_builds` | Its collider, object, memory and how many times it was made |
| `heightfield_free(hf)` | Its collider off its object and its heights freed (the physics frees any left) |
| `heightfield_collider(o, field, material)` | The seam under it, for a field made by hand |

## Against a triangle mesh

`tests/test_heightfield.ae` builds the same 257 x 257 point ground (131,072
triangles) both ways and drops 64 crates on it. Three runs on this machine
(a Chromebook shared with other builds, so the times wander):

| | height field | triangle mesh |
|---|---|---|
| memory | 328,856 bytes | 5,514,864 bytes |
| built | 28 to 31 ms | 143 to 258 ms |
| 240 steps of 64 crates | 69 to 131 ms | 67 to 443 ms |
| 4,000 slanted rays | 4.5 to 5.1 ms | 10.2 to 11.3 ms |

A sixteenth of the memory, built five to eight times faster, rays at half
the cost, and stepping about the same (each crate meets a few triangles
either way). The suite holds the field to under a fifth of the mesh's
memory, built faster, and no more than twice the mesh's cost to step on or
cast at.

## What is checked

`tests/test_heightfield.ae` (no window): the heights as given to a quantum;
on a plane every point of every triangle at the plane's height; 300 rays,
straight down and slanted, meeting it where `heightfield_height` says to
1e-4 m with the plane's normal; the drawn mesh's vertices at the grid's
places and heights and every drawn triangle's centre on the collided
surface, facing up; heights given again making it again with the shape
count unchanged; two fields sharing a range meeting exactly; freeing it
removing its shape; five boxes resting on a 14 degree slope a half height
up its normal, held by friction; 16 crates dropped on hills resting on the
surface; a character controller walking 22.5 m across hills on the ground
every step, its feet on the surface; a ball rolling down a slope gaining
5/7 g sin(angle) a second; three crates tumbling on hills ending at the same
places to the bit on two runs; and the comparison above.

`tests/test_heightfield_drawn.ae` draws hills through a red sheet from above
on OpenGL and Vulkan: every grid point the collided surface puts 8 cm over
the sheet is drawn grey, every one 8 cm under shows red.

`examples/terrain_queries.ae` draws a field with crates and balls tumbling
down it and a turning vision cone (see [overlap queries](overlap.md)).
