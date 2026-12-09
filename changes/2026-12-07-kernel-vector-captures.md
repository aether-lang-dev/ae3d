### A kernel's native run reads a captured vector (`ae3d.quotegen`)

- **`native_add` writes `<name>_run` for a kernel that captures a vector**:
  a kernel whose quote captures a `vec2`, `vec3` or `vec4` (a grid's origin,
  say) got no native module at all ("a kernel's capture of vec3 is not read
  by its run"), since the run read only ints, floats and buffers from the
  kernel. It now reads every other capture as a pair's native code does
  (`read_capture`): the vectors as the GPU has them, lanes of singles.
- `tests/test_kernel.ae` gains `march`, a kernel with a `vec3` origin, its
  native run and `cpu_run` the same to the bit; the generator before this
  refuses it.
