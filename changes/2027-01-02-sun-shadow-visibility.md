### Sun shadows from maps and rays

- Skip tracing the sun for a face already as dark as a ray can make it
  (#2300). Each side of a thin surface still takes its own light. With
  a mapped shadow across a receiver at 2560 × 1440 on an RTX 4070 Ti,
  the opaque GPU pass fell from 1.180 to 0.995 ms under a soft sun and
  from 0.917 to 0.872 ms under a point sun. The images matched in both
  cases and with the map absent.
