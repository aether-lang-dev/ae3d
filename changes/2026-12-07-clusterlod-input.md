### Cluster LOD checks what it is given (`ae3d.clusterlod`, #1266)

- **Bad input is refused, not read past**: `clusterlod.build` checks every
  index against the vertex count and every material range against the
  index count before it builds. A mesh that fails gets no graph and is
  drawn whole, and `vkdevice.last_error()` says which check it failed
  (`clusterlod.refused`, `REFUSED_INDEX` or `REFUSED_RANGE`). Before, such
  a mesh read and wrote past the build's arrays.
- **The crash handler prints the whole signal number**: SIGSEGV showed as
  "signal 1", its last digit.
