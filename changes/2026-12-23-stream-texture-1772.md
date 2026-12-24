### A picture given to a model while the game runs (#1772)

- **`engine.stream_texture(e, model, path)`** gives a model another picture
  without a frame waiting for it. The model draws the picture it has until the
  new one is there, a few frames later. Reading, decoding, the copy into the
  device's memory and a cutout's mips run on the job pool.
- Eight switches between 2048 x 2048 PNGs on an RTX 4070 Ti: the worst frame of
  the run takes 0.6 to 0.9 ms of CPU, against 17.2 to 17.9 with
  `core.model_set_texture`.
- **`engine.textures_waiting(e)`** is how many models still wait for theirs.
- On OpenGL only the reading and decoding are off the frame.
- See `docs/streaming.md`.
