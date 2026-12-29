### The upscaler over time asks a small network where a pixel moves (part of #2001)

- With `engine.UPSCALER_TEMPORAL`, a small network (sixteen numbers in, three
  out) now says for each moving pixel how far to trust what was gathered
  before. From half the size, a thing followed at 27 m/s is 18 percent nearer
  the picture of many samples than by the rules alone (3.73 to 3.07 steps of
  255) and a pan 21 percent (2.95 to 2.34). What stands still is as it was, to
  the byte.
- It is plain arithmetic in the upscaler's own pass: any vendor's card and a Mac,
  no extension and no library. It costs 0.25 ms more at 1920x1080 on an RTX
  4070 Ti. `engine.set_upscaler_learned(e, false)` or `AE3D_UPSCALER_LEARNED=0`
  leaves the rules alone.
- `tools/train_upscaler.ae` makes its weights, on the CPU in six minutes, from
  drawings it makes up.
