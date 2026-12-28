# Shapes

`ae3d.loader` makes the meshes a scene can be blocked out in, or a three.js
game ported with, without a file: each call answers a `*Model` with its
matrix and bounds made, ready for `engine.object`. `examples/shapes.ae`
lays the three.js ones out in a row.

```aether
import ae3d.loader

tree_top = loader.cone(1.2, 3.0, 16)
trunk = loader.tapered_cylinder(0.15, 0.25, 1.5, 12, false)
rock = loader.icosahedron(1.0, 1)
```

Every round shape turns about y and every shape is centred on the origin,
wound counter-clockwise seen from outside, so face culling hides only its
far side. A new engine draws no back faces (#1743): a sheet seen from both
sides says so on its material (`core.model_set_double_sided`), and
`engine.set_face_culling(e, false)` draws every face from both sides.
Segment counts below 3 are taken as 3. A shape's texture
coordinates run 0 to 1 across it unless the table says otherwise.

## The first shapes

| Call | What it makes |
|---|---|
| `cube(size)` | a cube, flat faces |
| `sphere(radius, segments, rings)` | a UV sphere, smooth, poles on y |
| `cylinder(radius, half_length, segments)` | a wheel: its axis along **x**, `half_length` either side, smooth side, flat ends |
| `capsule(center1, center2, radius, segments, rings)`, `push_capsule(mesh, ...)` | a capsule between two centres; `push_capsule` adds one to a mesh being built |
| `quad(width, depth)`, `plane(grid_size, spacing)`, `water_surface(size, x, z, resolution)` | flat, facing up |
| `grid(extent, step, thickness)`, `box_outline(thickness)` | thin quads: a reference grid and a selection box |

## The three.js shapes

What three.js has as a `*Geometry`, with the differences said. Smooth means
a vertex at a seam shares its normal with its twin, so no edge shows;
flat means every triangle has its own vertices and its own normal.

| Call | three.js | Shading | Notes |
|---|---|---|---|
| `cone(radius, height, segments)` | `ConeGeometry` | smooth side, flat base | base at -height/2, tip at height/2; the tip's vertices sit at each column's middle so the tip is shaded by the face it tops |
| `tapered_cylinder(radius_top, radius_bottom, height, segments, open_ended)` | `CylinderGeometry` | smooth side, flat ends | about **y**, unlike `cylinder`; a radius of 0 is a point with no end disc; `open_ended` leaves both ends off |
| `disc(radius, segments)` | `CircleGeometry` | flat | faces up (three.js's faces +z) |
| `ring(inner_radius, outer_radius, segments)` | `RingGeometry` | flat | faces up; u round, v outward |
| `torus(radius, tube, radial_segments, tubular_segments)` | `TorusGeometry` | smooth | lies flat about y (three.js's stands in xy, about z); `radial_segments` round the tube, `tubular_segments` round the ring |
| `tube(points, count, radius, segments, closed)` | `TubeGeometry` | smooth, flat caps | `points` is `count` x y z triples, the path already sampled; rings carried by least rotation so the tube does not twist; `closed` joins the last point to the first and spreads the leftover turn evenly; an open tube is capped (three.js's is not); u along the path, v round |
| `lathe(points, count, segments)` | `LatheGeometry` | smooth | `points` is `count` (radius, height) pairs spun round y; climbing at positive radius faces out, descending faces in; a point given twice is a crease; radius 0 closes the surface there |
| `extrude(points, count, depth)` | `ExtrudeGeometry`, no bevel | flat | `points` is `count` x y corners, either way round, convex or not, no holes; pushed from z = -depth/2 to depth/2 (three.js: 0 to depth); caps by ear clipping, uv over the outline's bounds; sides uv round the outline |
| `rounded_box(width, height, depth, radius, segments)` | `RoundedBoxGeometry` (examples) | smooth rounds, flat faces | `segments` steps a quarter round; radius held to half the smallest side, where the box is a sphere |
| `tetrahedron(radius, detail)`, `octahedron(...)`, `icosahedron(...)`, `dodecahedron(...)` | `TetrahedronGeometry` etc. | flat | corners on a sphere of `radius`; each face cut into (detail + 1)^2 and pushed out to the sphere; the dodecahedron's pentagons are three triangles each, as three.js's; uv the sphere's longitude and latitude |

`tube`, `lathe` and `extrude` answer null, with `loader.last_error()`
saying why, for fewer points than make a shape (two, two and three). They
take a `float[]`, so a literal goes straight in:

```aether
star = [0.0, 1.0, 0.3, 0.3, 1.0, 0.3, 0.45, 0.0 - 0.15, 0.6, 0.0 - 0.8,
        0.0, 0.0 - 0.4, 0.0 - 0.6, 0.0 - 0.8, 0.0 - 0.45, 0.0 - 0.15, 0.0 - 1.0, 0.3, 0.0 - 0.3, 0.3]
badge = loader.extrude(star, 10, 0.2)
```

## What they are held to

`tests/test_shapes.ae` holds every one to its exact vertex and triangle
counts, unit normals, triangles wound the way their normals face, facing
out, its bounds, and no triangle folded to a line. A closed one must also
be closed by its edges (each met once by a triangle running it the other
way) and enclose the volume its formula gives: exactly, for the polygonal
cone, frustum, prism and solids; within 7% for the torus, whose circles
are polygons. Smooth ones must share a normal at every seam, flat ones
take their triangle's; a tube's rings must turn alike ring to ring round a
trefoil knot and not at all along a helix; an extruded E and star must
cover their outline once. Each check was seen to fail with the builder
broken (36 breaks, each caught).
