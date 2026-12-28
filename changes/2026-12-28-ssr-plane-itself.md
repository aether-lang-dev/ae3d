### A long wet road no longer mirrors itself (#1944)

- With `engine.set_ssr` on, the far part of a long level road was brighter
  than the rest, from a straight line across the picture. Far off one pixel
  of depth covers metres of road, and the reflection took the road itself for
  something standing in its way.
- A ray leaves the plane upward and never meets it again, so the plane no
  longer counts: what it meets has to stand over it by more than a pixel and
  a half. What stands on the road is mirrored from its foot down, as before.
- Things far down a road that the road's own brightness hid are mirrored now.
