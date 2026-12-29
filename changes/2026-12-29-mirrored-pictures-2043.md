### A mirror shows a room's own pictures, and not one colour a wall (#2043)

- **A ray reflection reads a surface's base colour and its emissive map at the
  place the ray meets.** It took their means, so a room whose light is baked
  into emissive maps was in a mirror as flat walls of one colour each.
- It reads a small picture of each, at most 64 texels on its longer side with
  its smaller levels, by the ray's width there: tiles finer than a pixel of the
  mirror are their mean. Close before a mirror the image is softer than the
  surface.
- **What it costs:** 21.9 KB for a square picture, 16 bytes a triangle of a mesh
  that wears one, and nothing for a surface without. On the
  card, a room with six pictures at 1920 by 1080 (RTX 4070 Ti): the lit pass
  goes from 0.59 to 0.60 ms with the mirror a third of the picture, and from
  0.72 to 0.76 with the mirror all of it.
- Still a mean: ground layers, triplanar and broken up tiles, and a texture
  painted on while the game runs. The specular's two pictures are not read.
- What a buffer has of the cut-outs and the pictures already is not copied
  again when one more comes in.
- **Held by** `tests/test_mirror_pictures`: a gradient over a wall, as its light
  and as its colour in the sun, is in a floor within 5 percent of the wall.
