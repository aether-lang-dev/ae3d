### Depth of field stays sharp through focus (#2305)

- A surface passing just in front of the focus plane no longer jumps
  into blur. The gather limits foreground coverage to the radius of
  the widest contributing disc until it reaches one texel. With a
  1.5625-texel search radius, a foreground disc of 0.025 texels now
  blends 2.5% of the blurred image instead of 93.24%, matching the
  same disc behind focus.
- The shader test projects each sample of its reference disc once for
  all 32 columns, reducing cosine calls from 819,200 to 25,600. All
  32 reference values matched exactly in a local comparison.
