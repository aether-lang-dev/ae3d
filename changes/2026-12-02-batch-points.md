### Points, bare meshes and blending in a batch (`ae3d.batch` version 8)

- **Points**: a mesh's attribute 4 makes each of its vertices a point,
  drawn by the basic material as three.js's PointsMaterial draws it: a
  square of its size in pixels about the point (three.js's size uniform, in
  the draw's roughness word), or with sizeAttenuation its size times the
  scale (half the canvas's height, in the metalness word) over its
  distance in front of the eye; the pixels whose centres the square
  covers, as a GL point's; a point whose centre is outside the clip volume
  not drawn, as a GL point is not. ae3d.batch makes each point four
  vertices and two triangles (`make_points`), and
  `batchmaterials.point_vertex` moves the corners out in clip space. Points
  are not indexed, not instanced, take no map and cast no shadow; their
  colours ride as a mesh's do.
- **Bare meshes**: attribute 8 sends no normals and no uv (each 0): a
  line's or a point's mesh, 3 words a vertex (6 with colours) where a mesh
  sent whole takes 8 (11). A host drawing part of a geometry (three.js's
  drawRange) sends that part as the mesh when it changes; lines not
  indexed are drawn in order, a pair a segment.
- **Blending**: draw flag 128 blends the draw over what is there by its
  alpha (three.js's NormalBlending, on a transparent material), any
  material; flag 256 adds it (AdditiveBlending: WebGL's
  blendFunc(SRC_ALPHA, ONE)), the basic material's (meshes, lines,
  points), not in an environment's draws. Depth is tested and written
  either way, as three.js leaves it by default.
- **Adding, with `gl` as it is**: `gl.renderer_canvas_draw` blends one way
  (`over`), and a canvas of bytes clamps what a pixel shader writes, so a
  batch with a draw that adds is drawn first on a float canvas of its size
  (its layer), where `basic_pixel`'s `adding` writes the colour times its
  alpha over 2^-20 and 2^-20 as its alpha: blended over, what is there is
  kept but for 2^-20 of it and the colour is added. The layer is copied
  onto the batch's canvas (`batchmaterials.layer_pixel`), clamped there to
  0 to 1, as WebGL's byte canvas clamps after each draw (the same for
  colours that only add). The layer is drawn in `batch_draw`, after the
  shadow maps. A blend mode of `gl`'s own would replace it.
- A batch's flags are 511 at most now; a draw blended both ways, adding
  with a lit material, points of another material, with a map, casting a
  shadow, indexed or of a size or scale that is not a number, and a mesh
  of lines and points are each refused with the reason.
- `tests/test_batch`: three points of size 3 each a 3 by 3 square of its
  colour about its centre and nothing past it, one centred half a pixel
  outside the canvas not drawn, one behind the eye not drawn (27 pixels in
  all); attenuated points 3 pixels at a distance of 1 and one pixel at 3;
  two grey squares added far then near (both, 178/255) and near then far
  (the far failing the depth test, 89/255), white at 0.6 added twice
  clamped to 255, and blended over at half opacity (0.75 of one); a bare
  lines square in order drawing the same bytes as the indexed one sent
  whole; and the refusals.
- No motion code was changed.
