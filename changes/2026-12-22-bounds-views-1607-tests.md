### The tests' index views of known length (#1607)

- **What changed.** In 75 test files, an index into a raw pointer view,
  `(x as T[])[i]`, now carries the length its memory was allocated with:
  `(x as T[])[0..N][i]`. This is the same form the engine's modules use,
  and each such index is now checked or proven.
  - **Lengths come from where each test allocates:** a constant such as
    `CRATES`, `TICKS`, `CLIENTS`, `PHASES` or `SHOVES`, or a local count
    such as `cars * 2 + 1` or `count + 1`.
  - **One-value cells** take `[0..1]`, and a test's own two-number
    results take `[0..2]`.
  - **A helper that is handed a table** takes the length its callers
    allocate. `street_apart` takes `POOLED`, and the frame comparisons
    in `test_hud_layout`, `test_hud_vector` and `test_menu_scroll` take
    their frame counts.
- **Still unchecked in tests: 56, from 649.**
  - **`test_vk_device_choice`, 21:** `string[]` stores through a raw
    view, which wait for Aether v0.1016.0, as vkdevice's do.
  - **35 views of a pointer an engine call returns** (a kernel's points,
    a mesh's positions, an instance-LOD level table, a uniform block at an
    offset). Their length is the engine's to give.
- **Measured** with `ae check --bce-lines` (Aether v0.1013.0), counting
  the indexes in `tests/`:

  | | unchecked |
  |---|---|
  | main | 649 |
  | this | 56 |
