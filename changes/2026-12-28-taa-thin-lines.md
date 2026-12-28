### Thin lines hold still under the temporal pass and keep their light (#1503)

- A line, a wire or a post thinner than a pixel flickered under TAA and lost
  most of its light: the frames whose jitter missed it clipped it out of the
  history. One found is now held, as FSR 2 locks its thin features, until
  sixteen frames have gone without it, the light beside it changes by half,
  or it moves a pixel in a frame. White lines 0.16 m wide seen from 300 m at
  1280x720: the pixels that change by more than 8 of 255 in a frame go from
  0.48 % to 0.003 %, and the lines keep 101 % of their light in place of 22 %.
  On both backends.
