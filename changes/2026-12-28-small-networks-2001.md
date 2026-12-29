### Small networks in shaders (#2001)

- `ae3d.neural`: a few dense layers with their weights as an asset, worked out
  on the CPU and in any shader, on any card. Widths of 8, 16 and 32, for a
  material, a texture set or a filter alike. `docs/neural.md`.
- `neural.within` gives, for the very numbers that go in, how far a card's
  answer can be from the CPU's. It is derived from what Vulkan asks of a card's
  arithmetic, not measured, and the tests hold the shaders to it.
- A plain shader, with no extension.
