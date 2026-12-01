### Instanced draws in a batch (`ae3d.batch` version 5)

- **Instance sets**: a batch carries sets of instances, each an id, a
  count, and each instance's matrix (sixteen floats, three.js's
  instanceMatrix) and colour (three floats, its instanceColor). The batch
  keeps a set till it is freed. A host sends it again only when it
  changes, either part alone when the count stays the same. A set that is
  new, or sent with another count, carries its matrices; one sent with
  another count and no colours is white.
- **A draw names a set** and how many of its instances it draws (three.js's
  InstancedMesh.count): its mesh drawn once an instance in one
  `glDrawElementsInstanced`, the instance's matrix before the draw's world
  (three.js's instancing_vertex), its normal through the matrix's turn
  divided by each column's length squared (defaultnormal_vertex), and the
  lit and basic materials' colour times the instance's (color_vertex). The
  normal, standard, Lambert, Phong and basic materials draw instances, in
  the shadow maps too; the sky and lines do not.
- **Cheap to send every frame**: a set's matrices and colours go from the
  host's buffer to the GPU in one copy each (`gl.renderer_instances_set`),
  with no work an instance. On the GL side an instance set is its own pair
  of buffers (`renderer_instances_new`), put on the mesh's vertex array for
  the one draw (`renderer_canvas_draw_instances`) and taken off after.
- **Limits**: live instances over every set, 1,048,576 unless the host
  sets fewer (`batch_set_instance_limit`). A set over it, a draw of more
  instances than its set has, a draw naming a set that is not there, a set
  of a new count without its matrices, and a set, mesh or texture freed
  twice in one batch are each refused with the reason, changing nothing.
  A mesh or texture freed twice used to pass the checks and crash when
  taken.
- A draw is 48 words: its last two are the set's id and how many of its
  instances it draws (0 and 0 for a plain draw).
- `tests/test_batch`: four cubes of one set by the basic material under a
  quarter-turned world, each at its corner in its own colour times the
  material's to 2/255; the matrices sent again alone (mirrored, the colours
  kept), the colours alone, two of the four drawn, three sent white; the
  cube as one instance drawing the same normals, lit faces and floor
  shadow as the cube posed by its world (both failing with the instance's
  matrix left out of the shaders); and the refusals each new word can
  earn.
- No motion code was changed.
