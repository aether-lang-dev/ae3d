### Thin lines hold still under the temporal pass and keep their light (#1503)

- A line, a wire or a post thinner than a pixel flickered under TAA and lost
  most of its light: the frames whose jitter missed it clipped it out of the
  history. One found is now held, as FSR 2 locks its thin features, until
  sixteen frames have gone without it, the light beside it changes by half,
  or it moves four pixels in a frame. White lines 0.16 m wide seen from 300 m
  at 1280x720: the pixels that change by more than 8 of 255 in a frame go
  from 0.48 % to 0.001 %, and the lines keep 98 % of their light in place of
  22 %. On both backends.
- A moving camera keeps all of the still view's detail: 1.04 of it panning at
  3.6 m/s and 1.02 at 9 m/s, where it kept 0.986.
