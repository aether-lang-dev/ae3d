### Copses drawn as pictures are as dense and as dark as their models (#2069)

- **A copy is no longer cut where the one before it was.** Every impostor
  (`ae3d.impostor`) over a pixel was kept or dropped at the same level of the
  same grain, so the trees behind filled none of the holes in front. The
  grain moves on by where each copy stands.
- **A tall model's picture is no longer smeared.** Its cells are square and
  the model is not: a pixel over a pine is two texels wide and half a texel
  high, and it was read at the mip of the wider way. It is read at the mip of
  the narrower one, in up to four places along the other.
- **Holes are cut by the grain at every distance**, over a span that draws in
  the edge a filtered texel spreads.
- The files are read as they were: nothing has to be baked again.

| Of the light the trees' own triangles take from the sky | 1 row | 2 rows | 6 rows |
|---|---|---|---|
| The test's tree, 18 m high | 1.037 | 1.019 | 1.005 |
| The same at half the width, thin of leaf | 0.999 | 0.998 | 0.999 |
