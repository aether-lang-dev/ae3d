### The upscaler over time draws moving edges clean (part of #2028)

- With `engine.UPSCALER_TEMPORAL`, every edge of a car the camera follows, its
  lamps, its wheels and its shadow's edge were a comb, every other pixel a
  frame behind. A pixel whose history is too short to fill the gaps between a
  frame's texels takes the curve through them now, as one with no history did.
  Pictures that stand still are as they were; a pan is a little softer.
- `tests/test_upscale_time` follows a thing at 27 m/s with a wheel turning beside
  it, and holds what the edges bend beyond the picture of many samples.
