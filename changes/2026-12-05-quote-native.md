### A quoted shader as native code on the CPU (`ae3d.quotegen` native)

- **One source, GPU and CPU**: `quotegen.native_begin`, `native_add` and
  `native_finish` write a program's quoted shader into an Aether module as
  an ordinary function, at its build, as `quotegen.begin`/`add` write its
  SPIR-V. The program compiles it with itself and calls it with the quote's
  captures (in the order the tree has them) and its own parameters:
  `field_native.field_cpu(resolution, time, ..., uv)`. `gpu.cpu_run` walks
  the tree a node at a time; the native function is the quote's own code,
  about 470 times as fast on a raymarched field (3,072 pixels, 8 ms against
  3.8 s on an Apple M6).
- **In singles, as a GPU and cpu_run work**: Aether's `float` is a double,
  so the module rounds each scalar float a node makes, and each float
  capture and parameter as it comes in, to a single (`f32r`); `f32` and the
  vectors are singles already. A hash of sin made into noise
  (`fract(sin(n) * 43758.5453)`) takes the last bit of that rounding a long
  way: in doubles the test's noise is a whole unit from `cpu_run`'s.
- **Helpers too**: a quote's `@quotable` helpers are written from their
  trees into the module by the same rule, each once.
- **Held to cpu_run**: `tests/test_quote_native.ae` runs
  `tests/lib/nativecard` both ways over three cases of 6,144 pixels: every
  pixel within 3e-8, and the module's hash the shader's as it is now. It
  fails with the rounding left out (a unit apart) and with the shader
  edited and the module not made again. `tools/native_test_gen.ae` makes
  the module.
