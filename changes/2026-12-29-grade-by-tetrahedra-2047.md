### A colour grade leaves greys grey (#2047)

- **A grading table is read by tetrahedra** in the composite and by
  `grade.lookup`, not by the texture's trilinear filter. A film table's greys
  are neutral on its diagonal, but the filter mixed in the coloured corners
  round them, so a grey between two points came out up to 2 of 255 green and a
  white wall turned faintly green and back as it brightened. By tetrahedra a
  grey meets only the two greys beside it.
- **Two taps a table, not four**: two of the lines between a tetrahedron's four
  corners are edges of the lattice, along which the filter is exact. It was one
  tap. A grade costs the frame 0.010 ms at 1920x1080 on an RTX 4070 Ti, where
  it cost 0.005.
- **Held by** `tests/test_colour_grade`: a grey ramp through a table with grey
  greys and crossed colours, and the frame against the lookup on the CPU, on
  Vulkan and OpenGL; and by `tests/test_grade_tables`.
